import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/data/nota.dart';
import 'package:sobat_setapak/layar/notifikasi.dart';
import 'package:sobat_setapak/layar/popup.dart';
import 'package:sobat_setapak/layar/profil.dart';
import 'package:sobat_setapak/layar/sampai_besok.dart';
import 'package:sobat_setapak/layar/scan.dart';
import 'package:sobat_setapak/layar/umum.dart';
import 'package:sobat_setapak/data/basis_data.dart';

import 'pembantu.dart';

const makassar = Lokasi('Makassar', -5.1477, 119.4327);

/// Memberi waktu database dan layarnya bergantian selesai.
Future<void> tunggu(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 150));
  }
}

void main() {
  testWidgets('kotak notifikasi berisi yang belum beres, lalu dianggap terbaca', (t) async {
    final p = await mulai(t);
    await t.runAsync(() async {
      await p.simpanLokasi(makassar);
      await p.catat(Waktu.subuh, Status.awal);
      await p.uang.simpanTetap('Listrik', 100000, 28, 5);
      await p.uang.catatKeluar(
        null,
        talanganJumlah: 30000,
        teman: 'Raka',
        untuk: 'Makan siang',
        dompetnya: 1,
      );
      await p.db.ubah('talangan', 1, {'tanggal': '2026-12-20'});
      await p.uang.muat();
    });
    await t.pump();
    final n = {for (final x in daftarNotif(p)) x.judul: x.isi};
    expect(n.keys, containsAll(['Dzuhur belum dicatat', 'Ashar belum dicatat']));
    expect(n.keys, isNot(contains('Subuh belum dicatat')));
    expect(n['Listrik 4 hari lagi'], 'Rp100.000 sudah dipisahkan.');
    expect(n['Raka belum mengganti'], 'Rp30.000 untuk makan siang.');
    await ketuk(t, find.byTooltip('Notifikasi, ada yang baru'));
    expect(find.text('Listrik 4 hari lagi'), findsOneWidget);
    await cocok('notifikasi');
    expect(adaNotifBaru(p), isFalse);
  });

  testWidgets('tombol kembali menutup dengan layar penutup', (t) async {
    final p = await mulai(t);
    await t.runAsync(() => p.simpanLokasi(makassar));
    await t.runAsync(() => p.simpanNama('Hanif'));
    final keluar = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (m) async {
      if (m.method == 'SystemNavigator.pop') keluar.add(m.method);
      return null;
    });
    await ketuk(t, find.text('Uang'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(LayarSampaiBesok), findsNothing);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Sampai nanti, Hanif'), findsOneWidget);
    expect(find.textContaining('Alarmnya sudah nyala.'), findsOneWidget);
    await cocok('sampai_nanti');
    await t.pump(const Duration(seconds: 2));
    expect(keluar, hasLength(1));
    await t.pumpAndSettle();
    expect(find.byType(LayarSampaiBesok), findsNothing);
  });

  testWidgets('sampai puncak muncul sekali, setelah layar lain ditutup', (t) async {
    final p = await mulai(t);
    await t.runAsync(() async {
      await p.simpanLokasi(makassar);
      for (final w in Waktu.values) {
        await p.catat(w, Status.awal);
      }
    });
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    buka<void>(nav.context, LayarProfil(p)).ignore();
    await t.pumpAndSettle();
    await t.runAsync(() => p.diri.simpanCurah('2026-12-24', 3, 'Lega'));
    await t.pumpAndSettle();
    expect(find.text('Sampai puncak'), findsNothing);
    nav.pop();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 200));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    expect(find.text('Sampai puncak'), findsOneWidget);
    await cocok('puncak');
    await ketuk(t, find.text('Tutup'));
    await t.pumpAndSettle();
    expect(find.text('Sampai puncak'), findsNothing);
  });

  testWidgets('saklar sholat wajib minta kepastian, batas tersimpan', (t) async {
    final p = await mulai(t);
    await t.runAsync(() => p.simpanLokasi(makassar));
    buka<void>(t.element(find.byType(Scaffold).first), LayarPengingat(p)).ignore();
    await t.pumpAndSettle();
    await cocok('pengingat');
    await ketuk(t, find.text('Sholat wajib'));
    await ketuk(t, find.text('Batal'));
    expect(p.alarmSholat, isTrue);
    await ketuk(t, find.text('Sholat wajib'));
    await ketuk(t, find.text('Matikan'));
    await tunggu(t);
    expect(p.alarmSholat, isFalse);
    await ketuk(t, find.text('Paling banyak sehari'));
    await ketuk(t, find.byTooltip(RegExp('^Tambah.*anyak')).last);
    await ketuk(t, find.text('Simpan'));
    await tunggu(t);
    expect((p.batasPengingat.sehari, p.batasPengingat.dari), (5, 1320));
    expect(find.text('5 kali'), findsOneWidget);
  });

  testWidgets('nota tersimpan dengan pop-up, latihan beres bergambar', (t) async {
    final p = await mulai(t);
    final c = t.element(find.byType(Scaffold).first);
    buka<void>(
      c,
      PeriksaNota(
        p,
        const Nota(
          toko: 'Warung',
          barang: [BarangNota('Nasi', 22000), BarangNota('Teh', 5000)],
          biaya: 0,
          total: 27000,
        ),
      ),
    ).ignore();
    await t.pumpAndSettle();
    await ketuk(t, find.text('Teh'));
    await t.enterText(find.byType(TextField).last, 'Raka');
    await t.pump();
    await ketuk(t, find.text('Simpan Rp22.000'));
    await tunggu(t);
    expect(find.text('Nota tersimpan'), findsOneWidget);
    await cocok('nota_tersimpan');
    await ketuk(t, find.text('Lihat talangan'));
    await t.pumpAndSettle();
    expect(find.text('Nota tersimpan'), findsNothing);
    expect(p.uang.belumDiganti.single.jumlah, 5000);
    popup<bool>(
      c,
      'Latihan beres',
      '10 push-up hari ini.',
      atas: const SatuTapak(),
      tombol: const [('Tutup', false, GayaTombol.utama)],
    ).ignore();
    await t.pumpAndSettle();
    await cocok('latihan_beres');
  });
}
