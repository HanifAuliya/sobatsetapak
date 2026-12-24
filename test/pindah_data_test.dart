import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/data/uang.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Persis tabel yang ada di HP pengguna versi 0.1.0. Jangan diubah.
  test('catatan versi 0.1.0 tetap ada setelah diperbarui', () async {
    final d = await Directory.systemTemp.createTemp();
    addTearDown(() => d.delete(recursive: true));
    final jalur = '${d.path}/a.db';
    final lama = await databaseFactoryFfiNoIsolate.openDatabase(
      jalur,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          for (final s in [
            'CREATE TABLE pengaturan (kunci TEXT PRIMARY KEY, isi TEXT NOT NULL)',
            "CREATE TABLE sholat_wajib (tanggal TEXT NOT NULL, waktu INTEGER NOT NULL CHECK (waktu BETWEEN 0 AND 4), status TEXT NOT NULL CHECK (status IN ('awal','dalam','qadha')), dicatat_pada INTEGER NOT NULL, PRIMARY KEY (tanggal, waktu))",
            'CREATE TABLE atur_alarm (waktu INTEGER PRIMARY KEY CHECK (waktu BETWEEN 0 AND 4), suara TEXT NOT NULL, awal INTEGER NOT NULL, ulang INTEGER NOT NULL, koreksi INTEGER NOT NULL)',
            'CREATE TABLE sunnah (id INTEGER PRIMARY KEY, nama TEXT NOT NULL, aktif INTEGER NOT NULL DEFAULT 1)',
            'CREATE TABLE sunnah_catatan (tanggal TEXT NOT NULL, sunnah_id INTEGER NOT NULL REFERENCES sunnah(id), PRIMARY KEY (tanggal, sunnah_id))',
            "INSERT INTO sunnah (nama) VALUES ('Rawatib'), ('Dhuha'), ('Witir')",
            "INSERT INTO sholat_wajib VALUES ('2026-12-24', 0, 'awal', 1)",
            "INSERT INTO atur_alarm VALUES (0, 'azan', 5, 1, 2)",
            "INSERT INTO sunnah_catatan VALUES ('2026-12-24', 2)",
          ]) {
            await db.execute(s);
          }
        },
      ),
    );
    await lama.close();

    final db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: jalur);
    final h = DateTime(2026, 12, 24);
    expect(await db.sholat(h, h), {'2026-12-24/0': Status.awal});
    expect((await db.aturAlarm())[Waktu.subuh]!.koreksi, 2);
    expect(await db.sunnahTercatat('2026-12-24'), {2});
    expect(await db.kebiasaan(), isEmpty);
    await db.tutup();
  });

  // test/lama/versi2.sql persis tabel di HP pengguna versi 0.2.0. Jangan diubah.
  test('catatan versi 0.2.0 tetap ada setelah diperbarui', () async {
    final d = await Directory.systemTemp.createTemp();
    addTearDown(() => d.delete(recursive: true));
    final jalur = '${d.path}/a.db';
    final lama = await databaseFactoryFfiNoIsolate.openDatabase(
      jalur,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          final sql = File('test/lama/versi2.sql').readAsStringSync();
          for (final s in [
            ...sql.split(';\n').where((s) => s.trim().isNotEmpty),
            "INSERT INTO dompet (nama, awal) VALUES ('Bank', 500000)",
            "INSERT INTO impian (nama, utama) VALUES ('Umrah', 1)",
            "INSERT INTO transaksi (pada, jenis, jumlah, kategori, dompet_id, impian_id) VALUES (1, 'setor', 200000, 'Tabungan', 1, 1)",
          ]) {
            await db.execute(s);
          }
        },
      ),
    );
    await lama.close();

    final db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: jalur);
    final u = Uang(db, () => DateTime(2026, 12, 25));
    await u.muat();
    expect((u.tabungan(1), u.saldoTotal), (200000, 300000));
    await db.simpanFoto(1, 1, Uint8List.fromList([1, 2, 3]));
    expect(await db.foto(1), [1, 2, 3]);
    await db.tutup();
  });

  // test/lama/versi3.sql persis tabel di HP pengguna versi 0.3.0. Jangan diubah.
  test('catatan versi 0.3.0 tetap ada setelah diperbarui', () async {
    final d = await Directory.systemTemp.createTemp();
    addTearDown(() => d.delete(recursive: true));
    final jalur = '${d.path}/a.db';
    final lama = await databaseFactoryFfiNoIsolate.openDatabase(
      jalur,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) async {
          final sql = File('test/lama/versi3.sql').readAsStringSync();
          for (final s in [
            ...sql.split(';\n').where((s) => s.trim().isNotEmpty),
            "INSERT INTO dompet (nama, awal) VALUES ('Bank', 500000)",
            "INSERT INTO impian (nama, utama) VALUES ('Umrah', 1)",
            "INSERT INTO foto VALUES (1, 1, 'AQID')",
            "INSERT INTO transaksi (pada, jenis, jumlah, kategori, dompet_id, impian_id, dari_impian_id) VALUES (1, 'geser', 200000, 'Tabungan', 1, 1, 0)",
          ]) {
            await db.execute(s);
          }
        },
      ),
    );
    await lama.close();

    final db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: jalur);
    final u = Uang(db, () => DateTime(2026, 12, 25));
    await u.muat();
    expect((u.tabungan(1), u.saldoTotal), (200000, 500000));
    expect(u.fotoNota, isEmpty);
    expect(await db.foto(1), [1, 2, 3]);

    // Foto nota ikut hilang bersama catatannya.
    final f = Uint8List.fromList([4, 5]);
    await u.catatKeluar(null, talanganJumlah: 1000, teman: 'Raka', dompetnya: 1, foto: f);
    final id = u.fotoNota.single;
    expect(await db.fotoNota(id), f);
    await u.hapus(u.transaksi.firstWhere((t) => t.id == id));
    expect(u.fotoNota, isEmpty);
    expect(await db.fotoNota(id), isNull);
    await db.tutup();
  });
}
