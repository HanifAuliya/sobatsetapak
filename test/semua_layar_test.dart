import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sobat_setapak/data/basis_data.dart';
import 'package:sobat_setapak/data/jadwal.dart';
import 'package:sobat_setapak/data/kebiasaan.dart';
import 'package:sobat_setapak/data/diri.dart';
import 'package:sobat_setapak/data/nota.dart';
import 'package:sobat_setapak/data/uang.dart';
import 'package:sobat_setapak/layar/atur_alarm.dart';
import 'package:sobat_setapak/layar/belajar.dart';
import 'package:sobat_setapak/layar/beranda.dart';
import 'package:sobat_setapak/layar/catat_uang.dart';
import 'package:sobat_setapak/layar/catatan.dart';
import 'package:sobat_setapak/layar/curah.dart';
import 'package:sobat_setapak/layar/hari_ini.dart';
import 'package:sobat_setapak/layar/impian.dart';
import 'package:sobat_setapak/layar/kebiasaan.dart';
import 'package:sobat_setapak/layar/kunci.dart';
import 'package:sobat_setapak/layar/laporan.dart';
import 'package:sobat_setapak/layar/latihan.dart';
import 'package:sobat_setapak/layar/lembar.dart';
import 'package:sobat_setapak/layar/minggu.dart';
import 'package:sobat_setapak/layar/notifikasi.dart';
import 'package:sobat_setapak/layar/profil.dart';
import 'package:sobat_setapak/layar/scan.dart';
import 'package:sobat_setapak/layar/setapak.dart';
import 'package:sobat_setapak/layar/sholat_bulan.dart';
import 'package:sobat_setapak/layar/tabungan.dart';
import 'package:sobat_setapak/layar/uang.dart';
import 'package:sobat_setapak/pengendali.dart';

import 'pembantu.dart';

const _panjang = 'Lanjut kuliah S2 teknik informatika di luar kota';

Future<void> isi(Pengendali p) async {
  final u = p.uang, d = p.diri;
  await p.simpanLokasi(const Lokasi('Makassar', -5.1477, 119.4327));
  await p.simpanNama('Hanif');
  await u.simpanGaji(3500000, tanggal: 1);
  final id = await d.simpanImpian({'nama': 'Umrah', 'biaya': 30000000, 'target': '2028-12-01'});
  await d.simpanImpian({'nama': _panjang, 'biaya': 45000000});
  await d.tambahTahapan(id, 'Bikin paspor');
  Transaksi t(DateTime h, int n, String k, String c, int pos, {Jenis j = Jenis.keluar}) =>
      Transaksi(
        pada: h,
        jenis: j,
        jumlah: n,
        kategori: k,
        catatan: c,
        dompet: u.dompet.first.id,
        pos: j == Jenis.keluar ? pos : null,
        bagi: j == Jenis.masuk ? u.pembagian : null,
      );
  for (final b in [11, 12]) {
    await u.catat(t(DateTime(2026, b), 3500000, 'Gaji', '', 0, j: Jenis.masuk));
    for (var i = 2; i < 24; i++) {
      await u.catat(t(DateTime(2026, b, i, 12), 20000 + i * b * 100, 'Makan', 'Makan siang', 0));
    }
    await u.catat(t(DateTime(2026, b, 6), 20000, 'Sedekah', 'Infaq Jumat', 3));
  }
  await u.catat(t(kini, 10000, 'Makan', 'Makan siang', 0));
  await u.catat(t(kini, 3000, 'Jajan', 'Es kopi', 1));
  await u.catat(t(kini, 2000, 'Transportasi', 'Parkir', 0));
  await u.catat(t(kini, 25000, 'Belanja', 'Sabun, sampo, dan perlengkapan mandi lain', 0));
  await u.catatKeluar(null, talanganJumlah: 45000, teman: 'Raka', untuk: 'Makan', dompetnya: 1);
  await u.simpanTetap('Langganan Claude', 350000, 27, 3);
  await u.simpanTetap('Listrik', 200000, 5, 3);
  await u.tambahBelanja('Beras 5 kg', 75000);
  await u.tambahBelanja('Sepatu lari', 400000, tunda: true);
  await d.simpanGerakan({'nama': 'Push-up', 'satuan': 'kali', 'target': 5});
  await d.simpanHariLatihan(42);
  for (var i = 1; i < 24; i++) {
    final h = DateTime(2026, 12, i);
    for (final w in Waktu.values) {
      if ((i + w.index) % 6 > 0) {
        await p.catat(w, Status.values[(i + w.index) % 5 == 0 ? 2 : i % 2], hari: h);
      }
    }
    for (final (j, s) in p.sunnah.indexed) {
      if ((i * (j + 2)) % 3 > 0 && s.nama != 'Rawatib') await p.catatSunnah(s.id, hari: h);
    }
    for (var b = 0; b < i % 6; b++) {
      await p.catatRawatib(h, b);
    }
    if (i % 4 == 0) {
      await d.simpanCurah(
        kunciTanggal(h),
        i % 5,
        'Hari ke-$i lumayan. Tidur lebih awal malam ini.',
      );
    }
  }
  await d.simpanCurah('2026-12-23', 0, 'Besok satu-satu saja, mulai dari yang paling kecil. Lega.');
  await d.sematkan(d.curah['2026-12-23']!, Semat.kalimat);
  await d.simpanBerat(65500);
  await d.catatLatihan(d.gerakan.first.id, 15, 6);
  await d.tambahKegiatan('Kumpul tugas akhir dan revisi bab tiga', kini, 19 * 60);
  await p.simpanKebiasaan(
    const Kebiasaan(
      nama: 'Latihan listening',
      ukuran: Ukuran.durasi,
      target: 30,
      satuan: 'menit',
      ringan: 'Dengar 1 lagu',
      belajar: true,
    ),
  );
  await p.catatKebiasaan(DateTime(2026, 12, 23), p.kebiasaan.first, const Hasil(30));
}

void main() {
  for (final (huruf, lebar) in [(1.0, 1080.0), (1.3, 990.0)]) {
    testWidgets('semua layar, huruf $huruf', (t) async {
      final p = await mulai(t);
      t.view.physicalSize = Size(lebar, 2400);
      t.platformDispatcher.textScaleFactorTestValue = huruf;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.runAsync(() => isi(p));
      await t.pump();
      final masalah = <String>[];
      Future<void> lihat(String nama) async {
        await t.pump();
        await t.pump(const Duration(milliseconds: 700));
        final e = t.takeException();
        if (e != null) masalah.add('$nama: ${'$e'.split('\n').first}');
        await cocok(huruf == 1 ? 'l_$nama' : 'besar_$nama');
        final g = find.byType(Scrollable).hitTestable();
        if (g.evaluate().isNotEmpty) {
          for (var i = 0; i < 6; i++) {
            await t.drag(g.first, const Offset(0, -700), warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 300));
            final e = t.takeException();
            if (e != null) masalah.add('$nama digeser: ${'$e'.split('\n').first}');
            if (i == 0) await cocok(huruf == 1 ? 'l_${nama}_2' : 'besar_${nama}_2');
            if (i == 5 && nama.startsWith('tab')) {
              await cocok(huruf == 1 ? 'l_${nama}_3' : 'besar_${nama}_3');
            }
          }
        }
      }

      for (final n in ['Hari ini', 'Sholat', 'Uang', 'Diri', 'Setapak']) {
        await t.tap(find.descendant(of: find.byType(Beranda), matching: find.text(n)).last);
        await lihat('tab_${n.replaceAll(' ', '_')}');
      }
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      final k = p.kebiasaan.first;
      final layar = <String, Widget>{
        'profil': LayarProfil(p),
        'pengingat': LayarPengingat(p),
        'notifikasi': LayarNotifikasi(p),
        'cadangan': LayarCadangan(p),
        'pin': BuatPin(p),
        'minggu': LayarMinggu(p),
        'kebiasaan': LayarKebiasaan(p, k.id!),
        'hitung': HitungWaktu(p, k),
        'tracker': LayarTracker(p),
        'rawatib': LayarRawatib(p),
        'sunnah': LayarSunnah(p),
        'qadha': LayarQadha(p),
        'pembagian': LayarPembagian(p),
        'infaq': LayarInfaq(p),
        'tetap': LayarTetap(p),
        'talangan': LayarTalangan(p),
        'dompet': LayarDompet(p),
        'belanja': LayarBelanja(p),
        'zakat': LayarZakat(p),
        'catat': CatatKeluar(p),
        'transaksi': LayarTransaksi(p),
        'laporan': LayarLaporan(p),
        'harian': LayarLaporan(p, harian: true),
        'impian': LayarImpian(p),
        'satu_impian': LayarSatuImpian(p, p.diri.impian.first.id),
        'form_impian': FormImpian(p),
        'tabungan': LayarTabungan(p),
        'latihan': LayarLatihan(p),
        'sesi': SesiLatihan(p),
        'cek_minggu': LayarCekMinggu(p),
        'evaluasi': LayarEvaluasi(p, DateTime(2026, 12)),
        'evaluasi_lalu': LayarEvaluasi(p, DateTime(2026, 11)),
        'curah': LayarCurah(p),
        'tulis': TulisCurah(p),
        'catatan': BukaCatatan(p, '2026-12-23'),
        'scan': ScanNota(p),
        'nota': PeriksaNota(
          p,
          const Nota(
            toko: 'Indomaret Perintis Kemerdekaan',
            barang: [BarangNota('Beras', 75000), BarangNota('Teh botol', 8500)],
            biaya: 0,
            total: 83500,
          ),
        ),
      };
      for (final e in layar.entries) {
        nav.push(MaterialPageRoute<void>(builder: (_) => e.value));
        await lihat(e.key);
        nav.pop();
        await t.pump();
        await t.pump(const Duration(milliseconds: 700));
      }
      final lembar = <String, Widget>{
        'atur_alarm': LembarAturAlarm(p),
        'belajar': TambahBelajar(p),
        'beranda': AturBeranda(p),
        'jadwal': TambahJadwal(p, p.hariIni),
        'kegiatan': IsiKegiatan(p, p.hariIni),
        'isi_hari': IsiHari(p, DateTime(2026, 12, 22)),
        'sisihkan': Sisihkan(p),
        'masuk': UangMasuk(p),
        'setor': PindahUang.setor(p, p.diri.impian.first.id),
        'pindah': PindahUang(p),
        'capek': LagiCapek(p),
      };
      for (final e in lembar.entries) {
        bukaLembar<void>(nav.context, e.key, e.value).ignore();
        await lihat('lembar_${e.key}');
        nav.pop();
        await t.pump();
        await t.pump(const Duration(milliseconds: 700));
      }
      await t.pumpWidget(const SizedBox());
      expect(masalah.join('\n'), '');
    });
  }
}
