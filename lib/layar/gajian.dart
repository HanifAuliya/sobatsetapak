import 'package:material_ui/material_ui.dart';

import '../data/haid.dart' show selisihHari;
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart' show dompetAwal;
import 'gambar.dart';
import 'sholat.dart';
import 'umum.dart';

/// Tanggal 1 sampai 31, lalu hari terakhir bulan yang nilainya nol.
class KisiTanggal extends StatelessWidget {
  const KisiTanggal(this.nilai, this.tap, {super.key});
  final int nilai;
  final ValueChanged<int> tap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: bayangan,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 5,
          crossAxisSpacing: 5,
          children: [for (var i = 1; i <= 31; i++) _kotak(i, '$i')],
        ),
        const SizedBox(height: 8),
        SizedBox(height: 46, width: double.infinity, child: _kotak(0, 'Hari terakhir bulan')),
        const SizedBox(height: 10),
        Text(
          nilai == 0
              ? 'Mengikuti panjang bulannya: 28, 29, 30, atau 31.'
              : nilai > 28
              ? 'Kalau bulannya lebih pendek, dipakai hari terakhir.'
              : 'Gaji masuk tiap tanggal $nilai.',
          style: isi(14, warna: Warna.teksRedup),
        ),
      ],
    ),
  );

  Widget _kotak(int i, String teks) => Semantics(
    button: true,
    selected: i == nilai,
    label: i == 0 ? null : 'Tanggal $i',
    excludeSemantics: i != 0,
    child: Material(
      color: i == nilai ? Warna.kuning : Warna.dasar,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => tap(i),
        child: Center(
          child: Text(teks, style: isi(i == 0 ? 15 : 16, tebal: i == nilai || i == 0 ? 700 : 500)),
        ),
      ),
    ),
  );
}

class LayarGajian extends StatefulWidget {
  const LayarGajian(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarGajian> createState() => _LayarGajianState();
}

class _LayarGajianState extends State<LayarGajian> {
  late final u = widget.p.uang;
  late final _n = Nominal(u.gaji);
  late int _tgl = u.tanggalGajian;
  late AkhirPekan _aturan = u.akhirPekan;
  late bool _otomatis = u.otomatisSejak != null;
  late int _dompet = u.dompet.any((d) => d.id == u.dompetGaji)
      ? u.dompetGaji!
      : dompetAwal(u, 'Bank');
  late int? _ingat = u.ingatGajian;

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    await u.simpanGaji(_n.nilai);
    await u.simpanGajian(
      tanggal: _tgl,
      aturan: _aturan,
      otomatis: _otomatis,
      dompetnya: _dompet,
      ingat: _ingat,
    );
    // Kalau hari ini tanggalnya dan dipilih langsung masuk, gajinya dicatat sekarang.
    final masuk = await u.catatGajiOtomatis();
    if (!mounted) return;
    pesan(context, masuk ? 'Tersimpan, gajinya sudah dicatat' : 'Gajianmu tersimpan');
    Navigator.pop(context);
  }

  String _geseran(DateTime h) {
    final pas = _tgl == 0
        ? DateTime(h.year, h.month + 1, 0).day
        : _tgl.clamp(1, DateTime(h.year, h.month + 1, 0).day);
    if (h.day == pas) return '';
    return _aturan == AkhirPekan.maju ? 'Dimajukan' : 'Dimundurkan';
  }

  @override
  Widget build(BuildContext context) => Halaman(widget.p, 'Gajian', (_) {
    final tiga = u.gajianBerikutnya(3, tanggal: _tgl, aturan: _aturan);
    final lagi = selisihHari(u.hariIni, tiga.first);
    return [
      KartuHijau(
        atas: 'Gajian berikutnya',
        besar: tanggalPendek(tiga.first),
        bawah: '${namaHari[tiga.first.weekday - 1]}, ${lagi == 1 ? 'besok' : '$lagi hari lagi'}',
        sorot: true,
      ),
      const SizedBox(height: 18),
      Bagian('Gaji per bulan', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian('Tanggal berapa tiap bulan?', KisiTanggal(_tgl, (x) => setState(() => _tgl = x))),
      Bagian(
        'Kalau jatuh di Sabtu atau Minggu',
        Pilihanku(
          AkhirPekan.values,
          (x) => x.nama,
          aktif: (x) => x == _aturan,
          tap: (x) => setState(() => _aturan = x),
        ),
      ),
      Bagian(
        'Tiga gajian berikutnya',
        Kartu([
          for (final h in tiga)
            BarisNilai(
              tanggalPanjang(h),
              '',
              lambang: const (Gambar.koin, Warna.ubinKuning),
              kanan: _geseran(h).isEmpty
                  ? null
                  : Text(_geseran(h), style: isi(14, warna: Warna.teksRedup)),
            ),
        ]),
      ),
      Bagian(
        'Saat hari gajian',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Pilihanku(
              const [false, true],
              (x) => x ? 'Langsung masuk' : 'Tanya dulu',
              aktif: (x) => x == _otomatis,
              tap: (x) => setState(() => _otomatis = x),
            ),
            const SizedBox(height: 8),
            Text(
              _otomatis
                  ? 'Saldo langsung bertambah dan dibagi ke empat pos begitu aplikasi dibuka.'
                  : 'Muncul pertanyaan dulu. Saldo baru bertambah setelah kamu jawab sudah masuk.',
              style: isi(15, warna: Warna.teksRedup),
            ),
          ],
        ),
      ),
      Bagian(
        'Masuk ke dompet',
        Pilihanku(
          u.dompet,
          (d) => d.nama,
          aktif: (d) => d.id == _dompet,
          tap: (d) => setState(() => _dompet = d.id),
        ),
      ),
      Bagian(
        'Ingatkan',
        Pilihanku<int?>(
          const [0, 1, null],
          (x) => switch (x) {
            0 => 'Hari itu',
            1 => 'Sehari sebelum',
            _ => 'Tidak',
          },
          aktif: (x) => x == _ingat,
          tap: (x) => setState(() => _ingat = x),
        ),
      ),
      TombolBesar('Simpan', tap: _n.nilai > 0 ? _simpan : null),
    ];
  });
}
