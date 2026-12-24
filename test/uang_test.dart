import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/diri.dart';
import 'package:sobat_setapak/data/evaluasi.dart';
import 'package:sobat_setapak/data/kebiasaan.dart';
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

  test('tabungan diisi, diambil, dan dipindah tanpa uang hilang', () async {
    const nama = {0: 'Tabungan umum', 1: 'Umrah', 2: 'S2'};
    await u.simpanDompet('Bank', 1000000, d: u.dompet[1]);
    final Tempat bank = (tabungan: false, id: u.dompet[1].id);
    Tempat tab(int i) => (tabungan: true, id: i);
    Future<void> pindah(Tempat a, Tempat b, int n, {bool jatah = false}) =>
        u.catat(u.pindahan(a, b, n, (i) => nama[i]!, jatah: jatah));
    (int, int, int, int) isi() => (u.saldoTotal, u.tabungan(0), u.tabungan(1), u.tabungan(2));

    await pindah(bank, tab(1), 400000);
    await pindah(bank, tab(0), 100000);
    expect(isi(), (500000, 100000, 400000, 0));
    await pindah(tab(1), tab(2), 150000);
    expect(isi(), (500000, 100000, 250000, 150000));
    expect(u.transaksi.first.nama, 'Umrah ke S2');
    await pindah(tab(0), bank, 100000);
    expect(isi(), (600000, 0, 250000, 150000));
    expect(u.tabunganTotal, 400000);
    expect(u.riwayatTabungan(1), hasLength(2));

    // Setoran diubah lalu dihapus.
    final setor = u.transaksi.firstWhere((t) => t.jenis == Jenis.setor && t.impian == 1);
    await u.ubah(setor.id!, u.pindahan(bank, tab(1), 450000, (i) => nama[i]!, pada: setor.pada));
    expect(isi(), (550000, 0, 300000, 150000));
    await u.ubah(setor.id!, setor);
    expect(isi(), (600000, 0, 250000, 150000));
    final umum = u.transaksi.where((t) => t.impian == 0).toList();
    for (final t in umum) {
      await u.hapus(t);
    }
    expect(isi(), (600000, 0, 250000, 150000));

    await u.catatGaji(1000000, bank.id);
    final sebelum = u.sisaBelanja;
    await pindah(bank, tab(1), 50000);
    expect(u.sisaBelanja, sebelum);
    await pindah(bank, tab(1), 50000, jatah: true);
    expect(u.sisaBelanja, sebelum - 50000);
  });

  test('jatah hari yang lewat dihitung dari keadaan hari itu', () async {
    await u.simpanGaji(3000000);
    await u.catatGaji(3000000, u.dompet[1].id);
    kini = DateTime(2026, 12, 2, 9);
    final kemarin = DateTime(2026, 12);
    final jatah = u.padaHari(kemarin).jatahHarian;
    expect(jatah, 2100000 ~/ 31 ~/ 100 * 100);
    await u.catat(keluar(500000));
    expect(u.padaHari(kemarin).jatahHarian, jatah);
    expect(u.padaHari(kemarin).terpakaiHariIni, 0);
    expect(u.sisaAman, isNegative);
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

  test('jam tenang dan batas sehari tidak menyentuh alarm sholat', () {
    final kini = DateTime(2026, 12, 24, 9);
    Map<String, Object> x(int jam, int kode, [String jenis = 'kebiasaan']) => {
      'at': DateTime(2026, 12, 24, jam).millisecondsSinceEpoch,
      'waktu': kode,
      'jenis': jenis,
    };
    final semua = [
      x(10, 50001), x(11, 101), x(12, 60001), x(13, 102), x(14, 50002), //
      x(22, 103), x(23, 4, 'masuk'),
    ];
    List<int> kode(BatasPengingat b, {int terkirim = 0}) => [
      for (final y in batasiPengingat(semua, b, kini: kini, terkirim: terkirim)) y['waktu']! as int,
    ];
    expect(kode(const BatasPengingat()), [101, 60001, 102, 50002, 4]);
    expect(kode(const BatasPengingat(), terkirim: 3), [60001, 4]);
    expect(kode(const BatasPengingat(), terkirim: 9), [4]);
    expect(kode(const BatasPengingat(sehari: 0, dari: 0, sampai: 0)), hasLength(7));
    const siang = BatasPengingat(dari: 600, sampai: 720);
    expect(siang.tenang(DateTime(2026, 1, 1, 10)), isTrue);
    expect(siang.tenang(DateTime(2026, 1, 1, 12)), isFalse);
  });

  test('hari yang bolong diajak versi ringan, kebiasaan baru tidak', () async {
    final kini = DateTime(2026, 12, 24, 7);
    final d = Diri(db, () => kini);
    await d.muat();
    const k = Kebiasaan(id: 1, nama: 'Belajar', ringan: 'Baca 1 halaman');
    List<Map<String, Object>> susun(Map<String, Map<int, Hasil>> h) => susunPengingat(
      kini: kini,
      aktif: {Pengingat.bolong},
      uang: u,
      diri: d,
      adaSunnahHariIni: true,
      kebiasaan: const [k],
      hasilKebiasaan: h,
    );
    expect(susun({}), isEmpty);
    final x = susun({
      '2026-12-20': {1: const Hasil(1)},
    });
    expect(x.map((y) => y['tanggal']), ['2026-12-24', '2026-12-25']);
    expect((x.first['nama'], x.first['jam']), ('Kemarin Belajar bolong', '08.00'));
    expect(x.first['isi'], contains('Baca 1 halaman'));
    // Dikerjakan hari ini, jadi hari ini dan besok tidak perlu diingatkan.
    expect(
      susun({
        '2026-12-20': {1: const Hasil(1)},
        '2026-12-24': {1: const Hasil(1)},
      }),
      isEmpty,
    );
  });

  test('format rupiah', () {
    expect(rupiah(1234567), 'Rp1.234.567');
    expect(rupiah(-500), '-Rp500');
    expect(rupiahPendek(1735000), 'Rp1,74 jt');
    expect(rupiahPendek(30000000), 'Rp30 jt');
  });
}
