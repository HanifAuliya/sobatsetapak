import 'package:flutter/foundation.dart';

import 'data/alarm_android.dart';
import 'data/basis_data.dart';
import 'data/cadangan.dart';
import 'data/diri.dart';
import 'data/evaluasi.dart';
import 'data/haid.dart';
import 'data/jadwal.dart';
import 'data/kebiasaan.dart';
import 'data/pengingat.dart';
import 'data/uang.dart';

/// Keadaan seluruh aplikasi. Setiap perubahan disimpan dulu, lalu alarm disusun ulang.
class Pengendali extends ChangeNotifier {
  Pengendali(this.db, this.android, {DateTime Function()? jamSekarang})
    : sekarang = jamSekarang ?? DateTime.now {
    // Layar cukup mendengarkan satu pengendali. Pengingat ikut disusun ulang.
    for (final x in [uang, diri, haid]) {
      x.addListener(_berubah);
    }
  }

  final BasisData db;
  final AlarmAndroid android;
  final DateTime Function() sekarang;

  late final uang = Uang(db, sekarang);
  late final diri = Diri(db, sekarang);
  late final haid = Haid(db, sekarang);

  /// Isi tabel pengaturan apa adanya.
  Map<String, String> pengaturan = {};
  Map<String, Set<int>> semuaSunnah = {};
  Map<String, Set<int>> rawatib = {};
  Map<String, Map<int, Hasil>> semuaHasil = {};
  Map<int, int> qadha = {};
  bool _memuat = false;

  Lokasi? lokasi;
  Map<Waktu, AturAlarm> atur = {};
  Map<String, Status> catatan = {};
  List<Sunnah> sunnah = [];
  Set<int> sunnahHariIni = {};
  Izin? izin;
  String? nama;
  List<Kebiasaan> kebiasaan = [];

  /// Hasil hari ini, kuncinya id kebiasaan.
  Map<int, Hasil> hasil = {};
  String? namaAzan;
  late DateTime dipilih = tanggalSaja(sekarang());
  late DateTime _hariTerakhir = dipilih;

  DateTime get hariIni => tanggalSaja(sekarang());
  String get _kunci => kunciTanggal(dipilih);

  JadwalHari? jadwal(DateTime h) => lokasi == null ? null : hitungJadwal(h, lokasi!, atur);

  /// Waktu wajib berikutnya, bisa jadi Subuh besok.
  (Waktu, DateTime)? get berikutnya {
    final kini = sekarang();
    for (final h in [hariIni, tambahHari(hariIni, 1)]) {
      final j = jadwal(h);
      if (j == null) return null;
      for (final w in Waktu.values) {
        if (j.masuk[w]!.isAfter(kini)) return (w, j.masuk[w]!);
      }
    }
    return null;
  }

  Future<void> muat() async {
    for (final (tgl, w, s) in await android.ambilCatatan()) {
      await db.catat(tgl, w, s);
    }
    if (_hariTerakhir != hariIni) {
      if (dipilih == _hariTerakhir) dipilih = hariIni;
      _hariTerakhir = hariIni;
    }
    pengaturan = await db.pengaturan();
    nama = pengaturan['nama'];
    _memuat = true;
    await uang.muat();
    await uang.catatGajiOtomatis();
    await diri.muat();
    await haid.muat();
    _memuat = false;
    semuaSunnah = await db.semuaSunnah();
    rawatib = await db.semuaRawatib();
    semuaHasil = await db.semuaHasil();
    qadha = {for (final b in await db.semua('qadha')) b['waktu']! as int: b['jumlah']! as int};
    kebiasaan = await db.kebiasaan();
    hasil = await db.hasilHari(kunciTanggal(hariIni));
    lokasi = await db.lokasi();
    atur = await db.aturAlarm();
    catatan = await db.sholat(DateTime(2000), tambahHari(hariIni, 1));
    sunnah = await db.sunnah();
    sunnahHariIni = await db.sunnahTercatat(_kunci);
    izin = await android.izin();
    namaAzan = await android.namaAzan();
    await _pasang();
    notifyListeners();
  }

  Future<void> _berubah() async {
    if (_memuat) return;
    notifyListeners();
    await _pasang();
  }

  Catatan get catatanSemua => Catatan(
    sholat: catatan,
    rawatib: rawatib,
    kebiasaan: kebiasaan,
    hasil: semuaHasil,
    uang: uang,
    diri: diri,
    libur: haid.pada,
  );

  int sholatTercatat(DateTime h) {
    final t = kunciTanggal(h);
    return Waktu.values.where((w) => catatan.containsKey('$t/${w.index}')).length;
  }

  /// Banyaknya sholat wajib yang dihitung hari itu. Selama haid cuma yang memang dicatat.
  int wajibDihitung(DateTime h) => Waktu.values.where((w) => dihitung(h, w)).length;

  bool dihitung(DateTime h, Waktu w) =>
      !haid.libur(h, w) || catatan.containsKey('${kunciTanggal(h)}/${w.index}');

  Set<Pengingat> get pengingatAktif => {
    for (final x in Pengingat.values)
      if (pengaturan['ingat_${x.name}'] != '0') x,
  };

  Future<void> aturPengingat(Pengingat x, bool aktif) async {
    await simpanPengaturan('ingat_${x.name}', aktif ? null : '0');
    await _pasang();
  }

  /// Saklar untuk semua alarm sholat. Aturan tiap waktunya tetap tersimpan.
  bool get alarmSholat => pengaturan['ingat_sholat'] != '0';

  Future<void> aturAlarmSholat(bool nyala) async {
    await simpanPengaturan('ingat_sholat', nyala ? null : '0');
    await _pasang();
  }

  BatasPengingat get batasPengingat => BatasPengingat.baca(pengaturan);

  Future<void> aturBatas(BatasPengingat b) async {
    await simpanPengaturan('tenang_dari', '${b.dari}');
    await simpanPengaturan('tenang_sampai', '${b.sampai}');
    await simpanPengaturan('ingat_batas', '${b.sehari}');
    await _pasang();
  }

  Future<void> simpanPengaturan(String kunci, String? isi) async {
    await db.simpanPengaturan(kunci, isi);
    isi == null ? pengaturan.remove(kunci) : pengaturan[kunci] = isi;
    notifyListeners();
  }

  /// PIN dan penghitung waktu hanya berlaku di HP ini, jadi tidak ikut dicadangkan.
  static bool _milikHp(Object? kunci) => kunci == 'pin' || '$kunci'.startsWith('hitung_');

  /// False kalau tempat simpannya batal dipilih.
  Future<bool> cadangkan(String sandi) async {
    final data = await db.ekspor();
    final t = data['tabel']! as Map<String, Object?>;
    t['pengaturan'] = [
      for (final b in t['pengaturan']! as List<Map<String, Object?>>)
        if (!_milikHp(b['kunci'])) b,
    ];
    final tgl = kunciTanggal(hariIni);
    final ok = await android.simpanBerkas(
      'sobat-setapak-$tgl.cadangan',
      'application/octet-stream',
      await kunciCadangan(data, sandi),
    );
    if (ok) await simpanPengaturan('cadangan_terakhir', tgl);
    return ok;
  }

  Future<void> pulihkan(Map<String, Object?> data) async {
    final pin = pengaturan['pin'];
    await db.impor(data);
    if (pin != null) await db.simpanPengaturan('pin', pin);
    await muat();
  }

  Future<void> hapusSemua() async {
    await db.kosongkan();
    await muat();
  }

  Future<void> catatRawatib(DateTime h, int bagian) async {
    final t = kunciTanggal(h);
    final s = rawatib[t] ??= {};
    final b = {'tanggal': t, 'bagian': bagian};
    if (s.remove(bagian)) {
      await db.hapus('rawatib', b);
    } else {
      s.add(bagian);
      await db.taruh('rawatib', b);
    }
    // Centang Rawatib di layar Sholat mengikuti rinciannya.
    final id = sunnah.where((x) => x.nama == 'Rawatib').firstOrNull?.id;
    if (id != null) await _tulisSunnah(h, id, s.isNotEmpty);
    notifyListeners();
  }

  Future<void> ubahQadha(Waktu w, int n) async {
    qadha[w.index] = n;
    await db.taruh('qadha', {'waktu': w.index, 'jumlah': n});
    notifyListeners();
  }

  /// Mengganti daftar sunnah yang dilacak. Catatan sunnah yang dimatikan tetap tersimpan.
  Future<void> aturSunnah(String nama, bool aktif) async {
    final ada = (await db.semua('sunnah')).where((b) => b['nama'] == nama).firstOrNull;
    if (ada != null) {
      await db.ubah('sunnah', ada['id']! as int, {'aktif': aktif ? 1 : 0});
    } else if (aktif) {
      await db.taruh('sunnah', {'nama': nama});
    }
    sunnah = await db.sunnah();
    notifyListeners();
  }

  List<Kebiasaan> get kebiasaanHariIni => [
    for (final k in kebiasaan)
      if (k.aktif && k.pada(hariIni)) k,
  ];

  Future<void> simpanNama(String n) async {
    await simpanPengaturan('nama', n);
    nama = n;
    notifyListeners();
  }

  /// Null kalau belum dijawab.
  Kelamin? get kelamin => Kelamin.values.asNameMap()[pengaturan['kelamin']];

  /// Menu haid ikut menyala atau mati. Catatan haid yang sudah ada tetap tersimpan.
  Future<void> aturKelamin(Kelamin k) async {
    if (k == kelamin) return;
    await simpanPengaturan('kelamin', k.name);
    await haid.nyalakan(k == Kelamin.perempuan);
    await _pasang();
    notifyListeners();
  }

  Future<void> simpanKebiasaan(Kebiasaan k) async {
    await db.simpanKebiasaan(k);
    kebiasaan = await db.kebiasaan();
    notifyListeners();
    await _pasang();
  }

  Future<void> catatKebiasaan(DateTime h, Kebiasaan k, Hasil? x) async {
    final t = kunciTanggal(h);
    await db.catatKebiasaan(t, k.id!, x);
    final s = semuaHasil[t] ??= {};
    x == null ? s.remove(k.id) : s[k.id!] = x;
    if (h == hariIni) x == null ? hasil.remove(k.id) : hasil[k.id!] = x;
    notifyListeners();
    await _pasang();
  }

  Future<void> _pasang() async {
    final aktif = pengingatAktif, kini = sekarang();
    final semua = [
      for (final x in susunAlarm(
        kini: kini,
        lokasi: lokasi,
        atur: atur,
        tercatat: catatan.keys.toSet(),
        kebiasaan: aktif.contains(Pengingat.kebiasaan) ? kebiasaan : const [],
        kebiasaanSelesai: hasil.keys.toSet(),
        diam: haid.alarmMatiPada,
      ))
        if (alarmSholat || x['jenis'] == 'kebiasaan') x,
      ...susunPengingat(
        kini: kini,
        aktif: aktif,
        uang: uang,
        diri: diri,
        haid: haid,
        adaSunnahHariIni: semuaSunnah[kunciTanggal(hariIni)]?.isNotEmpty ?? false,
        kebiasaan: kebiasaan,
        hasilKebiasaan: semuaHasil,
      ),
    ];
    final sudah = _terkirim(kini);
    final jadi = batasiPengingat(semua, batasPengingat, kini: kini, terkirim: sudah.length);
    await _ingatRencana(kini, sudah, jadi);
    await android.pasang(jadi);
  }

  static const _kunciRencana = 'hitung_ingat';

  /// Jam pengingat hari ini yang sudah lewat, dari rencana yang terakhir dipasang.
  List<int> _terkirim(DateTime kini) {
    final [tgl, ...jam] = (pengaturan[_kunciRencana] ?? '').split(',');
    if (tgl != kunciTanggal(kini)) return const [];
    return [
      for (final j in jam.map(int.parse))
        if (j <= kini.millisecondsSinceEpoch) j,
    ];
  }

  Future<void> _ingatRencana(DateTime kini, List<int> sudah, List<Map<String, Object>> jadi) async {
    final tgl = kunciTanggal(kini);
    final jam = [
      ...sudah,
      for (final x in jadi)
        if (x['jenis'] == 'kebiasaan' && x['tanggal'] == tgl) x['at']! as int,
    ];
    final isi = jam.isEmpty ? null : [tgl, ...jam].join(',');
    if (isi == pengaturan[_kunciRencana]) return;
    isi == null ? pengaturan.remove(_kunciRencana) : pengaturan[_kunciRencana] = isi;
    await db.simpanPengaturan(_kunciRencana, isi);
  }

  Future<void> pilihHari(DateTime h) async {
    dipilih = h;
    sunnahHariIni = await db.sunnahTercatat(_kunci);
    notifyListeners();
  }

  Future<void> catat(Waktu w, Status? s, {DateTime? hari}) async {
    final tgl = kunciTanggal(hari ?? dipilih);
    await db.catat(tgl, w, s);
    s == null ? catatan.remove('$tgl/${w.index}') : catatan['$tgl/${w.index}'] = s;
    notifyListeners();
    if (s != null) await android.batalTunda(tgl, w);
    await _pasang();
  }

  Future<void> catatSunnah(int id, {DateTime? hari}) async {
    final h = hari ?? dipilih;
    await _tulisSunnah(h, id, !(semuaSunnah[kunciTanggal(h)]?.contains(id) ?? false));
    notifyListeners();
    await _pasang();
  }

  Future<void> _tulisSunnah(DateTime h, int id, bool sudah) async {
    final t = kunciTanggal(h);
    await db.catatSunnah(t, id, sudah);
    final s = semuaSunnah[t] ??= {};
    sudah ? s.add(id) : s.remove(id);
    if (h == dipilih) sunnahHariIni = {...s};
  }

  Future<void> simpanLokasi(Lokasi l) async {
    await db.simpanLokasi(l);
    lokasi = l;
    notifyListeners();
    await _pasang();
  }

  Future<void> simpanAtur(Map<Waktu, AturAlarm> m) async {
    await db.simpanAturAlarm(m);
    atur = m;
    notifyListeners();
    await _pasang();
  }

  Future<void> pilihAzan() async {
    namaAzan = await android.pilihAzan() ?? namaAzan;
    notifyListeners();
  }

  Future<void> azanBawaan() async {
    await android.azanBawaan();
    namaAzan = await android.namaAzan();
    notifyListeners();
  }
}
