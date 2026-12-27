import 'dart:math';

import 'basis_data.dart';
import 'diri.dart';
import 'jadwal.dart';
import 'kebiasaan.dart';
import 'uang.dart';

enum Arah { membaik, tetap, menurun, belum }

class Nilai {
  const Nilai(this.kunci, this.nama, this.ket, this.kini, this.lalu, this.arah);
  final String kunci, nama, ket, kini, lalu;
  final Arah arah;
}

/// Bahan evaluasi, semuanya sudah ada di memori.
class Catatan {
  const Catatan({
    required this.sholat,
    required this.rawatib,
    required this.kebiasaan,
    required this.hasil,
    required this.uang,
    required this.diri,
    this.libur = _tidakAda,
  });

  static bool _tidakAda(DateTime _) => false;

  /// Kunci: `tanggal/indeks waktu`.
  final Map<String, Status> sholat;
  final Map<String, Set<int>> rawatib;
  final List<Kebiasaan> kebiasaan;
  final Map<String, Map<int, Hasil>> hasil;
  final Uang uang;
  final Diri diri;

  /// Hari haid, tidak dihitung bolong.
  final bool Function(DateTime) libur;

  int awalWaktu(DateTime dari, DateTime sampai) => _sholat(dari, sampai, Status.awal);

  int _sholat(DateTime dari, DateTime sampai, [Status? s]) {
    final a = kunciTanggal(dari), b = '${kunciTanggal(sampai)}~';
    return sholat.entries
        .where(
          (e) => e.key.compareTo(a) >= 0 && e.key.compareTo(b) < 0 && (s == null || e.value == s),
        )
        .length;
  }

  int tercatat(DateTime dari, DateTime sampai) => _sholat(dari, sampai);

  /// Banyaknya kegiatan yang selesai di satu hari.
  int tapak(DateTime h) {
    final t = kunciTanggal(h);
    return Waktu.values.where((w) => sholat.containsKey('$t/${w.index}')).length +
        (hasil[t]?.length ?? 0) +
        (diri.sudahLatihan(h) ? 1 : 0) +
        (diri.curah.containsKey(t) ? 1 : 0) +
        diri.kegiatan.where((k) => k.tanggal == t && k.selesai).length;
  }
}

/// Akhir pembanding: bulan berjalan dibandingkan sampai tanggal yang sama.
(DateTime, DateTime, DateTime, DateTime) rentang(DateTime bulan, DateTime hariIni) {
  final awal = DateTime(bulan.year, bulan.month);
  final ujung = DateTime(bulan.year, bulan.month + 1, 0);
  final berjalan = hariIni.isBefore(ujung);
  final akhir = berjalan ? hariIni : ujung;
  final awalLalu = DateTime(bulan.year, bulan.month - 1);
  final ujungLalu = DateTime(bulan.year, bulan.month, 0);
  final akhirLalu = berjalan
      ? DateTime(awalLalu.year, awalLalu.month, min(hariIni.day, ujungLalu.day))
      : ujungLalu;
  return (awal, akhir, awalLalu, akhirLalu);
}

Iterable<DateTime> hariDi(DateTime dari, DateTime sampai) sync* {
  for (var h = dari; !h.isAfter(sampai); h = tambahHari(h, 1)) {
    yield h;
  }
}

/// Hanya fitur yang ada catatannya bulan ini atau bulan lalu.
List<Nilai> evaluasi(Catatan c, DateTime bulan, DateTime hariIni) {
  final (a, b, la, lb) = rentang(bulan, hariIni);
  final hasil = <Nilai>[];

  // [selisih] positif berarti naik. Null berarti bulan lalu belum ada catatannya.
  void tambah(
    String kunci,
    String nama,
    String ket,
    num kini,
    num lalu,
    String Function(num) tulis, {
    bool? adaLalu,
    bool kecilBagus = false,
    num? banding,
    num? bandingLalu,
  }) {
    if (kini == 0 && lalu == 0) return;
    final ada = adaLalu ?? lalu > 0;
    final x = banding ?? kini, y = bandingLalu ?? lalu;
    final d = kecilBagus ? y - x : x - y;
    hasil.add(
      Nilai(
        kunci,
        nama,
        ket,
        tulis(kini),
        ada ? tulis(lalu) : '',
        !ada
            ? Arah.belum
            : d > 0
            ? Arah.membaik
            : d < 0
            ? Arah.menurun
            : Arah.tetap,
      ),
    );
  }

  int persen(DateTime x, DateTime y) {
    final n = c.tercatat(x, y);
    return n == 0 ? 0 : (c.awalWaktu(x, y) * 100 / n).round();
  }

  final n = c.tercatat(a, b), nl = c.tercatat(la, lb);
  if (n > 0) {
    tambah(
      'sholat',
      'Sholat awal waktu',
      '${c.awalWaktu(a, b)} dari $n tercatat', //
      persen(a, b),
      persen(la, lb),
      (x) => '$x%',
      adaLalu: nl > 0,
    );
    if (hasil.isEmpty) {
      hasil.add(Nilai('sholat', 'Sholat awal waktu', '0 dari $n tercatat', '0%', '', Arah.belum));
    }
  }
  int hari(DateTime x, DateTime y, bool Function(DateTime) f) => hariDi(x, y).where(f).length;
  // Dibanding per hari yang bisa dikerjakan, supaya bulan yang ada haidnya tidak dianggap turun.
  num perHari(DateTime x, DateTime y, bool Function(DateTime) f) {
    final n = hari(x, y, (h) => !c.libur(h) || f(h));
    return n == 0 || !hariDi(la, b).any(c.libur) ? hari(x, y, f) : hari(x, y, f) / n;
  }

  bool rawatib(DateTime h) => c.rawatib[kunciTanggal(h)]?.isNotEmpty ?? false;
  tambah(
    'rawatib',
    'Rawatib',
    'Minimal satu waktu', //
    hari(a, b, rawatib),
    hari(la, lb, rawatib),
    (x) => '$x hari',
    banding: perHari(a, b, rawatib),
    bandingLalu: perHari(la, lb, rawatib),
  );
  tambah(
    'keluar',
    'Uang keluar',
    'Semua pengeluaran', //
    c.uang.keluar(a, b),
    c.uang.keluar(la, lb),
    (x) => rupiahPendek(x.toInt()),
    kecilBagus: true,
  );
  tambah(
    'sedekah',
    'Sedekah',
    'Infaq dan sedekah', //
    c.uang.sedekah(a, b),
    c.uang.sedekah(la, lb),
    (x) => rupiahPendek(x.toInt()),
  );
  tambah(
    'tabungan',
    'Tabungan',
    'Setoran ke impian', //
    c.uang.setoran(a, b),
    c.uang.setoran(la, lb),
    (x) => rupiahPendek(x.toInt()),
  );
  tambah(
    'latihan',
    'Workout',
    'Hari latihan', //
    hari(a, b, c.diri.sudahLatihan),
    hari(la, lb, c.diri.sudahLatihan),
    (x) => '$x kali',
  );
  for (final k in c.kebiasaan) {
    bool ada(DateTime h) => c.hasil[kunciTanggal(h)]?.containsKey(k.id) ?? false;
    tambah(
      'kebiasaan${k.id}',
      k.nama,
      k.ringkasHari, //
      hari(a, b, ada),
      hari(la, lb, ada),
      (x) => '$x hari',
    );
  }
  bool curah(DateTime h) => c.diri.curah.containsKey(kunciTanggal(h));
  tambah(
    'curah',
    'Curah pikiran',
    'Malam yang ada tulisannya', //
    hari(a, b, curah),
    hari(la, lb, curah),
    (x) => '$x malam',
  );
  return hasil;
}

/// Hal lain yang kelihatan dari catatan sebulan.
List<String> pola(Catatan c, DateTime bulan, DateTime hariIni) {
  final (a, b, la, lb) = rentang(bulan, hariIni);
  final h = <String>[];

  final kini = c.uang.perKategori(a, b), lalu = c.uang.perKategori(la, lb);
  if (lalu.isNotEmpty) {
    final beda = {
      for (final k in {...kini.keys, ...lalu.keys}) k: (kini[k] ?? 0) - (lalu[k] ?? 0),
    }..removeWhere((k, _) => k == 'Sedekah' || k == 'Zakat');
    if (beda.isNotEmpty) {
      final naik = beda.entries.reduce((x, y) => x.value >= y.value ? x : y);
      final turun = beda.entries.reduce((x, y) => x.value <= y.value ? x : y);
      if (turun.value < 0) h.add('${turun.key} turun ${rupiah(-turun.value)}.');
      if (naik.value > 0) h.add('${naik.key} naik ${rupiah(naik.value)}.');
    }
  }

  // Waktu sholat yang paling jarang di awal waktu, kalau datanya cukup.
  final rasio = <Waktu, double>{};
  for (final w in Waktu.values) {
    final s = [for (final d in hariDi(a, b)) ?c.sholat['${kunciTanggal(d)}/${w.index}']];
    if (s.length >= 7) rasio[w] = s.where((x) => x == Status.awal).length / s.length;
  }
  if (rasio.isNotEmpty) {
    final r = rasio.entries.reduce((x, y) => x.value <= y.value ? x : y);
    if (r.value < 0.8) {
      h.add('${r.key.nama(DateTime(2026, 1, 1))} paling jarang di awal waktu.');
    }
  }

  // Hari yang paling sering bolong.
  final lewat = hariDi(a, b).where((d) => d.isBefore(hariIni) && !c.libur(d)).toList();
  if (lewat.length >= 14) {
    final rata = <int, double>{};
    for (var i = 1; i <= 7; i++) {
      final x = lewat.where((d) => d.weekday == i).map(c.tapak).toList();
      if (x.length >= 2) rata[i] = x.reduce((p, q) => p + q) / x.length;
    }
    final semua = lewat.map(c.tapak).reduce((p, q) => p + q) / lewat.length;
    if (rata.isNotEmpty) {
      final r = rata.entries.reduce((x, y) => x.value <= y.value ? x : y);
      if (semua > 0 && r.value < semua * 0.75) {
        const nama = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
        h.add('${nama[r.key - 1]} paling sepi tapaknya.');
      }
    }
  }
  return h;
}

/// Paling banyak tiga saran untuk bulan depan, yang paling perlu di depan.
List<String> saran(Catatan c, DateTime bulan, DateTime hariIni) {
  final (a, b, la, lb) = rentang(bulan, hariIni);
  final h = <String>[];
  for (final n in evaluasi(c, bulan, hariIni).where((n) => n.arah == Arah.menurun)) {
    h.add(switch (n.kunci) {
      'sholat' => 'Sholat di awal waktu',
      'rawatib' => 'Rawatib satu waktu tiap hari',
      'sedekah' => 'Infaq tiap minggu',
      'tabungan' => 'Setor tabungan begitu gajian',
      'latihan' => 'Latihan versi ringan, asal jalan',
      'curah' => 'Tulis satu kalimat tiap malam',
      'keluar' => 'Catat uang tiap malam',
      _ => '${n.nama} versi ringan tiap jadwalnya',
    });
  }
  final kini = c.uang.perKategori(a, b), lalu = c.uang.perKategori(la, lb);
  for (final e in kini.entries) {
    final l = lalu[e.key] ?? 0;
    if (e.key != 'Sedekah' && e.key != 'Zakat' && l > 0 && e.value > l * 1.1) {
      h.add('Kurangi ${e.key.toLowerCase()}');
    }
  }
  for (final x in ['Sholat di awal waktu', 'Infaq tiap minggu', 'Tulis satu kalimat tiap malam']) {
    if (h.length < 3 && !h.contains(x)) h.add(x);
  }
  return h.take(3).toList();
}
