import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/alarm_android.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/haid.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/data/uang.dart';
import 'package:sobat_setapak/pengendali.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Android extends AlarmAndroid {
  List<Map<String, Object>> terpasang = [];
  @override
  Future<void> pasang(List<Map<String, Object>> alarm) async => terpasang = alarm;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BasisData db;
  late _Android android;
  late Pengendali p;
  var kini = DateTime(2026, 12, 10, 8);
  DateTime tgl(int h, [int bulan = 12]) => DateTime(2026, bulan, h);

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('sobat/alarm'),
      (m) async => m.method == 'ambilCatatan' ? '[]' : null,
    );
    kini = DateTime(2026, 12, 10, 8);
    db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: inMemoryDatabasePath);
    android = _Android();
    p = Pengendali(db, android, jamSekarang: () => kini);
    await db.simpanLokasi(const Lokasi('Makassar', -5.147, 119.432));
    await p.muat();
  });
  tearDown(() => db.tutup());

  Iterable<String> sholat() =>
      android.terpasang.where((x) => x['jenis'] != 'kebiasaan').map((x) => x['tanggal']! as String);

  test('mati sejak awal dan tidak memengaruhi apa pun', () async {
    await p.haid.simpanMasa(tgl(8), null);
    expect((p.haid.nyala, p.haid.sedang, p.haid.pada(tgl(9))), (false, false, false));
    expect(p.wajibDihitung(tgl(9)), 5);
    expect(sholat(), contains('2026-12-11'));
  });

  test('alarm sholat diam sampai hari ke-15, lalu bunyi lagi sendiri', () async {
    await p.haid.nyalakan(true);
    await p.haid.simpanMasa(tgl(8), null);
    await p.muat();
    expect((p.haid.sedang, p.haid.hariKe), (true, 3));
    expect(sholat().any((t) => t.compareTo('2026-12-22') <= 0), isFalse);
    expect(sholat().first, '2026-12-23');

    await p.haid.aturAlarmDiam(false);
    await p.muat();
    expect(sholat().first, '2026-12-10');
    await p.haid.aturAlarmDiam(true);

    await p.haid.simpanMasa(tgl(8), tgl(10), id: p.haid.masa.single.id);
    await p.muat();
    expect(sholat().first, '2026-12-10');
    expect((p.haid.pada(tgl(10)), p.haid.pada(tgl(11))), (true, false));
  });

  test('lewat 15 hari sholat dihitung lagi', () async {
    await p.haid.nyalakan(true);
    await p.haid.simpanMasa(tgl(20, 11), null);
    expect((p.haid.sedang, p.haid.kelamaan, p.haid.hariKe), (false, true, 21));
    expect((p.haid.pada(tgl(4)), p.haid.pada(tgl(5))), (true, false));
  });

  test('sholat yang sempat dicatat di hari haid tetap dihitung', () async {
    await p.haid.nyalakan(true);
    await p.haid.simpanMasa(tgl(9), null);
    await p.catat(Waktu.subuh, Status.awal, hari: tgl(9));
    expect((p.wajibDihitung(tgl(9)), p.wajibDihitung(tgl(8))), (1, 5));
  });

  test('perkiraan dari rata-rata siklus', () async {
    await p.haid.nyalakan(true);
    await p.haid.simpanMasa(tgl(1, 10), tgl(7, 10));
    expect(p.haid.perkiraan!.tengah, tgl(29, 10));
    await p.haid.simpanMasa(tgl(29, 10), tgl(3, 11));
    await p.haid.simpanMasa(tgl(28, 11), tgl(4));
    expect(p.haid.siklus, [30, 28]);
    expect((p.haid.rataSiklus, p.haid.rataLama), (29, 7));
    final k = p.haid.perkiraan!;
    expect((k.tengah, k.dari, k.sampai), (tgl(27), tgl(25), tgl(29)));
    expect(
      [for (final s in p.haid.subur) (s.dari, s.ovulasi)],
      [(tgl(8), tgl(13)), (DateTime(2027, 1, 6), DateTime(2027, 1, 11))],
    );
    expect((p.haid.subur.first.pada(tgl(7)), p.haid.subur.first.pada(tgl(13))), (false, true));
    kini = DateTime(2026, 12, 30, 8);
    expect(p.haid.subur, isEmpty);
    kini = DateTime(2026, 12, 10, 8);
    await p.muat();
    final ingat = android.terpasang.singleWhere((x) => x['waktu'] == 50007);
    expect(ingat['tanggal'], '2026-12-23');
    expect('${ingat['nama']} ${ingat['isi']}'.toLowerCase(), isNot(contains('haid')));
  });

  test('hari pertama dan terakhir dihitung per waktu sholat', () async {
    await p.haid.nyalakan(true);
    await p.haid.simpanMasa(tgl(2), tgl(8), mulaiWaktu: Waktu.ashar, selesaiWaktu: Waktu.maghrib);
    expect((p.wajibDihitung(tgl(2)), p.wajibDihitung(tgl(5)), p.wajibDihitung(tgl(8))), (2, 0, 2));
    expect(p.haid.libur(tgl(8), Waktu.ashar), isTrue);
  });

  test('ramadan dan jadwal puasa qadha', () async {
    expect(hijriah(DateTime(2027, 2, 8)), (1448, 9, 1));
    expect(ramadanBerikutnya(tgl(24)), DateTime(2027, 2, 8));
    await p.haid.aturHutangPuasa(3);
    await p.muat();
    // 10 Desember 2026 hari Kamis, jadi berikutnya Senin 14.
    expect((p.haid.jadwalPuasa(tgl(10)), p.haid.jadwalPuasa(tgl(11))), (true, false));
    expect(android.terpasang.firstWhere((x) => x['waktu'] == 50009)['tanggal'], '2026-12-13');
    expect(p.haid.jadwalPuasa(DateTime(2027, 2, 15)), isFalse);
  });

  test('keluhan yang sering muncul', () async {
    await p.haid.simpanMasa(tgl(1, 11), tgl(6, 11));
    await p.haid.simpanMasa(tgl(1), tgl(6));
    for (final h in [tgl(1, 11), tgl(1), tgl(2)]) {
      await p.haid.simpanHarian(h, const HarianHaid(keluhan: {'Kram'}));
    }
    final (nama, kali, hari) = p.haid.seringMuncul.single;
    expect((nama, kali), ('Kram', 2));
    expect(hari, [1, 2]);
  });

  test('pengingat gajian', () async {
    await p.uang.simpanGaji(3000000, tanggal: 25);
    await p.muat();
    Map<String, Object> g() => android.terpasang.firstWhere((x) => x['waktu'] == 50008);
    expect(g()['tanggal'], '2026-12-25');
    await p.uang.simpanGajian(tanggal: 25, aturan: AkhirPekan.tetap, otomatis: false, ingat: 1);
    await p.muat();
    expect((g()['tanggal'], g()['nama']), ('2026-12-24', 'Besok gajian'));
    await p.uang.simpanGajian(tanggal: 25, aturan: AkhirPekan.tetap, otomatis: false, ingat: null);
    await p.muat();
    expect(android.terpasang.where((x) => x['waktu'] == 50008), isEmpty);
  });

  test('tanggal bertumpuk atau belum lewat ditolak', () async {
    await p.haid.simpanMasa(tgl(1), tgl(5));
    expect(p.haid.tolak(tgl(5), tgl(8)), isNotNull);
    expect(p.haid.tolak(tgl(11), null), isNotNull);
    expect(p.haid.tolak(tgl(8), tgl(7)), isNotNull);
    expect(p.haid.tolak(tgl(2), tgl(6), id: p.haid.masa.single.id), isNull);
    expect(p.haid.tolak(tgl(6), null), isNull);
  });

  test('catatan harian dan puasa', () async {
    await p.haid.simpanHarian(
      tgl(9),
      const HarianHaid(deras: Deras.sedang, keluhan: {'Kram', 'Pusing'}, isi: 'Istirahat'),
    );
    final h = p.haid.harian['2026-12-09']!;
    expect(h.keluhan, {'Kram', 'Pusing'});
    expect((h.deras, h.suasana, h.isi), (Deras.sedang, null, 'Istirahat'));
    await p.haid.simpanHarian(tgl(9), const HarianHaid());
    expect(p.haid.harian, isEmpty);

    await p.haid.aturHutangPuasa(6);
    await p.haid.catatGantiPuasa(tgl(7), true);
    expect(p.haid.sisaPuasa, 5);
    await p.haid.catatGantiPuasa(tgl(7), false);
    expect(p.haid.sisaPuasa, 6);
  });

  group('gajian', () {
    test('tanggal, hari terakhir, dan akhir pekan', () {
      final u = p.uang;
      List<DateTime> g(int t, AkhirPekan a) => u.gajianBerikutnya(3, tanggal: t, aturan: a);
      expect(g(0, AkhirPekan.tetap), [tgl(31), DateTime(2027, 1, 31), DateTime(2027, 2, 28)]);
      expect(g(0, AkhirPekan.maju), [tgl(31), DateTime(2027, 1, 29), DateTime(2027, 2, 26)]);
      expect(g(0, AkhirPekan.mundur), [tgl(31), DateTime(2027, 2, 1), DateTime(2027, 3, 1)]);
      expect(g(10, AkhirPekan.tetap).first, DateTime(2027, 1, 10));
    });

    test('maju yang menyeberang bulan tetap memulai putaran yang benar', () async {
      // 1 Agustus 2026 hari Sabtu, jadi gajiannya Jumat 31 Juli.
      kini = DateTime(2026, 7, 31, 8);
      await p.uang.simpanGajian(tanggal: 1, aturan: AkhirPekan.maju, otomatis: false);
      expect(p.uang.periode, (tgl(31, 7), tgl(1, 9)));
    });

    test('otomatis mencatat sekali, tidak untuk yang sudah lewat', () async {
      await p.uang.simpanGaji(3000000);
      await p.uang.simpanGajian(tanggal: 1, aturan: AkhirPekan.tetap, otomatis: true);
      await p.muat();
      expect(p.uang.transaksi, isEmpty);
      kini = DateTime(2027, 1, 2, 7);
      await p.muat();
      await p.muat();
      expect(p.uang.transaksi.single.pada, DateTime(2027, 1, 1, 9));
      // Gaji Februari dicatat sendiri lebih awal.
      kini = DateTime(2027, 1, 29, 7);
      await p.uang.catatGaji(3000000, p.uang.dompet.first.id);
      kini = DateTime(2027, 2, 1, 7);
      await p.muat();
      expect(p.uang.transaksi.length, 2);
    });
  });

  // test/lama/versi4.sql persis tabel di HP pengguna versi 0.4.0. Jangan diubah.
  test('catatan versi 0.4.0 tetap ada setelah diperbarui', () async {
    final d = await Directory.systemTemp.createTemp();
    addTearDown(() => d.delete(recursive: true));
    final jalur = '${d.path}/a.db';
    final lama = await databaseFactoryFfiNoIsolate.openDatabase(
      jalur,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (db, _) async {
          final sql = File('test/lama/versi4.sql').readAsStringSync();
          for (final s in [
            ...sql.split(';\n').where((s) => s.trim().isNotEmpty),
            "INSERT INTO pengaturan VALUES ('gajian_tanggal', '25')",
            "INSERT INTO sholat_wajib VALUES ('2026-12-24', 0, 'awal', 1)",
            "INSERT INTO atur_alarm VALUES (0, 'nada', 5, 1, 2), (1, 'getar', 10, 1, 0)",
          ]) {
            await db.execute(s);
          }
        },
      ),
    );
    await lama.close();
    final db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: jalur);
    final q = Pengendali(db, _Android(), jamSekarang: () => DateTime(2026, 12, 25));
    await q.muat();
    expect((q.uang.tanggalGajian, q.uang.akhirPekan), (25, AkhirPekan.tetap));
    expect(q.catatan['2026-12-24/0'], Status.awal);
    // Nada biasa jadi azan, pilihan lain dan koreksi menitnya tetap.
    expect(
      (q.atur[Waktu.subuh]!.suara, q.atur[Waktu.subuh]!.koreksi, q.atur[Waktu.dzuhur]!.suara),
      (Suara.azan, 2, Suara.getar),
    );
    expect(q.haid.nyala, isFalse);
    expect(q.haid.masa, isEmpty);
    await q.haid.simpanMasa(DateTime(2026, 12, 1), DateTime(2026, 12, 6));
    final data = await db.ekspor();
    await db.impor(data);
    await q.muat();
    expect(q.haid.lama(q.haid.masa.single), 6);
    await db.tutup();
  });
}
