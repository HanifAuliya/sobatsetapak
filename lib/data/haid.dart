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

class Masa {
  const Masa(this.id, this.mulai, this.selesai);
  final int id;
  final DateTime mulai;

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

int selisihHari(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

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
    hutangPuasa = int.parse(a['puasa_hutang'] ?? '0');
    masa = [
      for (final b in await db.semua('haid', urut: 'mulai DESC'))
        Masa(
          b['id']! as int,
          DateTime.parse(b['mulai']! as String),
          b['selesai'] == null ? null : DateTime.parse(b['selesai']! as String),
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

  /// Baru ada setelah dua masa tercatat.
  PerkiraanHaid? get perkiraan {
    final r = rataSiklus;
    if (!nyala || r == null) return null;
    final s = siklus;
    final beda = s.length < 2 ? 0 : (s.reduce(max) - s.reduce(min)) / 2;
    return PerkiraanHaid(tambahHari(masa.first.mulai, r), beda.ceil().clamp(2, 7));
  }

  int get sisaPuasa => max(0, hutangPuasa - gantiPuasa.length);

  // Perubahan ----------------------------------------------------------------

  Future<void> _atur(String k, String? v) async {
    await db.simpanPengaturan(k, v);
    await muat();
  }

  Future<void> nyalakan(bool x) => _atur('haid_nyala', x ? '1' : null);
  Future<void> aturAlarmDiam(bool x) => _atur('haid_alarm', x ? null : '0');
  Future<void> aturIngatMulai(bool x) => _atur('haid_ingat_mulai', x ? null : '0');
  Future<void> aturIngatSelesai(bool x) => _atur('haid_ingat_selesai', x ? null : '0');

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

  Future<void> simpanMasa(DateTime mulai, DateTime? selesai, {int? id}) async {
    final salah = tolak(mulai, selesai, id: id);
    if (salah != null) throw ArgumentError(salah);
    await db.taruh('haid', {
      'id': ?id,
      'mulai': kunciTanggal(mulai),
      'selesai': selesai == null ? null : kunciTanggal(selesai),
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
