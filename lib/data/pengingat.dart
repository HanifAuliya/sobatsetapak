import 'diri.dart';
import 'jadwal.dart';
import 'uang.dart';

/// Pengingat di luar sholat wajib yang bisa dimatikan satu-satu.
enum Pengingat {
  sunnah('Sholat sunnah', 'Jam 20.30, kalau hari itu belum ada'),
  kebiasaan('Kebiasaan', 'Sesuai waktu tiap kebiasaan'),
  latihan('Workout', 'Jam 16.30 di hari latihan'),
  infaq('Infaq', 'Jumat jam 10.00, kalau minggu itu belum ada'),
  tagihan('Pengeluaran tetap', 'Beberapa hari sebelum jatuh tempo'),
  talangan('Talangan', 'Kalau belum diganti 3 hari'),
  curah('Curah pikiran', 'Sebelum tidur, 21.30');

  const Pengingat(this.nama, this.ket);
  final String nama, ket;
}

/// Bentuknya sama dengan hasil `susunAlarm`, jadi bisa langsung digabung.
List<Map<String, Object>> susunPengingat({
  required DateTime kini,
  required Set<Pengingat> aktif,
  required Uang uang,
  required Diri diri,
  required bool adaSunnahHariIni,
  int hari = 30,
}) {
  final hasil = <Map<String, Object>>[];
  void tambah(Pengingat p, int kode, DateTime h, int menit, String nama, String isi) {
    final at = DateTime(h.year, h.month, h.day, menit ~/ 60, menit % 60);
    if (!aktif.contains(p) || !at.isAfter(kini)) return;
    hasil.add({
      'at': at.millisecondsSinceEpoch,
      'tanggal': kunciTanggal(h),
      // Dijauhkan dari kode sholat (0 sampai 4) dan kebiasaan (100 ke atas).
      'waktu': kode,
      'nama': nama,
      'jam': jam(at),
      'jenis': 'kebiasaan',
      'suara': Suara.mati.name,
      'isi': isi,
    });
  }

  for (var i = 0; i < hari; i++) {
    final h = tambahHari(kini, i);
    if (i > 0 || !adaSunnahHariIni) {
      tambah(
        Pengingat.sunnah,
        50001,
        h,
        20 * 60 + 30, //
        'Sholat sunnah',
        'Belum ada yang tercatat hari ini. Witir masih sempat.',
      );
    }
    if (diri.jadwalLatihan(h) && !diri.sudahLatihan(h)) {
      final g = diri.gerakanAktif.first;
      tambah(
        Pengingat.latihan,
        50002,
        h,
        16 * 60 + 30, //
        'Waktunya gerak',
        '${g.nama} ${g.target} ${g.satuan}. Lagi capek? Versi 5 menit juga dihitung.',
      );
    }
    final mingguIni = tambahHari(h, 1 - h.weekday) == tambahHari(kini, 1 - kini.weekday);
    if (h.weekday == DateTime.friday &&
        uang.targetInfaq > 0 &&
        !(mingguIni && uang.infaqMingguIni)) {
      tambah(
        Pengingat.infaq,
        50003,
        h,
        10 * 60, //
        'Infaq minggu ini',
        'Targetmu ${rupiah(uang.targetInfaq)}. Sisihkan sekarang, yuk.',
      );
    }
    if (!diri.curah.containsKey(kunciTanggal(h))) {
      tambah(
        Pengingat.curah,
        50004,
        h,
        21 * 60 + 30, //
        'Curah pikiran',
        'Satu kalimat juga cukup sebelum tidur.',
      );
    }
  }
  for (final t in uang.belumBayar) {
    final tempo = uang.jatuhTempo(t)!;
    final h = tambahHari(tempo, -t.ingat);
    tambah(
      Pengingat.tagihan,
      60000 + t.id,
      h,
      9 * 60, //
      '${t.nama} ${rupiah(t.jumlah)}',
      t.ingat == 0 ? 'Jatuh tempo hari ini.' : 'Jatuh tempo ${t.ingat} hari lagi.',
    );
  }
  for (final t in uang.belumDiganti) {
    final tiga = tambahHari(t.tanggal, 3);
    tambah(
      Pengingat.talangan,
      70000 + t.id,
      tiga,
      10 * 60, //
      '${t.nama} belum mengganti',
      '${rupiah(t.jumlah)}${t.untuk.isEmpty ? '' : ', ${t.untuk}'}',
    );
  }
  return hasil;
}
