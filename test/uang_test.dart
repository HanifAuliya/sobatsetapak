import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/diri.dart';
import 'package:sobat_setapak/data/evaluasi.dart';
import 'package:sobat_setapak/data/pengingat.dart';
import 'package:sobat_setapak/data/uang.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late BasisData db;
  late Uang u;
  var kini = DateTime(2026, 12, 1, 9);

  setUp(() async {
    kini = DateTime(2026, 12, 1, 9);
    db = await BasisData.buka(pabrik: databaseFactoryFfiNoIsolate, lokasi: inMemoryDatabasePath);
    u = Uang(db, () => kini);
    await u.muat();
  });
  tearDown(() => db.tutup());

  Transaksi keluar(int n, {int pos = 0, String k = 'Makan'}) => Transaksi(
    pada: kini,
    jenis: Jenis.keluar,
    jumlah: n,
    kategori: k,
    pos: pos,
    dompet: u.dompet.first.id,
  );

  test('gaji dibagi, tagihan disisihkan, sisa aman dihitung per hari', () async {
    await u.simpanGaji(3000000);
    expect(u.waktunyaGajian, isTrue);
    await u.simpanTetap('Listrik', 100000, 28, 3);
    await u.simpanTetap('Internet', 500000, 10, 3);
    await u.catatGaji(3000000, u.dompet[1].id);
    expect(u.waktunyaGajian, isFalse);
    expect([for (var i = 0; i < 4; i++) u.jatahPos(i)], [1500000, 600000, 600000, 300000]);
    expect(u.periode, (DateTime(2026, 12), DateTime(2027)));
    expect(u.hariKeGajian, 31);
    // (1.500.000 + 600.000 - 600.000) / 31 hari, dibulatkan ke bawah ke ratusan.
    expect(u.jatahHarian, 48300);

    await u.catat(keluar(15000));
    expect(u.jatahHarian, 48300);
    expect(u.sisaAman, 33300);
    // Bayar tagihan tidak mengubah sisa aman karena sudah disisihkan.
    await u.bayarTetap(u.tetap.firstWhere((t) => t.nama == 'Internet'), u.dompet[1].id);
    expect(u.sisaAman, 33300);
    expect(u.belumBayar.single.nama, 'Listrik');
    expect(u.saldoTotal, 3000000 - 15000 - 500000);
  });

  test('jatuh tempo yang lewat sebelum aplikasi dipakai tidak ikut ditagih', () async {
    kini = DateTime(2026, 12, 24, 9);
    await u.simpanTetap('Internet', 500000, 10, 3);
    await u.simpanTetap('Listrik', 100000, 28, 3);
    expect(u.belumBayar.single.nama, 'Listrik');
  });

  test('gajian tanggal 31 mengikuti panjang bulan, gaji telat tetap benar', () async {
    await u.simpanGaji(1000000, tanggal: 31);
    kini = DateTime(2027, 2, 28, 8);
    await u.catatGaji(1000000, 1);
    expect(u.periode.$2, DateTime(2027, 3, 31));
    kini = DateTime(2027, 4, 2, 8);
    expect(u.waktunyaGajian, isTrue);
    await u.catatGaji(1000000, 1);
    expect(u.periode, (DateTime(2027, 4, 2), DateTime(2027, 4, 30)));
  });

  test('talangan: saldo turun, bukan pengeluaran, dan kembali tanpa jadi penghasilan', () async {
    await u.simpanDompet('Tunai', 100000, d: u.dompet.first);
    await u.catatKeluar(keluar(20000), talanganJumlah: 30000, teman: 'Raka', untuk: 'Makan');
    final h = u.hariIni;
    expect(u.saldoTotal, 50000);
    expect(u.keluar(h, h), 20000);
    expect(u.totalTalangan, 30000);
    await u.terimaGanti(u.talangan.single, u.dompet[1].id);
    expect(u.saldoTotal, 80000);
    expect(u.masuk(h, h), 0);
    expect(u.totalTalangan, 0);
    // Batal diganti, lalu talangannya dihapus: saldo kembali cocok.
    await u.hapus(u.transaksi.firstWhere((t) => t.jenis == Jenis.ganti));
    expect(u.totalTalangan, 30000);
    await u.hapus(u.transaksi.firstWhere((t) => t.jenis == Jenis.talangan));
    expect(u.saldoTotal, 80000);
    expect(u.talangan, isEmpty);
  });

  test('pindah dompet, setor impian, dan belanja', () async {
    await u.simpanDompet('Bank', 500000, d: u.dompet[1]);
    await u.catat(
      Transaksi(
        pada: kini,
        jenis: Jenis.pindah,
        jumlah: 200000,
        kategori: 'Pindah uang',
        dompet: u.dompet[1].id,
        keDompet: u.dompet[0].id,
      ),
    );
    expect([for (final d in u.dompet) u.saldo(d)], [200000, 300000, 0]);
    await u.catat(
      Transaksi(
        pada: kini,
        jenis: Jenis.setor,
        jumlah: 100000,
        kategori: 'Tabungan',
        dompet: u.dompet[1].id,
        impian: 1,
      ),
    );
    expect((u.tabungan(1), u.saldoTotal), (100000, 400000));
    await u.tambahBelanja('Beras', 75000);
    await u.tambahBelanja('Sabun', 20000);
    await u.ubahBelanja(u.belanja.first.id, {'harga': 79000});
    await u.selesaiBelanja(u.dompet[0].id);
    expect(u.belanja.single.nama, 'Sabun');
    expect(u.saldo(u.dompet[0]), 121000);
  });

  test('evaluasi membandingkan sampai tanggal yang sama', () async {
    final d = Diri(db, () => kini);
    kini = DateTime(2026, 11, 5, 9);
    await u.catat(keluar(50000, k: 'Jajan', pos: 1));
    kini = DateTime(2026, 11, 28, 9);
    await u.catat(keluar(900000, k: 'Jajan', pos: 1));
    kini = DateTime(2026, 12, 10, 9);
    await u.catat(keluar(80000, k: 'Jajan', pos: 1));
    await d.muat();
    await d.simpanCurah('2026-12-09', 3, 'x');
    final c = Catatan(
      sholat: {'2026-12-01/0': Status.awal, '2026-12-01/1': Status.dalam},
      rawatib: {},
      kebiasaan: [],
      hasil: {},
      uang: u,
      diri: d,
    );
    final e = {for (final n in evaluasi(c, kini, u.hariIni)) n.kunci: n};
    expect((e['keluar']!.kini, e['keluar']!.lalu), ('Rp80 rb', 'Rp50 rb'));
    expect(e['keluar']!.arah, Arah.menurun);
    expect((e['sholat']!.kini, e['sholat']!.arah), ('50%', Arah.belum));
    expect(e['curah']!.arah, Arah.belum);
    expect(pola(c, kini, u.hariIni), ['Jajan naik Rp30.000.']);
    expect(saran(c, kini, u.hariIni), contains('Kurangi jajan'));
  });

  test('pengingat hanya untuk yang belum dan bisa dimatikan', () async {
    kini = DateTime(2026, 12, 24, 9); // Kamis
    final d = Diri(db, () => kini);
    await d.muat();
    await u.simpanTetap('Listrik', 100000, 28, 3);
    List<Map<String, Object>> susun([Set<Pengingat>? s]) => susunPengingat(
      kini: kini,
      aktif: s ?? Pengingat.values.toSet(),
      uang: u,
      diri: d,
      adaSunnahHariIni: true,
      hari: 3,
    );
    String isi(int kode) =>
        susun().where((x) => x['waktu'] == kode).map((x) => '${x['tanggal']} ${x['jam']}').join();
    expect(isi(50003), '2026-12-25 10.00');
    expect(isi(60001), '2026-12-25 09.00');
    expect(susun().where((x) => x['waktu'] == 50001), hasLength(2));
    await u.catat(keluar(20000, pos: 3, k: 'Infaq Jumat'));
    expect(isi(50003), '');
    expect(susun({}), isEmpty);
  });

  test('format rupiah', () {
    expect(rupiah(1234567), 'Rp1.234.567');
    expect(rupiah(-500), '-Rp500');
    expect(rupiahPendek(1735000), 'Rp1,74 jt');
    expect(rupiahPendek(30000000), 'Rp30 jt');
  });
}
