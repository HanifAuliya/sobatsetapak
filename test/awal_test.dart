import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobat_setapak/data/diri.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/layar/pembuka.dart';
import 'package:sobat_setapak/layar/uang.dart';
import 'package:sobat_setapak/layar/umum.dart';
import 'package:sobat_setapak/tema.dart';

import 'pembantu.dart';

void main() {
  testWidgets('awal masuk sampai halaman utama', (t) async {
    final p = await mulai(t, awal: true);
    expect(find.text('by hanifauliya'), findsOneWidget);
    await cocok('awal0');
    await ketuk(t, find.text('Mulai satu langkah'));
    await t.enterText(find.byType(TextField), 'Hanif');
    await t.pump();
    await cocok('awal1');
    await ketuk(t, find.text('Lanjut'));
    await ketuk(t, find.text('Umrah'));
    await cocok('awal2');
    await ketuk(t, find.text('Lanjut'));
    await ketuk(t, find.text('Belum dipilih'));
    await ketuk(t, find.text('Makassar'));
    await cocok('awal3');
    await ketuk(t, find.text('Lanjut'));
    await t.enterText(find.byType(TextField), '3000000');
    await t.pump();
    await ketuk(t, find.text('Internet'));
    await t.enterText(find.byType(TextField).last, '250000');
    await cocok('awal4');
    await ketuk(t, find.text('Lanjut'));
    await ketuk(t, find.text('Push-up'));
    await cocok('awal5');
    await ketuk(t, find.text('Lanjut'));
    await cocok('awal6');
    await ketuk(t, find.text('Mulai melangkah'));
    expect(find.text('Halo, Hanif'), findsOneWidget);
    expect(p.diri.utama!.nama, 'Umrah');
    expect(p.uang.gaji, 3000000);
    expect(p.uang.tetap.single.jumlah, 250000);
    expect(p.diri.gerakanAktif.single.nama, 'Push-up');
    expect(p.lokasi!.nama, 'Makassar');
  });

  testWidgets('layar muat, lalu pesan kalau datanya gagal dibuka', (t) async {
    await mulai(t);
    var coba = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: tema(),
        home: LayarMuat(() async {
          if (coba++ > 0) throw StateError('rusak');
          throw StateError('rusak');
        }),
      ),
    );
    await t.pump();
    expect(find.text('Coba lagi'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2100));
    await cocok('muat_gagal');
    await t.pumpWidget(
      MaterialApp(
        theme: tema(),
        home: LayarMuat(key: const ValueKey(1), () => Future.any([])),
      ),
    );
    await t.pump();
    for (var i = 1; i <= 5; i++) {
      await t.pump(const Duration(milliseconds: 400));
      await cocok('muat$i');
    }
    await t.pump(const Duration(milliseconds: 20));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.text('by hanifauliya'), findsOneWidget);
    await cocok('muat6');
  });

  testWidgets('tulis, buka, sematkan, lalu lepas catatan', (t) async {
    final p = await mulai(t);
    await t.runAsync(() => p.simpanNama('Hanif'));
    await t.pump();
    await ketuk(t, find.text('Tulis').first);
    await t.enterText(find.byType(TextField), 'Capek juga. Besok satu-satu saja.');
    await ketuk(t, find.text('Selesai'));
    expect(find.text('Sudah dikeluarkan'), findsOneWidget);
    await cocok('curah_selesai');
    await ketuk(t, find.text('Sematkan di Hari ini'));
    await ketuk(t, find.text('Seluruh catatan'));
    await ketuk(t, find.text('Seminggu'));
    await cocok('sematkan');
    await ketuk(t, find.text('Sematkan'));
    expect(p.diri.disematkan.single.semat, Semat.semua);
    expect(p.diri.disematkan.single.sampai, '2026-12-30');
    expect(find.text('Capek juga.'), findsOneWidget);
    expect(find.text('Besok satu-satu saja.'), findsOneWidget);
    await ketuk(t, find.text('Capek juga.'));
    await ketuk(t, find.text('Lepas dari Hari ini'));
    expect(p.diri.disematkan, isEmpty);
    await ketuk(t, find.text('Hapus'));
    await ketuk(t, find.text('Hapus').last);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    expect(p.diri.curah, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('tambah jadwal belajar dan matikan satu bagian', (t) async {
    final p = await mulai(t);
    await ketuk(t, find.text('Tambah').last);
    await t.enterText(find.byType(TextField), 'Latihan listening');
    await t.pump();
    await ketuk(t, find.text('15 menit'));
    await cocok('tambah_belajar');
    await ketuk(t, find.text('Simpan jadwal'));
    expect(p.kebiasaan.single.belajar, isTrue);
    expect(find.text('Hari ini, habis isya'), findsOneWidget);
    await ketuk(t, find.text('Atur isi halaman ini'));
    await cocok('atur_beranda');
    await ketuk(t, find.byType(Switch).at(1));
    await ketuk(t, find.text('Selesai').last);
    expect(find.text('Uang hari ini'), findsNothing);
  });

  testWidgets('kalender sunnah: pilih kemarin lalu centang', (t) async {
    final p = await mulai(t);
    await t.runAsync(() => p.simpanLokasi(const Lokasi('Makassar', -5.1477, 119.4327)));
    await t.pump();
    await ketuk(t, find.text('Sholat').last);
    await t.drag(find.byType(ListView).last, const Offset(0, -600));
    await t.pump(const Duration(seconds: 1));
    await ketuk(t, find.text('Kalender sunnah'));
    expect(find.text('21 sampai 27 Desember'), findsOneWidget);
    await ketuk(t, find.text('Rab').first);
    expect(find.text('Kemarin, 23 Desember'), findsOneWidget);
    await ketuk(t, find.byType(BarisCentang).first);
    final id = p.sunnah.firstWhere((s) => s.nama == 'Dhuha').id;
    expect(p.semuaSunnah['2026-12-23'], {id});
    expect(find.text('1 dari 3 sunnah'), findsOneWidget);
    // Yang belum harinya tidak bisa dipilih.
    await ketuk(t, find.text('Sab').first);
    expect(find.text('Kemarin, 23 Desember'), findsOneWidget);
    await ketuk(t, find.byTooltip('Minggu sebelumnya'));
    expect(find.text('Minggu, 20 Desember'), findsOneWidget);
  });

  testWidgets('barang belanja baru masuk rencana, yang ditunda bisa dihapus atau ditambah', (
    t,
  ) async {
    final p = await mulai(t);
    final u = p.uang;
    buka<void>(t.element(find.byType(Scaffold).first), LayarBelanja(p));
    await t.pumpAndSettle();
    Future<void> tambah(String nama, String harga, String tombol) async {
      await ketuk(t, find.text('Tambah barang'));
      await t.enterText(find.byType(TextField).first, nama);
      await t.enterText(find.byType(TextField).last, harga);
      await t.pump();
      await ketuk(t, find.text(tombol));
      await t.pumpAndSettle();
    }

    await tambah('Sepatu', '400000', 'Tambah ke daftar');
    expect(u.rencana.single.nama, 'Sepatu');
    expect(find.text('Putuskan besok'), findsNothing);

    await tambah('Headset', '150000', 'Masih ragu, putuskan besok');
    expect(u.ditunda.single.nama, 'Headset');
    expect(u.totalRencana, 400000);
    expect(find.text('Putuskan besok'), findsOneWidget);
    await cocok('belanja_tunda');

    await ketuk(t, find.text('Tambah ke daftar'));
    expect(u.totalRencana, 550000);
    expect(find.text('Putuskan besok'), findsNothing);
    await cocok('belanja_urungkan');
    await ketuk(t, find.text('Urungkan'));
    expect(u.ditunda.single.nama, 'Headset');

    await ketuk(t, find.text('Hapus'));
    expect(u.belanja.single.nama, 'Sepatu');
    await t.pumpAndSettle();
    await ketuk(t, find.byTooltip('Hapus Sepatu'));
    expect(u.belanja, isEmpty);
    await t.pumpAndSettle();
    await ketuk(t, find.text('Urungkan'));
    expect(u.rencana.single.perkiraan, 400000);
    await t.pumpAndSettle();
    // Pesannya ditutup di luar waktu tiruan, jadi beri kesempatan selesai.
    await t.runAsync(() async {});
  });
}
