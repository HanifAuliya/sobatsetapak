import 'dart:convert';

import 'package:flutter/services.dart';

import 'basis_data.dart';
import 'jadwal.dart';

/// Jembatan ke kode Kotlin yang memasang dan membunyikan alarm.
class AlarmAndroid {
  static const _k = MethodChannel('sobat/alarm');

  Future<void> pasang(List<Map<String, Object>> alarm) =>
      _k.invokeMethod('pasang', jsonEncode(alarm));

  Future<void> batalTunda(String tanggal, Waktu w) =>
      _k.invokeMethod('batalTunda', {'tanggal': tanggal, 'waktu': w.index});

  /// Sholat yang dicatat lewat tombol di alarm selagi aplikasi tertutup.
  Future<List<(String, Waktu, Status)>> ambilCatatan() async {
    final s = await _k.invokeMethod<String>('ambilCatatan') ?? '[]';
    return [
      for (final m in (jsonDecode(s) as List).cast<Map<String, dynamic>>())
        (
          m['tanggal'] as String,
          Waktu.values[m['waktu'] as int],
          Status.values.byName(m['status'] as String),
        ),
    ];
  }

  Future<Izin> izin() async {
    final m = await _k.invokeMapMethod<String, Object>('izin') ?? {};
    return Izin(
      notif: m['notif'] == true,
      tepat: m['tepat'] == true,
      layar: m['layar'] == true,
      baterai: m['baterai'] == true,
      merek: '${m['merek'] ?? ''}',
    );
  }

  Future<void> bukaIzin(String jenis) => _k.invokeMethod('bukaIzin', jenis);

  Future<void> coba({
    required String nama,
    required String jam,
    required Suara suara,
    required int detik,
  }) => _k.invokeMethod('coba', {'nama': nama, 'jam': jam, 'suara': suara.name, 'detik': detik});

  Future<String?> namaAzan() => _k.invokeMethod<String>('namaAzan');
  Future<String?> pilihAzan() => _k.invokeMethod<String>('pilihAzan');
}

class Izin {
  const Izin({
    required this.notif,
    required this.tepat,
    required this.layar,
    required this.baterai,
    required this.merek,
  });
  final bool notif, tepat, layar, baterai;
  final String merek;

  bool get lengkap => notif && tepat && layar && baterai;
  bool get xiaomi => merek == 'xiaomi' || merek == 'redmi' || merek == 'poco';
  bool get samsung => merek == 'samsung';
}
