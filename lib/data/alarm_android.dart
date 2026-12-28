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
    required Waktu waktu,
    required String nama,
    required String jam,
    required Suara suara,
    required int detik,
  }) => _k.invokeMethod('coba', {
    'waktu': waktu.index,
    'nama': nama,
    'jam': jam,
    'suara': suara.name,
    'detik': detik,
  });

  /// Membuka pemilih tempat simpan. False kalau dibatalkan.
  Future<bool> simpanBerkas(String nama, String mime, Uint8List isi) async =>
      await _k.invokeMethod<bool>('simpanBerkas', {'nama': nama, 'mime': mime, 'isi': isi}) ??
      false;

  /// Null kalau dibatalkan.
  Future<Uint8List?> bukaBerkas() => _k.invokeMethod<Uint8List>('bukaBerkas');

  /// Sidik jari, wajah, atau kunci layar HP.
  Future<bool> kunciHp({bool cek = false}) async =>
      await _k.invokeMethod<bool>('kunciHp', cek) ?? false;

  Future<String?> namaAzan() => _k.invokeMethod<String>('namaAzan');
  Future<void> azanBawaan() => _k.invokeMethod('azanBawaan');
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
