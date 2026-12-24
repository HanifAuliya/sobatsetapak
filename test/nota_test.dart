import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/nota.dart';

void main() {
  test('potongan yang sejajar jadi satu baris', () {
    expect(
      barisNota(const [
        Potongan('22.000', 300, 101, 121),
        Potongan('5.000', 300, 131, 151),
        Potongan('Nasi ayam', 10, 100, 120),
        Potongan('Es teh', 10, 130, 150),
      ]),
      ['Nasi ayam 22.000', 'Es teh 5.000'],
    );
  });

  test('nota rumah makan dengan pajak', () {
    final n = bacaNota([
      'WARUNG CONTOH',
      'Jl. Melati No. 12',
      '24-12-2026 12:41',
      'Nasi ayam 22.000',
      'Es teh 5.000',
      '2 x 10.000 Mie goreng 20.000',
      'Jus jeruk Rp 13.000',
      'Subtotal 60.000',
      'Pajak 10% 6.000',
      'TOTAL 66.000',
      'Tunai 100.000',
      'Kembali 34.000',
    ]);
    expect(n.toko, 'WARUNG CONTOH');
    expect(
      [for (final b in n.barang) (b.nama, b.harga)],
      [('Nasi ayam', 22000), ('Es teh', 5000), ('Mie goreng', 20000), ('Jus jeruk', 13000)],
    );
    expect((n.biaya, n.total), (6000, 66000));
    expect(n.jumlahBarang + n.biaya, n.total);
    expect(bagianku(27000, n.jumlahBarang, n.biaya), 29700);
  });

  test('nota minimarket: nama dan harga beda baris, ada diskon', () {
    final n = bacaNota([
      'TOKO MAJU',
      'SABUN MANDI 100G',
      '2 X 4,500 9,000',
      'BERAS 5KG',
      '1 X 79,000 79,000',
      'DISKON 3,000',
      'TOTAL 85,000',
      'QRIS 85,000',
    ]);
    expect(
      [for (final b in n.barang) (b.nama, b.harga)],
      [('SABUN MANDI 100G', 9000), ('BERAS 5KG', 79000)],
    );
    expect((n.biaya, n.total), (-3000, 85000));
  });

  test('foto yang bukan nota tidak menghasilkan barang', () {
    expect(bacaNota(['halo', 'selamat pagi']).barang, isEmpty);
    expect(bacaNota([]).barang, isEmpty);
  });
}
