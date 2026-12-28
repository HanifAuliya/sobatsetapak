import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/haid.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/layar/beranda.dart';
import 'package:sobat_setapak/layar/gajian.dart';
import 'package:sobat_setapak/layar/haid.dart';
import 'package:sobat_setapak/layar/sholat_bulan.dart';

import 'pembantu.dart';

DateTime tgl(int t, [int b = 12]) => DateTime(2026, b, t);

void main() {
  for (final (huruf, lebar) in [(1.0, 1080.0), (1.3, 990.0)]) {
    testWidgets('layar haid dan gajian, huruf $huruf', (t) async {
      final p = await mulai(t);
      t.view.physicalSize = Size(lebar, 2400);
      t.platformDispatcher.textScaleFactorTestValue = huruf;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final masalah = <String>[];
      Future<void> tunggu() async {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await t.pump();
        await t.pump(const Duration(milliseconds: 700));
      }

      Future<void> lihat(String nama, {bool geser = true}) async {
        await tunggu();
        final e = t.takeException();
        if (e != null) masalah.add('$nama: ${'$e'.split('\n').first}');
        await cocok('${huruf == 1 ? 'h' : 'hbesar'}_$nama');
        final g = find.byType(Scrollable).hitTestable();
        if (!geser || g.evaluate().isEmpty) return;
        for (var i = 0; i < 3; i++) {
          await t.drag(g.first, const Offset(0, -700), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 300));
          final e = t.takeException();
          if (e != null) masalah.add('$nama digeser: ${'$e'.split('\n').first}');
          if (i == 0) await cocok('${huruf == 1 ? 'h' : 'hbesar'}_${nama}_2');
        }
      }

      Future<void> tekan(String teks) async {
        final f = find.text(teks).last;
        await t.ensureVisible(f);
        await t.pump();
        await t.tap(f);
        await tunggu();
      }

      await t.runAsync(() async {
        await p.simpanLokasi(const Lokasi('Makassar', -5.1477, 119.4327));
        await p.simpanNama('Hanif');
        await p.uang.simpanGaji(3000000, tanggal: 1);
      });
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      Future<void> layar(String nama, Widget w) async {
        nav.push(MaterialPageRoute<void>(builder: (_) => w)).ignore();
        await lihat(nama);
        nav.pop();
        await tunggu();
      }

      await layar('gajian', LayarGajian(p));
      await layar('atur_mati', LayarAturHaid(p));
      await t.runAsync(() => p.haid.nyalakan(true));
      await layar('kosong', LayarHaid(p));
      await layar('riwayat_kosong', LayarRiwayatHaid(p));
      await layar('puasa_kosong', LayarQadhaPuasa(p));
      await t.runAsync(() async {
        for (final (a, b) in [
          (tgl(29, 8), tgl(4, 9)),
          (tgl(27, 9), tgl(3, 10)),
          (tgl(26, 10), tgl(1, 11)),
          (tgl(23, 11), tgl(28, 11)),
        ]) {
          await p.haid.simpanMasa(a, b);
          await p.haid.simpanHarian(
            a,
            const HarianHaid(deras: Deras.sedang, keluhan: {'Kram', 'Pegal'}),
          );
        }
        await p.haid.aturHutangPuasa(7);
        await p.haid.catatGantiPuasa(tgl(10), true);
        await p.haid.catatGantiPuasa(tgl(14), true);
        for (final h in [18, 19, 20, 21, 23]) {
          for (final w in Waktu.values) {
            await p.catat(w, Status.awal, hari: tgl(h));
          }
        }
      });
      await layar('atur', LayarAturHaid(p));
      await layar('puasa', LayarQadhaPuasa(p));

      // Mulai dari tombolnya sampai tersimpan.
      nav.push(MaterialPageRoute<void>(builder: (_) => LayarHaid(p))).ignore();
      await lihat('siap');
      nav.pop();
      await tunggu();
      expect(find.text('Perkiraannya sekitar hari ini'), findsOneWidget);
      // Pintasannya di Hari ini, disamarkan dan tidak, saat haidnya masih lama.
      await t.runAsync(() => p.haid.simpanMasa(tgl(19), tgl(23)));
      await lihat('pintasan_samar', geser: false);
      expect(find.text('Catatan bulanan'), findsOneWidget);
      await t.runAsync(() => p.haid.aturSamar(false));
      await lihat('pintasan', geser: false);
      expect(find.text('Haid berikutnya'), findsOneWidget);
      await t.runAsync(() async {
        await p.haid.aturSamar(true);
        await p.haid.hapusMasa(p.haid.masa.first.id);
      });
      await tunggu();
      nav.push(MaterialPageRoute<void>(builder: (_) => LayarHaid(p))).ignore();
      await tunggu();
      await tekan('Haid mulai');
      await tekan('Pilih tanggal');
      await lihat('mulai_tanggal', geser: false);
      await tekan('22');
      await tekan('Ashar');
      await tekan('Belum');
      await lihat('mulai', geser: false);
      await tekan('Simpan');
      expect(p.haid.berjalan?.mulai, tgl(22));
      expect(p.haid.berjalan?.mulaiWaktu, Waktu.ashar);
      expect(p.qadha[Waktu.ashar.index], 1);
      await lihat('jalan');
      // Haid berikutnya tetap ditandai di bulan depan selama yang ini masih berjalan.
      await t.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, 4000));
      await tunggu();
      await t.ensureVisible(find.byTooltip('Bulan berikutnya'));
      await tunggu();
      await t.tap(find.byTooltip('Bulan berikutnya'));
      await tunggu();
      expect(find.text('Januari 2027'), findsOneWidget);
      await lihat('jalan_depan', geser: false);
      await t.tap(find.byTooltip('Bulan sebelumnya'));
      await tunggu();
      await t.drag(find.byType(Scrollable).hitTestable().first, const Offset(0, 4000));
      await tunggu();
      await tekan('Catat hari ini');
      await tekan('Kram');
      await tekan('Biasa');
      await lihat('catat', geser: false);
      await tekan('Simpan');
      expect(p.haid.harian['2026-12-24']?.keluhan, {'Kram'});
      await tekan('Sudah selesai');
      await lihat('selesai', geser: false);
      await tekan('Masih ragu, cek besok');
      nav.pop();
      await tunggu();

      await layar('riwayat', LayarRiwayatHaid(p));
      await layar('tracker', LayarTracker(p));
      await layar('sunnah', LayarSunnah(p));
      for (final n in ['Hari ini', 'Sholat']) {
        await t.tap(find.descendant(of: find.byType(Beranda), matching: find.text(n)).last);
        await lihat('tab_${n.replaceAll(' ', '_')}');
      }

      // Selesai mengembalikan hitungan sholat.
      bukaSelesai(nav.context, p);
      await tunggu();
      await tekan('Simpan');
      expect(p.haid.berjalan, isNull);
      expect(p.wajibDihitung(tgl(23)), 5);
      expect(p.wajibDihitung(tgl(24)), greaterThan(0));

      // Lewat 15 hari: sekali sehari ditanya.
      await t.runAsync(() async {
        await p.haid.hapusMasa(p.haid.masa.first.id);
        await p.haid.hapusMasa(p.haid.masa.first.id);
        await p.haid.simpanMasa(tgl(5), null);
      });
      await t.runAsync(() => p.haid.muat());
      tanyaKelamaan(nav.context, p).ignore();
      await lihat('lama', geser: false);
      await tekan('Ingatkan aku besok');
      tanyaKelamaan(nav.context, p).ignore();
      await tunggu();
      expect(find.text('Ingatkan aku besok'), findsNothing);
      await t.pumpWidget(const SizedBox());
      expect(masalah.join('\n'), '');
    });
  }
}
