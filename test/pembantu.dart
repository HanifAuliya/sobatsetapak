import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobat_setapak/data/alarm_android.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/layar/panggung.dart';
import 'package:sobat_setapak/pengendali.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final kini = DateTime(2026, 12, 24, 16, 40);

Future<Pengendali> mulai(WidgetTester t, {bool awal = false}) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.75;
  addTearDown(t.view.reset);
  for (final (n, f) in [('Bricolage', 'BricolageGrotesque'), ('Figtree', 'Figtree')]) {
    await (FontLoader(n)..addFont(rootBundle.load('assets/fonts/$f.ttf'))).load();
  }
  final ikon = File(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (ikon.existsSync()) {
    final b = ikon.readAsBytesSync();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(b)))).load();
  }
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('sobat/alarm'),
    (m) async => switch (m.method) {
      'ambilCatatan' => '[]',
      'izin' => {'notif': true, 'tepat': true, 'layar': true, 'baterai': true, 'merek': 'samsung'},
      'kunciHp' => false,
      _ => null,
    },
  );
  final p = (await t.runAsync(() async {
    final db = await BasisData.buka(
      pabrik: databaseFactoryFfiNoIsolate,
      lokasi: inMemoryDatabasePath,
    );
    addTearDown(() => t.runAsync(db.tutup));
    final p = Pengendali(db, AlarmAndroid(), jamSekarang: () => kini);
    await p.muat();
    if (!awal) await p.simpanPengaturan('awal_selesai', '1');
    return p;
  }))!;
  await t.pumpWidget(
    Panggung(
      p,
      dbContoh: () =>
          BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: inMemoryDatabasePath),
    ),
  );
  await t.pump();
  return p;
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

Future<void> cocok(String nama) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('gambar/$nama.png'));
