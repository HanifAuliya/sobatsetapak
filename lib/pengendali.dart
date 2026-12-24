import 'package:flutter/foundation.dart';

import 'data/alarm_android.dart';
import 'data/basis_data.dart';
import 'data/jadwal.dart';
import 'data/kebiasaan.dart';

/// Keadaan layar Sholat. Setiap perubahan disimpan dulu, lalu alarm disusun ulang.
class Pengendali extends ChangeNotifier {
  Pengendali(this.db, this.android, {DateTime Function()? jamSekarang})
    : sekarang = jamSekarang ?? DateTime.now;

  final BasisData db;
  final AlarmAndroid android;
  final DateTime Function() sekarang;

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
    nama = await db.nama();
    kebiasaan = await db.kebiasaan();
    hasil = await db.hasilHari(kunciTanggal(hariIni));
    lokasi = await db.lokasi();
    atur = await db.aturAlarm();
    catatan = await db.sholat(tambahHari(hariIni, -6), tambahHari(hariIni, 1));
    sunnah = await db.sunnah();
    sunnahHariIni = await db.sunnahTercatat(_kunci);
    izin = await android.izin();
    namaAzan = await android.namaAzan();
    await _pasang();
    notifyListeners();
  }

  List<Kebiasaan> get kebiasaanHariIni => [
    for (final k in kebiasaan)
      if (k.aktif && k.pada(hariIni)) k,
  ];

  Future<void> simpanNama(String n) async {
    await db.simpanNama(n);
    nama = n;
    notifyListeners();
  }

  Future<void> simpanKebiasaan(Kebiasaan k) async {
    await db.simpanKebiasaan(k);
    kebiasaan = await db.kebiasaan();
    notifyListeners();
    await _pasang();
  }

  Future<void> catatKebiasaan(DateTime h, Kebiasaan k, Hasil? x) async {
    await db.catatKebiasaan(kunciTanggal(h), k.id!, x);
    if (h == hariIni) x == null ? hasil.remove(k.id) : hasil[k.id!] = x;
    notifyListeners();
    await _pasang();
  }

  Future<void> _pasang() async {
    await android.pasang(
      susunAlarm(
        kini: sekarang(),
        lokasi: lokasi,
        atur: atur,
        tercatat: catatan.keys.toSet(),
        kebiasaan: kebiasaan,
        kebiasaanSelesai: hasil.keys.toSet(),
      ),
    );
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

  Future<void> catatSunnah(int id) async {
    final sudah = !sunnahHariIni.contains(id);
    await db.catatSunnah(_kunci, id, sudah);
    sudah ? sunnahHariIni.add(id) : sunnahHariIni.remove(id);
    notifyListeners();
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
}
