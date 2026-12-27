import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'basis_data.dart';
import 'jadwal.dart';

/// Urutannya dipakai sebagai kunci di database, jangan diubah.
const namaPos = ['Kebutuhan', 'Keinginan', 'Tabungan', 'Sedekah'];

/// Kategori dan pos asalnya kalau tidak diubah pengguna.
const kategoriKeluar = {
  'Makan': 0,
  'Transportasi': 0,
  'Tagihan': 0,
  'Belanja': 0,
  'Kesehatan': 0,
  'Jajan': 1,
  'Hiburan': 1,
  'Lainnya': 1,
};
const kategoriMasuk = ['Bonus', 'Hadiah', 'Jualan', 'Lainnya'];
const jenisInfaq = ['Infaq Jumat', 'Sedekah', 'Bantu orang', 'Donasi online'];

enum Jenis {
  masuk,
  keluar,

  /// Uang yang dipakai membayari teman. Mengurangi saldo, bukan pengeluaran sendiri.
  talangan,

  /// Uang yang diganti teman. Menambah saldo, bukan penghasilan.
  ganti,
  pindah,

  /// Dari dompet ke tabungan.
  setor,

  /// Dari tabungan kembali ke dompet.
  ambil,

  /// Dari satu tabungan ke tabungan lain. Tidak menyentuh dompet.
  geser,
  zakat,
}

String rupiah(int n) {
  final s = n.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${n < 0 ? '-' : ''}Rp$s';
}

String rupiahPendek(int n) => switch (n.abs()) {
  >= 1000000 => 'Rp${_koma(n / 1000000)} jt',
  >= 1000 => 'Rp${(n / 1000).round()} rb',
  _ => rupiah(n),
};
String _koma(double x) => x
    .toStringAsFixed(2)
    .replaceAll(RegExp(r'0+$'), '')
    .replaceAll(RegExp(r'\.$'), '')
    .replaceAll('.', ',');

/// Tabungan yang belum diperuntukkan ke impian mana pun.
const tabunganUmum = 0;

/// Tempat uang: satu dompet atau satu tabungan.
typedef Tempat = ({bool tabungan, int id});

class Transaksi {
  const Transaksi({
    this.id,
    required this.pada,
    required this.jenis,
    required this.jumlah,
    required this.kategori,
    required this.dompet,
    this.catatan = '',
    this.pos,
    this.bagi,
    this.keDompet,
    this.impian,
    this.dariImpian,
    this.tetap,
    this.talangan,
  });

  final int? id;
  final DateTime pada;
  final Jenis jenis;
  final int jumlah;
  final String kategori, catatan;
  final int dompet;

  /// Pos yang terpakai. Hanya untuk pengeluaran.
  final int? pos;

  /// Persen tiap pos untuk uang masuk, disimpan supaya bulan lama tidak ikut berubah
  /// saat pembagiannya diganti.
  final List<int>? bagi;
  final int? keDompet, tetap, talangan;

  /// Tabungan yang diisi atau diambil. [dariImpian] hanya untuk [Jenis.geser].
  final int? impian, dariImpian;

  String get nama => catatan.isEmpty ? kategori : catatan;
  bool get menambah => jenis == Jenis.masuk || jenis == Jenis.ganti || jenis == Jenis.ambil;

  /// Uang yang benar-benar terpakai sendiri.
  bool get pengeluaran => jenis == Jenis.keluar || jenis == Jenis.zakat;

  Map<String, Object?> baris() => {
    'pada': pada.millisecondsSinceEpoch,
    'jenis': jenis.name,
    'jumlah': jumlah,
    'kategori': kategori,
    'catatan': catatan,
    'pos': pos,
    'bagi': bagi?.join(','),
    'dompet_id': dompet,
    'ke_dompet_id': keDompet,
    'impian_id': impian,
    'dari_impian_id': dariImpian,
    'tetap_id': tetap,
    'talangan_id': talangan,
  };

  static Transaksi dari(Map<String, Object?> b) => Transaksi(
    id: b['id'] as int?,
    pada: DateTime.fromMillisecondsSinceEpoch(b['pada']! as int),
    jenis: Jenis.values.byName(b['jenis']! as String),
    jumlah: b['jumlah']! as int,
    kategori: b['kategori']! as String,
    catatan: b['catatan']! as String,
    pos: b['pos'] as int?,
    bagi: (b['bagi'] as String?)?.split(',').map(int.parse).toList(),
    dompet: b['dompet_id']! as int,
    keDompet: b['ke_dompet_id'] as int?,
    impian: b['impian_id'] as int?,
    dariImpian: b['dari_impian_id'] as int?,
    tetap: b['tetap_id'] as int?,
    talangan: b['talangan_id'] as int?,
  );
}

class Dompet {
  const Dompet(this.id, this.nama, this.awal);
  final int id;
  final String nama;
  final int awal;
}

class Tetap {
  const Tetap(this.id, this.nama, this.jumlah, this.tanggal, this.ingat, this.mulai);
  final int id;
  final String nama;
  final int jumlah, tanggal;

  /// Diingatkan sekian hari sebelum jatuh tempo.
  final int ingat;

  /// Jatuh tempo sebelum tanggal ini dianggap sudah lewat sebelum aplikasi dipakai.
  final DateTime mulai;
}

class Talangan {
  const Talangan(this.id, this.nama, this.jumlah, this.untuk, this.tanggal, this.lunas);
  final int id;
  final String nama, untuk;
  final int jumlah;
  final DateTime tanggal;
  final DateTime? lunas;
}

class Belanja {
  const Belanja(this.id, this.nama, this.perkiraan, this.harga, this.jadi, this.tunda);
  final int id;
  final String nama;
  final int perkiraan;

  /// Harga asli, terisi begitu barangnya masuk keranjang.
  final int? harga;
  final bool jadi;

  /// Terisi kalau pengguna masih ragu. Tetap di luar rencana sampai pengguna memutuskan.
  final DateTime? tunda;

  Map<String, Object?> baris() => {
    'id': id,
    'nama': nama,
    'perkiraan': perkiraan,
    'harga': harga,
    'jadi': jadi ? 1 : 0,
    'tunda': tunda?.millisecondsSinceEpoch,
  };
}

/// Semua catatan uang. Saldo dan sisa aman selalu dihitung dari transaksi.
/// Kalau tanggal gajian jatuh di Sabtu atau Minggu. Libur nasional tidak dihitung.
enum AkhirPekan {
  tetap('Tetap'),
  maju('Maju ke Jumat'),
  mundur('Mundur ke Senin');

  const AkhirPekan(this.nama);
  final String nama;

  DateTime geser(DateTime h) {
    final lewat = h.weekday - DateTime.friday;
    if (lewat <= 0 || this == tetap) return h;
    return tambahHari(h, this == maju ? -lewat : 3 - lewat);
  }
}

String sebutTanggalGajian(int n) => n == 0 ? 'Hari terakhir bulan' : 'Tanggal $n';

DateTime tambahJam(DateTime h, int jam) => DateTime(h.year, h.month, h.day, jam);

class Uang extends ChangeNotifier {
  Uang(this.db, this.sekarang);
  final BasisData db;
  final DateTime Function() sekarang;

  /// Terbaru di depan.
  List<Transaksi> transaksi = [];
  List<Dompet> dompet = [];
  List<Tetap> tetap = [];
  List<Talangan> talangan = [];

  /// Id transaksi yang punya foto nota.
  Set<int> fotoNota = {};
  List<Belanja> belanja = [];
  int gaji = 0;
  int tanggalGajian = 1;
  AkhirPekan akhirPekan = AkhirPekan.tetap;

  /// Gaji dicatat sendiri mulai gajian pada atau setelah tanggal ini. Null berarti ditanya dulu.
  DateTime? otomatisSejak;
  int? dompetGaji;

  /// Diingatkan berapa hari sebelum gajian. Null berarti tidak.
  int? ingatGajian = 0;
  List<int> pembagian = [50, 20, 20, 10];
  int targetInfaq = 20000;
  Map<String, int> anggaran = {};

  DateTime get hariIni => tanggalSaja(sekarang());

  Future<void> muat() async {
    final a = await db.pengaturan();
    gaji = int.parse(a['gaji'] ?? '0');
    tanggalGajian = int.parse(a['gajian_tanggal'] ?? '1');
    akhirPekan = AkhirPekan.values.byName(a['gajian_akhir_pekan'] ?? 'tetap');
    otomatisSejak = switch (a['gajian_otomatis_sejak']) {
      final s? => DateTime.parse(s),
      null => null,
    };
    dompetGaji = int.tryParse(a['gajian_dompet'] ?? '');
    ingatGajian = switch (a['gajian_ingat']) {
      'mati' => null,
      final n? => int.parse(n),
      null => 0,
    };
    pembagian = (a['pembagian'] ?? '50,20,20,10').split(',').map(int.parse).toList();
    targetInfaq = int.parse(a['infaq_target'] ?? '20000');
    anggaran = {
      for (final e in a.entries)
        if (e.key.startsWith('anggaran_')) e.key.substring(9): int.parse(e.value),
    };
    transaksi = [
      for (final b in await db.semua('transaksi', urut: 'pada DESC, id DESC')) Transaksi.dari(b),
    ];
    dompet = [
      for (final b in await db.semua('dompet', urut: 'id'))
        Dompet(b['id']! as int, b['nama']! as String, b['awal']! as int),
    ];
    tetap = [
      for (final b in await db.semua('tetap', urut: 'tanggal'))
        Tetap(
          b['id']! as int,
          b['nama']! as String,
          b['jumlah']! as int,
          b['tanggal']! as int,
          b['ingat']! as int,
          DateTime.parse(b['mulai']! as String),
        ),
    ];
    fotoNota = await db.adaFotoNota();
    talangan = [
      for (final b in await db.semua('talangan', urut: 'id DESC'))
        Talangan(
          b['id']! as int,
          b['nama']! as String,
          b['jumlah']! as int,
          b['untuk']! as String,
          DateTime.parse(b['tanggal']! as String),
          b['lunas'] == null ? null : DateTime.parse(b['lunas']! as String),
        ),
    ];
    belanja = [
      for (final b in await db.semua('belanja', urut: 'id'))
        Belanja(
          b['id']! as int,
          b['nama']! as String,
          b['perkiraan']! as int,
          b['harga'] as int?,
          b['jadi'] == 1,
          b['tunda'] == null ? null : DateTime.fromMillisecondsSinceEpoch(b['tunda']! as int),
        ),
    ];
    notifyListeners();
  }

  // Hitungan ---------------------------------------------------------------

  /// Nol berarti hari terakhir bulan.
  DateTime _gajianBulan(int tahun, int bulan) => akhirPekan.geser(
    DateTime(
      tahun,
      bulan,
      tanggalGajian == 0
          ? DateTime(tahun, bulan + 1, 0).day
          : min(tanggalGajian, DateTime(tahun, bulan + 1, 0).day),
    ),
  );

  /// Dimulai dari sebulan sebelumnya, karena geseran akhir pekan bisa menyeberang bulan.
  DateTime _gajianSesudah(DateTime t) =>
      [for (var i = -1; i <= 2; i++) _gajianBulan(t.year, t.month + i)]
          .firstWhere((g) => g.isAfter(t));

  DateTime _gajianTerakhir(DateTime t) =>
      [for (var i = 1; i >= -1; i--) _gajianBulan(t.year, t.month + i)]
          .firstWhere((g) => !g.isAfter(t));

  /// Beberapa gajian sesudah hari ini, dengan aturan yang sedang dipilih atau yang dicoba.
  List<DateTime> gajianBerikutnya(
    int n, {
    int? tanggal,
    AkhirPekan? aturan,
    bool mulaiHariIni = false,
  }) {
    final u = Uang(db, sekarang)
      ..tanggalGajian = tanggal ?? tanggalGajian
      ..akhirPekan = aturan ?? akhirPekan;
    final h = <DateTime>[];
    while (h.length < n) {
      h.add(u._gajianSesudah(h.isEmpty ? tambahHari(hariIni, mulaiHariIni ? -1 : 0) : h.last));
    }
    return h;
  }

  DateTime? get _gajiTerakhir => transaksi
      .where((t) => t.jenis == Jenis.masuk && t.kategori == 'Gaji')
      .map((t) => tanggalSaja(t.pada))
      .firstOrNull;

  /// Dari gajian terakhir sampai sebelum gajian berikutnya. Gaji yang masuk beberapa hari
  /// lebih awal atau telat tetap memulai putaran yang benar.
  (DateTime, DateTime) get periode {
    final g = _gajiTerakhir;
    if (g != null) return (g, _gajianSesudah(tambahHari(g, 15)));
    return (_gajianTerakhir(hariIni), _gajianSesudah(hariIni));
  }

  int get hariKeGajian => max(1, _selisih(hariIni, periode.$2));
  static int _selisih(DateTime a, DateTime b) => (b.difference(a).inHours / 24).round();

  /// Gajian sudah waktunya tapi belum dicatat.
  bool get waktunyaGajian => gaji > 0 && (_gajiTerakhir == null || !hariIni.isBefore(periode.$2));

  Iterable<Transaksi> get _periodeIni {
    final mulai = periode.$1;
    return transaksi.where((t) => !t.pada.isBefore(mulai));
  }

  int jatahPos(int i) => _periodeIni
      .where((t) => t.jenis == Jenis.masuk)
      .fold(0, (a, t) => a + (t.jumlah * (t.bagi ?? pembagian)[i] / 100).round());

  int terpakaiPos(int i) => max(
    0,
    _periodeIni.fold(
      0,
      (a, t) => switch (t.jenis) {
        Jenis.keluar when t.pos == i => a + t.jumlah,
        Jenis.setor when (t.pos ?? 2) == i => a + t.jumlah,
        Jenis.ambil when i == 2 => a - t.jumlah,
        _ => a,
      },
    ),
  );

  int sisaPos(int i) => jatahPos(i) - terpakaiPos(i);

  /// Jatuh tempo di putaran gajian ini, null kalau tidak ada.
  DateTime? jatuhTempo(Tetap t) {
    final (mulai, akhir) = periode;
    for (var i = 0; i < 3; i++) {
      final b = DateTime(mulai.year, mulai.month + i + 1, 0);
      final d = DateTime(b.year, b.month, min(t.tanggal, b.day));
      if (!d.isBefore(mulai) && d.isBefore(akhir) && !d.isBefore(t.mulai)) return d;
    }
    return null;
  }

  bool lunas(Tetap t) => _periodeIni.any((x) => x.tetap == t.id);
  List<Tetap> get belumBayar => [
    for (final t in tetap)
      if (jatuhTempo(t) != null && !lunas(t)) t,
  ];
  int get totalTetap => tetap.fold(0, (a, t) => a + t.jumlah);

  int get sisaBelanja => sisaPos(0) + sisaPos(1) - belumBayar.fold(0, (int a, t) => a + t.jumlah);

  /// Belanja hari ini. Pengeluaran tetap tidak dihitung karena sudah disisihkan dari awal.
  int get terpakaiHariIni => transaksi
      .where(
        (t) =>
            t.jenis == Jenis.keluar &&
            t.tetap == null &&
            (t.pos ?? 0) < 2 &&
            tanggalSaja(t.pada) == hariIni,
      )
      .fold(0, (a, t) => a + t.jumlah);

  bool get adaJatah => jatahPos(0) + jatahPos(1) > 0;
  int get jatahHarian => max(0, (sisaBelanja + terpakaiHariIni) / hariKeGajian ~/ 100 * 100);
  int get sisaAman => jatahHarian - terpakaiHariIni;

  /// Jatah per hari mulai besok kalau hari ini masih membeli barang seharga [n].
  int jatahBesok(int n) => max(0, (sisaBelanja - n) / max(1, hariKeGajian - 1) ~/ 100 * 100);

  int saldo(Dompet d) => transaksi.fold(d.awal, (a, t) {
    if (t.jenis == Jenis.pindah && t.keDompet == d.id) a += t.jumlah;
    if (t.dompet != d.id || t.jenis == Jenis.geser) return a;
    return t.menambah ? a + t.jumlah : a - t.jumlah;
  });
  int get saldoTotal => dompet.fold(0, (a, d) => a + saldo(d));

  static int _kena(Transaksi t, int impian) => switch (t.jenis) {
    Jenis.setor => t.impian == impian ? t.jumlah : 0,
    Jenis.ambil => t.impian == impian ? -t.jumlah : 0,
    Jenis.geser => (t.impian == impian ? t.jumlah : 0) - (t.dariImpian == impian ? t.jumlah : 0),
    _ => 0,
  };

  static int _bersih(Iterable<Transaksi> d) => d.fold(
    0,
    (a, t) => switch (t.jenis) {
      Jenis.setor => a + t.jumlah,
      Jenis.ambil => a - t.jumlah,
      _ => a,
    },
  );

  int tabungan(int impian) => transaksi.fold(0, (a, t) => a + _kena(t, impian));
  int get tabunganTotal => _bersih(transaksi);
  List<Transaksi> riwayatTabungan(int impian) =>
      transaksi.where((t) => _kena(t, impian) != 0).toList();
  int isiTempat(Tempat t) =>
      t.tabungan ? tabungan(t.id) : saldo(dompet.firstWhere((d) => d.id == t.id));

  List<Talangan> get belumDiganti => talangan.where((t) => t.lunas == null).toList();
  int get totalTalangan => belumDiganti.fold(0, (a, t) => a + t.jumlah);

  /// Kedua tanggal ikut dihitung.
  Iterable<Transaksi> antara(DateTime dari, DateTime sampai) {
    final batas = tambahHari(sampai, 1);
    return transaksi.where((t) => !t.pada.isBefore(dari) && t.pada.isBefore(batas));
  }

  int keluar(DateTime dari, DateTime sampai, {String? kategori}) => antara(dari, sampai)
      .where((t) => t.pengeluaran && (kategori == null || kelompok(t) == kategori))
      .fold(0, (a, t) => a + t.jumlah);
  int masuk(DateTime dari, DateTime sampai) =>
      antara(dari, sampai).where((t) => t.jenis == Jenis.masuk).fold(0, (a, t) => a + t.jumlah);
  int sedekah(DateTime dari, DateTime sampai) =>
      antara(dari, sampai).where((t) => t.pos == 3).fold(0, (a, t) => a + t.jumlah);
  int setoran(DateTime dari, DateTime sampai) => _bersih(antara(dari, sampai));

  static String kelompok(Transaksi t) => t.jenis == Jenis.zakat
      ? 'Zakat'
      : t.pos == 3
      ? 'Sedekah'
      : t.kategori;

  Map<String, int> perKategori(DateTime dari, DateTime sampai) {
    final h = <String, int>{};
    for (final t in antara(dari, sampai).where((t) => t.pengeluaran)) {
      h.update(kelompok(t), (n) => n + t.jumlah, ifAbsent: () => t.jumlah);
    }
    return h;
  }

  /// Keadaan uang seperti dilihat di akhir hari [h], misalnya untuk jatah hari yang sudah lewat.
  /// Hanya untuk dibaca.
  Uang padaHari(DateTime h) {
    if (h == hariIni) return this;
    final batas = tambahHari(h, 1);
    return Uang(db, () => h)
      ..transaksi = transaksi.where((t) => t.pada.isBefore(batas)).toList()
      ..dompet = dompet
      ..tetap = tetap
      ..gaji = gaji
      ..tanggalGajian = tanggalGajian
      ..akhirPekan = akhirPekan
      ..pembagian = pembagian;
  }

  /// Senin sampai Minggu di minggu ini.
  bool get infaqMingguIni {
    final senin = tambahHari(hariIni, 1 - hariIni.weekday);
    return sedekah(senin, tambahHari(senin, 6)) > 0;
  }

  // Perubahan ----------------------------------------------------------------

  Future<void> _atur(String k, Object? v) => db.simpanPengaturan(k, v?.toString());

  Future<void> simpanGaji(int n, {int? tanggal}) async {
    await _atur('gaji', n);
    if (tanggal != null) await _atur('gajian_tanggal', tanggal);
    await muat();
  }

  Future<void> simpanGajian({
    required int tanggal,
    required AkhirPekan aturan,
    required bool otomatis,
    int? dompetnya,
    int? ingat = 0,
  }) async {
    await _atur('gajian_ingat', ingat ?? 'mati');
    await _atur('gajian_tanggal', tanggal);
    await _atur('gajian_akhir_pekan', aturan.name);
    await _atur('gajian_dompet', dompetnya);
    // Gajian yang sudah lewat sebelum dinyalakan tidak ikut dicatat.
    await _atur('gajian_otomatis_sejak', otomatis ? kunciTanggal(otomatisSejak ?? hariIni) : null);
    await muat();
  }

  /// Mencatat gaji yang tanggalnya sudah tiba, kalau dipilih otomatis. Mengembalikan true kalau
  /// ada yang dicatat.
  Future<bool> catatGajiOtomatis() async {
    final sejak = otomatisSejak;
    if (sejak == null || gaji <= 0 || dompet.isEmpty) return false;
    final tiba = _gajianTerakhir(hariIni), g = _gajiTerakhir;
    // Gaji yang sudah dicatat sendiri beberapa hari lebih awal tidak dobel.
    if (tiba.isBefore(sejak) || (g != null && g.isAfter(tambahHari(tiba, -15)))) return false;
    final ke =
        dompet.where((d) => d.id == dompetGaji).firstOrNull ??
        dompet.where((d) => d.nama == 'Bank').firstOrNull ??
        dompet.first;
    await catatGaji(gaji, ke.id, pada: tiba == hariIni ? null : tambahJam(tiba, 9));
    return true;
  }

  Future<void> simpanPembagian(List<int> p) async {
    assert(p.length == 4 && p.reduce((a, b) => a + b) == 100);
    await _atur('pembagian', p.join(','));
    await muat();
  }

  Future<void> simpanTargetInfaq(int n) async {
    await _atur('infaq_target', n);
    await muat();
  }

  Future<void> simpanAnggaran(String kategori, int n) async {
    await _atur('anggaran_$kategori', n == 0 ? null : n);
    await muat();
  }

  Future<void> catat(Transaksi t) async {
    await db.taruh('transaksi', t.baris());
    await muat();
  }

  /// Beberapa catatan sekaligus, masuk semua atau tidak sama sekali.
  Future<void> catatSemua(List<Transaksi> d) async {
    await db.sekaligus((x) async {
      for (final t in d) {
        await x.taruh('transaksi', t.baris());
      }
    });
    await muat();
  }

  /// [nama] memberi nama tabungan untuk catatannya. [jatah] berarti uangnya diambil dari
  /// jatah belanja, jadi sisa aman ikut berkurang.
  Transaksi pindahan(
    Tempat dari,
    Tempat ke,
    int jumlah,
    String Function(int) nama, {
    bool jatah = false,
    DateTime? pada,
  }) {
    final jenis = switch ((dari.tabungan, ke.tabungan)) {
      (false, false) => Jenis.pindah,
      (false, true) => Jenis.setor,
      (true, false) => Jenis.ambil,
      (true, true) => Jenis.geser,
    };
    return Transaksi(
      pada: pada ?? sekarang(),
      jenis: jenis,
      jumlah: jumlah,
      kategori: jenis == Jenis.pindah ? 'Pindah uang' : 'Tabungan',
      catatan: switch (jenis) {
        Jenis.setor => 'Setor ke ${nama(ke.id)}',
        Jenis.ambil => 'Ambil dari ${nama(dari.id)}',
        Jenis.geser => '${nama(dari.id)} ke ${nama(ke.id)}',
        _ => '',
      },
      // Kolom dompet wajib isi. Pindah antar tabungan tidak memakainya.
      dompet: !dari.tabungan
          ? dari.id
          : ke.tabungan
          ? dompet.first.id
          : ke.id,
      keDompet: jenis == Jenis.pindah ? ke.id : null,
      impian: ke.tabungan
          ? ke.id
          : dari.tabungan
          ? dari.id
          : null,
      dariImpian: jenis == Jenis.geser ? dari.id : null,
      pos: jatah && jenis == Jenis.setor ? 1 : null,
    );
  }

  Future<void> ubah(int id, Transaksi t) async {
    await db.ubah('transaksi', id, t.baris());
    await muat();
  }

  /// Menghapus talangan juga menghapus pasangannya, supaya saldo tetap cocok.
  Future<void> hapus(Transaksi t) async {
    if (t.jenis == Jenis.ganti && t.talangan != null) {
      await db.sekaligus((d) async {
        await d.ubah('talangan', t.talangan!, {'lunas': null});
        await d.hapus('transaksi', 'id', t.id!);
      });
    } else if (t.jenis == Jenis.talangan && t.talangan != null) {
      await db.sekaligus((d) async {
        await d.hapus('transaksi', 'talangan_id', t.talangan!);
        await d.hapus('talangan', 'id', t.talangan!);
      });
    } else {
      await db.hapus('transaksi', {'id': t.id!});
    }
    await db.bersihkanFotoNota();
    await muat();
  }

  Future<void> catatGaji(int jumlah, int ke, {DateTime? pada}) => catat(
    Transaksi(
      pada: pada ?? sekarang(),
      jenis: Jenis.masuk,
      jumlah: jumlah,
      kategori: 'Gaji',
      dompet: ke,
      bagi: pembagian,
    ),
  );

  /// Pengeluaran sendiri, sekaligus bagian teman yang ditalangi kalau ada.
  Future<void> catatKeluar(
    Transaksi? milikku, {
    int talanganJumlah = 0,
    String teman = '',
    String untuk = '',
    int? dompetnya,
    Uint8List? foto,
  }) async {
    await db.sekaligus((d) async {
      Future<void> tempel(int id) async {
        if (foto == null) return;
        await d.taruh('foto_nota', {'transaksi_id': id, 'isi': base64Encode(foto)});
      }

      if (milikku != null) await tempel(await d.taruh('transaksi', milikku.baris()));
      if (talanganJumlah > 0) {
        final id = await d.taruh('talangan', {
          'nama': teman,
          'jumlah': talanganJumlah,
          'untuk': untuk,
          'tanggal': kunciTanggal(hariIni),
        });
        final t = await d.taruh(
          'transaksi',
          Transaksi(
            pada: sekarang(),
            jenis: Jenis.talangan,
            jumlah: talanganJumlah,
            kategori: 'Talangan',
            catatan: 'Bagian $teman',
            dompet: milikku?.dompet ?? dompetnya!,
            talangan: id,
          ).baris(),
        );
        if (milikku == null) await tempel(t);
      }
    });
    await muat();
  }

  Future<void> terimaGanti(Talangan t, int ke) async {
    await db.sekaligus((d) async {
      await d.ubah('talangan', t.id, {'lunas': kunciTanggal(hariIni)});
      await d.taruh(
        'transaksi',
        Transaksi(
          pada: sekarang(),
          jenis: Jenis.ganti,
          jumlah: t.jumlah,
          kategori: 'Uang kembali',
          catatan: '${t.nama} mengganti',
          dompet: ke,
          talangan: t.id,
        ).baris(),
      );
    });
    await muat();
  }

  Future<void> bayarTetap(Tetap t, int dari) => catat(
    Transaksi(
      pada: sekarang(),
      jenis: Jenis.keluar,
      jumlah: t.jumlah,
      kategori: 'Tagihan',
      catatan: t.nama,
      pos: 0,
      dompet: dari,
      tetap: t.id,
    ),
  );

  Future<void> simpanTetap(String nama, int jumlah, int tanggal, int ingat, {int? id}) async {
    final b = {'nama': nama, 'jumlah': jumlah, 'tanggal': tanggal, 'ingat': ingat};
    if (id == null) {
      await db.taruh('tetap', {...b, 'mulai': kunciTanggal(hariIni)});
    } else {
      await db.ubah('tetap', id, b);
    }
    await muat();
  }

  Future<void> hapusTetap(int id) async {
    await db.hapus('tetap', {'id': id});
    await muat();
  }

  Future<void> simpanDompet(String nama, int saldoKini, {Dompet? d}) async {
    if (d == null) {
      await db.taruh('dompet', {'nama': nama, 'awal': saldoKini});
    } else {
      // Saldo awal digeser sebanyak selisihnya, jadi catatannya tidak perlu diubah.
      await db.ubah('dompet', d.id, {'nama': nama, 'awal': d.awal + saldoKini - saldo(d)});
    }
    await muat();
  }

  List<Belanja> get rencana => [
    for (final b in belanja)
      if (b.tunda == null) b,
  ];
  List<Belanja> get ditunda => [
    for (final b in belanja)
      if (b.tunda != null) b,
  ];
  int get totalRencana =>
      rencana.where((b) => b.jadi).fold(0, (a, b) => a + (b.harga ?? b.perkiraan));

  Future<void> tambahBelanja(String nama, int perkiraan, {bool tunda = false}) async {
    await db.taruh('belanja', {
      'nama': nama,
      'perkiraan': perkiraan,
      'tunda': tunda ? sekarang().add(const Duration(days: 1)).millisecondsSinceEpoch : null,
    });
    await muat();
  }

  Future<void> ubahBelanja(int id, Map<String, Object?> b) async {
    await db.ubah('belanja', id, b);
    await muat();
  }

  /// Mengembalikan barang persis seperti sebelum dihapus atau dipindah.
  Future<void> pulihkanBelanja(Belanja b) async {
    await db.taruh('belanja', b.baris());
    await muat();
  }

  Future<void> hapusBelanja(int id) async {
    await db.hapus('belanja', {'id': id});
    await muat();
  }

  /// Yang sudah ada di keranjang dicatat jadi satu pengeluaran, sisanya tetap di daftar.
  Future<void> selesaiBelanja(int dari) async {
    final beli = belanja.where((b) => b.harga != null).toList();
    if (beli.isEmpty) return;
    await db.sekaligus((d) async {
      await d.taruh(
        'transaksi',
        Transaksi(
          pada: sekarang(),
          jenis: Jenis.keluar,
          jumlah: beli.fold(0, (a, b) => a + b.harga!),
          kategori: 'Belanja',
          catatan: beli.map((b) => b.nama).join(', '),
          pos: 0,
          dompet: dari,
        ).baris(),
      );
      for (final b in beli) {
        await d.hapus('belanja', 'id', b.id);
      }
    });
    await muat();
  }
}
