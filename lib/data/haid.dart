import 'dart:math';

import 'package:flutter/foundation.dart';

import 'basis_data.dart';
import 'jadwal.dart';

enum Deras {
  bercak('Bercak'),
  sedikit('Sedikit'),
  sedang('Sedang'),
  banyak('Banyak');

  const Deras(this.nama);
  final String nama;
}

enum Kelamin {
  perempuan('Perempuan'),
  lakiLaki('Laki-laki');

  const Kelamin(this.nama);
  final String nama;
}

class Masa {
  const Masa(this.id, this.mulai, this.selesai, {this.mulaiWaktu, this.selesaiWaktu});
  final int id;
  final DateTime mulai;

  /// Waktu sholat saat haid mulai, dan saat suci. Null berarti seharian.
  final Waktu? mulaiWaktu, selesaiWaktu;

  /// Hari terakhir, ikut dihitung. Null kalau masih berjalan.
  final DateTime? selesai;
}

class HarianHaid {
  const HarianHaid({this.deras, this.keluhan = const {}, this.suasana, this.isi = ''});
  final Deras? deras;
  final Set<String> keluhan;
  final int? suasana;
  final String isi;

  bool get kosong => deras == null && keluhan.isEmpty && suasana == null && isi.isEmpty;
}

/// Perkiraan hari pertama masa berikutnya, sebagai rentang.
class PerkiraanHaid {
  const PerkiraanHaid(this.tengah, this.longgar);
  final DateTime tengah;
  final int longgar;
  DateTime get dari => tambahHari(tengah, -longgar);
  DateTime get sampai => tambahHari(tengah, longgar);
}

/// Perkiraan enam hari subur: lima hari sebelum ovulasi dan hari ovulasinya.
class MasaSubur {
  const MasaSubur(this.ovulasi);
  final DateTime ovulasi;
  DateTime get dari => tambahHari(ovulasi, -5);
  bool pada(DateTime h) => !h.isBefore(dari) && !h.isAfter(ovulasi);
}

int selisihHari(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Tahun, bulan, dan tanggal hijriah menurut hitungan. Bisa beda sehari dari penetapan resmi.
(int, int, int) hijriah(DateTime h) {
  final jd = DateTime.utc(h.year, h.month, h.day).difference(DateTime.utc(2000)).inDays + 2451545;
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
  final m = (24 * l) ~/ 709;
  return (30 * n + j - 30, m, l - (709 * m) ~/ 24);
}

/// Kira-kira 1 Ramadan sesudah [h].
DateTime ramadanBerikutnya(DateTime h) {
  var x = tambahHari(tanggalSaja(h), 1);
  while (true) {
    final (_, b, t) = hijriah(x);
    if (b == 9 && t == 1) return x;
    x = tambahHari(x, 1);
  }
}

/// Catatan haid. Mati sejak awal, dinyalakan dari Profil. Kalau dimatikan, catatannya tetap
/// tersimpan tapi tidak memengaruhi apa pun.
class Haid extends ChangeNotifier {
  Haid(this.db, this.sekarang);
  final BasisData db;
  final DateTime Function() sekarang;

  /// Batas paling lama haid. Lewat dari ini sholat dihitung dan alarmnya bunyi seperti biasa.
  static const palingLama = 15;
  static const pilihanKeluhan = [
    'Kram', 'Pusing', 'Pegal', 'Lemas', 'Mual', 'Jerawat', 'Susah tidur', 'Mudah lapar', //
  ];

  bool nyala = false;
  bool alarmDiam = true;
  bool ingatMulai = true;
  bool ingatSelesai = true;

  /// Di luar menunya ditulis "Libur" saja.
  bool samar = true;
  bool pakaiPin = false;

  /// Perkiraan dari pengguna, dipakai sebelum ada rata-ratanya sendiri.
  int biasaLama = 7, biasaJarak = 28;

  /// Hari mengganti puasa, bit pertama Senin. Awalnya Senin dan Kamis.
  int hariPuasa = 9;

  /// Yang tetap dikerjakan selama haid: dzikir dan murottal. Kuncinya tanggal.
  Map<String, Set<String>> amalan = {};

  /// Terbaru di depan.
  List<Masa> masa = [];

  /// Kuncinya tanggal.
  Map<String, HarianHaid> harian = {};

  /// Puasa Ramadan yang belum diganti saat mulai dicatat, dan tanggal menggantinya.
  int hutangPuasa = 0;
  Set<String> gantiPuasa = {};

  DateTime get hariIni => tanggalSaja(sekarang());

  Future<void> muat() async {
    final a = await db.pengaturan();
    nyala = a['haid_nyala'] == '1';
    alarmDiam = a['haid_alarm'] != '0';
    ingatMulai = a['haid_ingat_mulai'] != '0';
    ingatSelesai = a['haid_ingat_selesai'] != '0';
    samar = a['haid_samar'] != '0';
    pakaiPin = a['haid_pin'] == '1';
    biasaLama = int.parse(a['haid_lama'] ?? '7');
    biasaJarak = int.parse(a['haid_jarak'] ?? '28');
    hariPuasa = int.parse(a['puasa_hari'] ?? '9');
    amalan = {};
    for (final b in await db.semua('amalan')) {
      (amalan[b['tanggal']! as String] ??= {}).add(b['nama']! as String);
    }
    hutangPuasa = int.parse(a['puasa_hutang'] ?? '0');
    masa = [
      for (final b in await db.semua('haid', urut: 'mulai DESC'))
        Masa(
          b['id']! as int,
          DateTime.parse(b['mulai']! as String),
          b['selesai'] == null ? null : DateTime.parse(b['selesai']! as String),
          mulaiWaktu: _waktu(b['mulai_waktu']),
          selesaiWaktu: _waktu(b['selesai_waktu']),
        ),
    ];
    harian = {
      for (final b in await db.semua('haid_harian'))
        b['tanggal']! as String: HarianHaid(
          deras: b['deras'] == null ? null : Deras.values.byName(b['deras']! as String),
          keluhan: {
            for (final k in (b['keluhan']! as String).split(','))
              if (k.isNotEmpty) k,
          },
          suasana: b['suasana'] as int?,
          isi: b['isi']! as String,
        ),
    };
    gantiPuasa = {for (final b in await db.semua('puasa_ganti')) b['tanggal']! as String};
    notifyListeners();
  }

  static Waktu? _waktu(Object? i) => i == null ? null : Waktu.values[i as int];

  // Hitungan ---------------------------------------------------------------

  DateTime _batas(Masa m) => tambahHari(m.mulai, palingLama - 1);

  /// Masa yang belum ditandai selesai.
  Masa? get berjalan {
    final m = masa.where((m) => m.selesai == null).firstOrNull;
    return nyala && m != null && !m.mulai.isAfter(hariIni) ? m : null;
  }

  /// Hari ini sedang haid dan belum lewat batasnya.
  bool get sedang => berjalan != null && !hariIni.isAfter(_batas(berjalan!));

  /// Hari ke berapa, mulai dari satu.
  int? get hariKe => berjalan == null ? null : selisihHari(berjalan!.mulai, hariIni) + 1;
  bool get kelamaan => (hariKe ?? 0) > palingLama;

  Masa? masaPada(DateTime h) =>
      masa.where((m) => !h.isBefore(m.mulai) && !h.isAfter(m.selesai ?? hariIni)).firstOrNull;

  /// Hari yang sholatnya tidak dianggap bolong.
  bool pada(DateTime h) {
    if (!nyala) return false;
    final m = masaPada(tanggalSaja(h));
    return m != null && !h.isAfter(_batas(m));
  }

  /// Sholat [w] di hari [h] tidak dihitung. Di hari pertama dan terakhir ada waktu yang tetap
  /// dihitung, yaitu sebelum haid mulai dan sesudah suci.
  bool libur(DateTime h, Waktu w) {
    if (!pada(h)) return false;
    final m = masaPada(tanggalSaja(h))!, t = tanggalSaja(h);
    if (t == m.mulai && m.mulaiWaktu != null && w.index < m.mulaiWaktu!.index) return false;
    if (t == m.selesai && m.selesaiWaktu != null && w.index >= m.selesaiWaktu!.index) return false;
    return true;
  }

  /// Alarm sholat hari [h] didiamkan. Berhenti sendiri setelah batasnya, supaya alarm tidak
  /// mati terus kalau lupa menandai selesai.
  bool alarmMatiPada(DateTime h) {
    final m = berjalan;
    return alarmDiam && m != null && !h.isBefore(m.mulai) && !tanggalSaja(h).isAfter(_batas(m));
  }

  int lama(Masa m) => selisihHari(m.mulai, m.selesai ?? hariIni) + 1;

  static int? _rata(List<int> x) =>
      x.isEmpty ? null : (x.reduce((a, b) => a + b) / x.length).round();

  int? get rataLama => _rata(masa.where((m) => m.selesai != null).take(6).map(lama).toList());

  /// Jarak antar hari pertama. Jarak yang terlalu jauh berarti ada yang lupa dicatat.
  List<int> get siklus => [
    for (var i = 0; i + 1 < masa.length && i < 6; i++)
      if (selisihHari(masa[i + 1].mulai, masa[i].mulai) case final n when n <= 60) n,
  ];
  int? get rataSiklus => _rata(siklus);

  int get lamanya => rataLama ?? biasaLama;
  int get jaraknya => rataSiklus ?? biasaJarak;

  /// Kira-kira hari terakhir masa yang sedang berjalan.
  DateTime? get kiraSelesai => berjalan == null ? null : tambahHari(berjalan!.mulai, lamanya - 1);

  /// Berapa kali tiap keluhan muncul, dihitung per masa, dan hari ke berapa biasanya.
  List<(String, int, List<int>)> get seringMuncul {
    final kali = <String, Set<int>>{}, hari = <String, Map<int, int>>{};
    for (final e in harian.entries) {
      final h = DateTime.parse(e.key), m = masaPada(h);
      if (m == null) continue;
      for (final k in e.value.keluhan) {
        (kali[k] ??= {}).add(m.id);
        final n = selisihHari(m.mulai, h) + 1;
        (hari[k] ??= {}).update(n, (x) => x + 1, ifAbsent: () => 1);
      }
    }
    final urut = kali.keys.toList()..sort((a, b) => kali[b]!.length.compareTo(kali[a]!.length));
    return [
      for (final k in urut.take(4))
        (
          k,
          kali[k]!.length,
          ((hari[k]!.keys.toList()..sort((a, b) {
                final u = hari[k]![b]!.compareTo(hari[k]![a]!);
                return u != 0 ? u : a.compareTo(b);
              }))
              .take(2)
              .toList()
            ..sort()),
        ),
    ];
  }

  PerkiraanHaid? get perkiraan {
    if (!nyala || masa.isEmpty) return null;
    final s = siklus;
    final beda = s.length < 2 ? 0 : (s.reduce(max) - s.reduce(min)) / 2;
    return PerkiraanHaid(tambahHari(masa.first.mulai, jaraknya), beda.ceil().clamp(2, 7));
  }

  /// Siklus ini dan sesudahnya. Ovulasi dihitung mundur 14 hari dari perkiraan haid berikutnya.
  /// Kosong kalau haidnya sudah lewat dari perkiraan, karena hitungannya tidak berlaku lagi.
  List<MasaSubur> get subur {
    final k = perkiraan;
    if (k == null || hariIni.isAfter(k.sampai)) return const [];
    return [
      for (final n in [0, jaraknya]) MasaSubur(tambahHari(k.tengah, n - 14)),
    ];
  }

  int get sisaPuasa => max(0, hutangPuasa - gantiPuasa.length);

  /// Jadwal mengganti puasa di hari [h]. Hari yang dilarang berpuasa dilewati.
  bool jadwalPuasa(DateTime h) =>
      (sisaPuasa > 0 || gantiPuasa.contains(kunciTanggal(h))) &&
      hariPuasa & (1 << (h.weekday - 1)) != 0 &&
      !pada(h) &&
      berjalan == null &&
      !_tanpaQadha(h);

  static bool _tanpaQadha(DateTime h) {
    final (_, b, t) = hijriah(h);
    // Kalendernya hitungan, bisa beda sehari dari penetapan. Jadi dilonggarkan sehari.
    return b == 9 || (b == 10 && t <= 2) || (b == 12 && t >= 9 && t <= 14);
  }

  // Perubahan ----------------------------------------------------------------

  Future<void> _atur(String k, String? v) async {
    await db.simpanPengaturan(k, v);
    await muat();
  }

  Future<void> nyalakan(bool x) => _atur('haid_nyala', x ? '1' : null);
  Future<void> aturAlarmDiam(bool x) => _atur('haid_alarm', x ? null : '0');
  Future<void> aturIngatMulai(bool x) => _atur('haid_ingat_mulai', x ? null : '0');
  Future<void> aturIngatSelesai(bool x) => _atur('haid_ingat_selesai', x ? null : '0');
  Future<void> aturSamar(bool x) => _atur('haid_samar', x ? null : '0');
  Future<void> aturPin(bool x) => _atur('haid_pin', x ? '1' : null);
  Future<void> aturLama(int n) => _atur('haid_lama', '${n.clamp(1, palingLama)}');
  Future<void> aturJarak(int n) => _atur('haid_jarak', '${n.clamp(18, 60)}');
  Future<void> aturHariPuasa(int n) => _atur('puasa_hari', '$n');

  Future<void> catatAmalan(String nama) async {
    final t = kunciTanggal(hariIni), b = {'tanggal': t, 'nama': nama};
    amalan[t]?.contains(nama) ?? false ? await db.hapus('amalan', b) : await db.taruh('amalan', b);
    await muat();
  }

  Future<void> hapusSemua() async {
    await db.sekaligus((d) async {
      for (final m in masa) {
        await d.hapus('haid', 'id', m.id);
      }
      for (final t in harian.keys) {
        await d.hapus('haid_harian', 'tanggal', t);
      }
    });
    await muat();
  }

  /// Alasan tanggalnya tidak bisa dipakai, atau null kalau bisa.
  String? tolak(DateTime mulai, DateTime? selesai, {int? id}) {
    if (mulai.isAfter(hariIni) || (selesai?.isAfter(hariIni) ?? false)) {
      return 'Tanggalnya belum lewat.';
    }
    if (selesai != null && selesai.isBefore(mulai)) return 'Selesainya sebelum mulai.';
    for (final m in masa.where((m) => m.id != id)) {
      if (!mulai.isAfter(m.selesai ?? hariIni) && !(selesai ?? hariIni).isBefore(m.mulai)) {
        return 'Bertumpuk dengan catatan ${m.mulai.day}/${m.mulai.month}.';
      }
    }
    return null;
  }

  Future<void> simpanMasa(
    DateTime mulai,
    DateTime? selesai, {
    int? id,
    Waktu? mulaiWaktu,
    Waktu? selesaiWaktu,
  }) async {
    final salah = tolak(mulai, selesai, id: id);
    if (salah != null) throw ArgumentError(salah);
    await db.taruh('haid', {
      'id': ?id,
      'mulai': kunciTanggal(mulai),
      'mulai_waktu': mulaiWaktu?.index,
      'selesai': selesai == null ? null : kunciTanggal(selesai),
      'selesai_waktu': selesaiWaktu?.index,
    });
    await muat();
  }

  Future<void> hapusMasa(int id) async {
    await db.hapus('haid', {'id': id});
    await muat();
  }

  Future<void> simpanHarian(DateTime h, HarianHaid x) async {
    final t = kunciTanggal(h);
    if (x.kosong) {
      await db.hapus('haid_harian', {'tanggal': t});
    } else {
      await db.taruh('haid_harian', {
        'tanggal': t,
        'deras': x.deras?.name,
        'keluhan': x.keluhan.join(','),
        'suasana': x.suasana,
        'isi': x.isi,
      });
    }
    await muat();
  }

  Future<void> aturHutangPuasa(int n) => _atur('puasa_hutang', n <= 0 ? null : '$n');

  Future<void> catatGantiPuasa(DateTime h, bool sudah) async {
    final b = {'tanggal': kunciTanggal(h)};
    sudah ? await db.taruh('puasa_ganti', b) : await db.hapus('puasa_ganti', b);
    await muat();
  }
}
