import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/contoh.dart';
import 'package:sobat_setapak/data/uang.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  // Awal bulan, akhir bulan, dan awal tahun paling rawan salah hitung.
  for (final kini in [
    DateTime(2026, 12, 24, 16),
    DateTime(2027, 1, 1, 0, 5),
    DateTime(2027, 2, 28, 23),
    DateTime(2027, 3, 31, 9),
  ]) {
    test('data contoh masuk akal pada $kini', () async {
      final db = await BasisData.buka(
        pabrik: databaseFactoryFfiNoIsolate,
        lokasi: inMemoryDatabasePath,
      );
      addTearDown(db.tutup);
      await isiContoh(db, kini, null);
      final u = Uang(db, () => kini);
      await u.muat();
      expect(u.transaksi.where((t) => t.pada.isAfter(kini)), isEmpty);
      expect([for (final d in u.dompet) u.saldo(d) >= 0], everyElement(isTrue));
      expect(u.tabungan(1), greaterThan(0));
      expect(u.adaJatah, isTrue);
    });
  }
}
