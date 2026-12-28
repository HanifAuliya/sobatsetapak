import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/alarm_android.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/layar/panggung.dart';
import 'package:sobat_setapak/pengendali.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final kini = DateTime(2026, 12, 24, 16, 40);
  late BasisData db;
  late Pengendali p;
  late List terpasang;
  var titipan = '[]';

  Future<void> siapkan(WidgetTester t, {bool izin = true}) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    for (final (n, f) in [('Bricolage', 'BricolageGrotesque'), ('Figtree', 'Figtree')]) {
      await (FontLoader(n)..addFont(rootBundle.load('assets/fonts/$f.ttf'))).load();
    }
    terpasang = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('sobat/alarm'),
      (m) async {
        switch (m.method) {
          case 'pasang':
            terpasang = jsonDecode(m.arguments as String) as List;
          case 'ambilCatatan':
            final s = titipan;
            titipan = '[]';
            return s;
          case 'izin':
            return {
              'notif': izin,
              'tepat': true,
              'layar': true,
              'baterai': izin,
              'merek': 'xiaomi',
            };
        }
        return null;
      },
    );
    await t.runAsync(() async {
      db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: inMemoryDatabasePath);
      p = Pengendali(db, AlarmAndroid(), jamSekarang: () => kini);
      await p.muat();
      await p.simpanPengaturan('awal_selesai', '1');
    });
    addTearDown(() => t.runAsync(db.tutup));
    await t.pumpWidget(Panggung(p));
    await t.pump();
  }

  Future<void> ketuk(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.runAsync(() async {
      await t.tap(f);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
  }

  testWidgets('dari pilih kota sampai mencatat sholat', (t) async {
    await siapkan(t);
    expect(find.text('Mulai dari lokasimu'), findsOneWidget);
    await ketuk(t, find.text('Pilih lokasi'));
    await ketuk(t, find.text('Makassar'));
    await ketuk(t, find.text('Sholat'));
    expect(find.text('Sholat wajib'), findsOneWidget);
    expect(terpasang, isNotEmpty);

    await ketuk(t, find.text('Catat').first);
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/sholat.png'));
    await ketuk(t, find.text('Awal waktu'));
    expect(p.catatan['2026-12-24/0'], Status.awal);
    final ulang = await t.runAsync(() => db.sholat(kini, kini));
    expect(ulang, {'2026-12-24/0': Status.awal});

    await ketuk(t, find.text('Dhuha'));
    expect(p.sunnahHariIni, hasLength(1));
  });

  testWidgets('atur alarm tersimpan dan alarm disusun ulang', (t) async {
    await siapkan(t);
    await t.runAsync(() => p.simpanLokasi(const Lokasi('Makassar', -5.1477, 119.4327)));
    await t.pump();
    await ketuk(t, find.text('Sholat'));
    await ketuk(t, find.text('Atur alarm'));
    expect(find.text('Azan bawaan'), findsOneWidget);
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/atur_alarm_azan.png'));
    await ketuk(t, find.text('Maghrib').last);
    await ketuk(t, find.text('Getar'));
    await ketuk(t, find.byTooltip('Tambah'));
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/atur_alarm.png'));
    await ketuk(t, find.text('Simpan'));
    final a = (await t.runAsync(() => db.aturAlarm()))![Waktu.maghrib]!;
    expect((a.suara, a.koreksi), (Suara.getar, 1));
    expect(terpasang.firstWhere((x) => x['waktu'] == 3)['suara'], 'getar');
  });

  testWidgets('izin kurang diperingatkan, catatan dari alarm masuk', (t) async {
    titipan = '[{"tanggal":"2026-12-24","waktu":2,"status":"awal"}]';
    await siapkan(t, izin: false);
    await t.runAsync(() => p.simpanLokasi(const Lokasi('Makassar', -5.1477, 119.4327)));
    await t.pump();
    expect(p.catatan['2026-12-24/2'], Status.awal);
    await ketuk(t, find.text('Alarm belum siap'));
    expect(find.text('Mulai otomatis'), findsOneWidget);
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/izin.png'));
  });

  testWidgets('buat kebiasaan, kerjakan, lihat kalendernya', (t) async {
    await siapkan(t);
    await t.runAsync(() => p.simpanLokasi(const Lokasi('Makassar', -5.1477, 119.4327)));
    await t.pump();
    await ketuk(t, find.text('Tambah').first);
    await ketuk(t, find.text('Kebiasaan lain'));
    await t.enterText(find.byType(TextField).first, 'Belajar');
    await ketuk(t, find.text('Durasi'));
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/form.png'));
    await t.enterText(find.byType(TextField).last, 'Baca 1 halaman');
    await ketuk(t, find.text('Simpan kebiasaan'));
    expect(p.kebiasaan.single.judul, 'Belajar 30 menit');
    expect(
      terpasang.where((x) => x['waktu'] >= 100 && x['waktu'] < 50000 && x['jenis'] == 'kebiasaan'),
      hasLength(60),
    );

    await t.drag(find.byType(ListView).first, const Offset(0, 1500));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('0 dari 7 tapak'), findsOneWidget);
    await ketuk(t, find.text('Selesai'));
    await ketuk(t, find.text('Penuh, 30 menit'));
    expect(p.hasil.values.single.nilai, 30);
    expect(
      terpasang.where((x) => x['waktu'] >= 100 && x['waktu'] < 50000 && x['jenis'] == 'kebiasaan'),
      hasLength(59),
    );
    await t.drag(find.byType(ListView).first, const Offset(0, 1500));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('1 dari 7 tapak'), findsOneWidget);
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/hari_ini.png'));

    await ketuk(t, find.text('Belajar 30 menit'));
    expect(find.text('30 dari 30 menit'), findsOneWidget);
    await expectLater(find.byType(Aplikasi), matchesGoldenFile('gambar/kebiasaan.png'));
  });
}
