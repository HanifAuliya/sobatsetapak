import 'dart:math';

import 'diri.dart';
import 'haid.dart';
import 'jadwal.dart';
import 'kebiasaan.dart';
import 'uang.dart';

/// Pengingat di luar sholat wajib yang bisa dimatikan satu-satu.
enum Pengingat {
  sunnah('Sholat sunnah', 'Jam 20.30, kalau hari itu belum ada'),
  kebiasaan('Kebiasaan', 'Sesuai waktu tiap kebiasaan'),
  latihan('Workout', 'Jam 16.30 di hari latihan'),
  infaq('Infaq', 'Jumat jam 10.00, kalau minggu itu belum ada'),
  tagihan('Pengeluaran tetap', 'Beberapa hari sebelum jatuh tempo'),
  talangan('Talangan', 'Kalau belum diganti 3 hari'),
  curah('Curah pikiran', 'Sebelum tidur, 21.30'),
  bolong('Hari yang bolong', 'Besoknya jam 08.00 diajak versi paling ringan');

  const Pengingat(this.nama, this.ket);
  final String nama, ket;
}

/// Kebiasaan yang dijadwalkan hari itu tapi tidak dikerjakan. Yang belum pernah dikerjakan
/// sama sekali dianggap baru, jadi tidak dihitung bolong.
List<Kebiasaan> kebiasaanBolong(
  List<Kebiasaan> kebiasaan,
  Map<String, Map<int, Hasil>> hasil,
  DateTime h,
) {
  final hariItu = hasil[kunciTanggal(h)];
  return [
    for (final k in kebiasaan)
      if (k.aktif &&
          k.pada(h) &&
          !(hariItu?.containsKey(k.id) ?? false) &&
          hasil.values.any((x) => x.containsKey(k.id)))
        k,
  ];
}

String ajakanRingan(Kebiasaan k) => k.ringan.isEmpty
    ? 'Hari ini ${k.nama} sebentar saja juga dihitung.'
    : 'Hari ini cukup versi ringannya: ${k.ringan}.';

/// Jam tenang dalam menit sejak tengah malam, dan jumlah pengingat paling banyak sehari.
class BatasPengingat {
  const BatasPengingat({this.dari = 22 * 60, this.sampai = 4 * 60, this.sehari = 4});

  factory BatasPengingat.baca(Map<String, String> a) => BatasPengingat(
    dari: int.parse(a['tenang_dari'] ?? '1320'),
    sampai: int.parse(a['tenang_sampai'] ?? '240'),
    sehari: int.parse(a['ingat_batas'] ?? '4'),
  );

  final int dari, sampai;

  /// Nol berarti tanpa batas.
  final int sehari;

  /// Jam mulai dan selesainya sama berarti tidak ada jam tenang.
  bool get adaTenang => dari != sampai;

  bool tenangPada(DateTime? d) => d != null && tenang(d);

  bool tenang(DateTime d) {
    final m = d.hour * 60 + d.minute;
    if (!adaTenang) return false;
    return dari < sampai ? m >= dari && m < sampai : m >= dari || m < sampai;
  }
}

/// Makin kecil makin didahulukan kalau sehari kebanyakan pengingat.
int _urutan(int kode) => switch (kode) {
  >= 70000 => 4,
  >= 60000 => 0,
  50002 => 2,
  50003 => 3,
  50005 => 5,
  50004 => 6,
  50001 => 7,
  50006 || 50007 => 1,
  50008 => 0,
  50009 => 3,
  _ => 1,
};

/// Membuang pengingat di jam tenang dan yang melebihi batas sehari. Alarm sholat tidak disentuh.
/// [terkirim] adalah jumlah pengingat yang sudah muncul hari ini.
List<Map<String, Object>> batasiPengingat(
  List<Map<String, Object>> semua,
  BatasPengingat b, {
  required DateTime kini,
  int terkirim = 0,
}) {
  final hasil = <Map<String, Object>>[], perHari = <DateTime, List<Map<String, Object>>>{};
  for (final x in semua) {
    final at = DateTime.fromMillisecondsSinceEpoch(x['at']! as int);
    if (x['jenis'] != 'kebiasaan') {
      hasil.add(x);
    } else if (!b.tenang(at)) {
      (perHari[tanggalSaja(at)] ??= []).add(x);
    }
  }
  int banding(Map<String, Object> x, Map<String, Object> y) {
    final u = _urutan(x['waktu']! as int).compareTo(_urutan(y['waktu']! as int));
    return u != 0 ? u : (x['at']! as int).compareTo(y['at']! as int);
  }

  for (final e in perHari.entries) {
    if (b.sehari == 0) {
      hasil.addAll(e.value);
      continue;
    }
    final sisa = b.sehari - (e.key == tanggalSaja(kini) ? terkirim : 0);
    if (sisa > 0) hasil.addAll((e.value..sort(banding)).take(sisa));
  }
  return hasil..sort((x, y) => (x['at']! as int).compareTo(y['at']! as int));
}

/// Bentuknya sama dengan hasil `susunAlarm`, jadi bisa langsung digabung.
List<Map<String, Object>> susunPengingat({
  required DateTime kini,
  required Set<Pengingat> aktif,
  required Uang uang,
  required Diri diri,
  required bool adaSunnahHariIni,
  Haid? haid,
  List<Kebiasaan> kebiasaan = const [],
  Map<String, Map<int, Hasil>> hasilKebiasaan = const {},
  int hari = 30,
}) {
  final hasil = <Map<String, Object>>[];
  void tambah(Pengingat? p, int kode, DateTime h, int menit, String nama, String isi) {
    final at = DateTime(h.year, h.month, h.day, menit ~/ 60, menit % 60);
    if ((p != null && !aktif.contains(p)) || !at.isAfter(kini)) return;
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
    final libur = haid != null && haid.alarmMatiPada(h);
    if (!libur && (i > 0 || !adaSunnahHariIni)) {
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
  // Cukup sampai besok, supaya tidak menumpuk kalau aplikasinya lama tidak dibuka.
  for (var i = 0; i < 2; i++) {
    final h = tambahHari(kini, i);
    final sudah = hasilKebiasaan[kunciTanggal(h)];
    final lewat = [
      for (final k in kebiasaanBolong(kebiasaan, hasilKebiasaan, tambahHari(h, -1)))
        if (!(sudah?.containsKey(k.id) ?? false)) k,
    ];
    if (lewat.isEmpty) continue;
    final k = lewat.first;
    tambah(
      Pengingat.bolong,
      50005,
      h,
      8 * 60, //
      lewat.length == 1 ? 'Kemarin ${k.nama} bolong' : 'Kemarin ${lewat.length} kebiasaan bolong',
      '${ajakanRingan(k)} Jangan bolong dua kali.',
    );
  }
  // Isinya sengaja tidak menyebut haid, karena bisa terbaca orang lain di layar kunci.
  if (haid != null && haid.nyala) {
    final m = haid.berjalan, k = haid.perkiraan;
    if (m != null && haid.ingatSelesai) {
      for (var n = max(2, haid.lamanya - 2); n <= Haid.palingLama; n++) {
        tambah(
          null,
          50006,
          tambahHari(m.mulai, n - 1),
          9 * 60, //
          'Cek catatan pribadimu',
          n == Haid.palingLama
              ? 'Kalau tidak ditandai selesai, alarm sholat bunyi lagi besok.'
              : 'Masih berjalan atau sudah selesai? Tandai di aplikasi, ya.',
        );
      }
    } else if (m == null && k != null && haid.ingatMulai) {
      tambah(
        null,
        50007,
        tambahHari(k.dari, -2),
        9 * 60, //
        'Cek catatan pribadimu',
        'Ada perkiraan untuk beberapa hari ke depan.',
      );
    }
  }
  if (haid != null) {
    for (var i = 0; i < 14; i++) {
      final h = tambahHari(kini, i + 1);
      if (!haid.jadwalPuasa(h) || haid.gantiPuasa.contains(kunciTanggal(h))) continue;
      tambah(
        null,
        50009,
        tambahHari(kini, i),
        19 * 60 + 45, //
        'Besok jadwal puasa qadha',
        'Sisa ${haid.sisaPuasa} hari. Siapkan sahurnya, yuk.',
      );
    }
  }
  if (uang.gaji > 0 && uang.ingatGajian != null) {
    for (final g in uang.gajianBerikutnya(2, mulaiHariIni: true)) {
      if (g == tanggalSaja(kini) && !uang.waktunyaGajian) continue;
      tambah(
        null,
        50008,
        tambahHari(g, -uang.ingatGajian!),
        9 * 60, //
        uang.ingatGajian == 0 ? 'Hari ini gajian' : 'Besok gajian',
        uang.otomatisSejak == null
            ? 'Kalau sudah masuk, konfirmasi supaya langsung dibagi.'
            : 'Gajinya dicatat dan dibagi begitu aplikasi dibuka.',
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
