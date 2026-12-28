import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/cadangan.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/data/uang.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  Future<BasisData> kosong() =>
      BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: inMemoryDatabasePath);

  test('cadangkan, hapus, lalu pulihkan', () async {
    final db = await kosong();
    addTearDown(db.tutup);
    await db.catat('2026-12-24', Waktu.subuh, Status.awal);
    final u = Uang(db, () => DateTime(2026, 12, 24));
    await u.muat();
    await u.simpanDompet('Bank', 70000, d: u.dompet[1]);
    await db.simpanFoto(1, 5, Uint8List.fromList([9, 8, 7]));
    final berkas = await kunciCadangan(await db.ekspor(), 'rahasia');
    expect(utf8.decode(berkas, allowMalformed: true), isNot(contains('sholat_wajib')));

    await db.kosongkan();
    await u.muat();
    expect(u.saldoTotal, 0);
    await db.impor(await bukaCadangan(berkas, 'rahasia'));
    await u.muat();
    expect(u.saldoTotal, 70000);
    expect(await db.foto(1), [9, 8, 7]);
    final h = DateTime(2026, 12, 24);
    expect(await db.sholat(h, h), {'2026-12-24/0': Status.awal});

    await expectLater(bukaCadangan(berkas, 'salah'), throwsA(isA<SandiSalah>()));
    await expectLater(bukaCadangan(Uint8List(200), 'x'), throwsFormatException);
  });

  test('cadangan rusak tidak menghapus data yang ada', () async {
    final db = await kosong();
    addTearDown(db.tutup);
    await db.simpanPengaturan('nama', 'Hanif');
    await expectLater(
      db.impor({
        'versi': 2,
        'tabel': {
          'transaksi': [
            {'kolom_aneh': 1},
          ],
        },
      }),
      throwsA(anything),
    );
    expect(await db.pengaturan(), {'nama': 'Hanif'});
  });

  test('nada biasa dari cadangan lama jadi azan, yang baru tidak diubah', () async {
    final db = await kosong();
    addTearDown(db.tutup);
    for (final (versi, suara) in [(5, Suara.azan), (6, Suara.nada)]) {
      await db.impor({
        'versi': versi,
        'tabel': {
          'atur_alarm': [
            {'waktu': 3, 'suara': 'nada', 'awal': 10, 'ulang': 1, 'koreksi': 0},
          ],
        },
      });
      expect((await db.aturAlarm())[Waktu.maghrib]!.suara, suara);
    }
  });

  test('PIN dicocokkan tanpa menyimpan angkanya', () async {
    final s = await hasilPin('1234');
    expect(s, isNot(contains('1234')));
    expect(await pinCocok('1234', s), isTrue);
    expect(await pinCocok('1235', s), isFalse);
  });

  test('berkas Excel punya isi yang benar', () {
    final a = ZipDecoder().decodeBytes(
      buatXlsx([
        ['Nama', 'Jumlah'],
        ['Kopi & roti', 15000],
      ]),
    );
    final s = utf8.decode(a.findFile('xl/worksheets/sheet1.xml')!.content as List<int>);
    expect(s, contains('Kopi &amp; roti'));
    expect(s, contains('<v>15000</v>'));
  });
}
