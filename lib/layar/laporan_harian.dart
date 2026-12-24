import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/kebiasaan.dart' show namaHariPendek;
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'sholat.dart';
import 'umum.dart';

/// Isi laporan uang untuk satu hari, dengan perbandingan tujuh hari.
class LaporanHarian extends StatefulWidget {
  const LaporanHarian(this.p, {super.key});
  final Pengendali p;

  @override
  State<LaporanHarian> createState() => _LaporanHarianState();
}

class _LaporanHarianState extends State<LaporanHarian> {
  Pengendali get p => widget.p;
  late DateTime _hari = p.hariIni;

  /// Hari terakhir di grafik. Baru bergeser kalau hari yang dipilih keluar dari grafiknya.
  late DateTime _ujung = _hari;

  void _ke(DateTime h) => setState(() {
    _hari = h;
    if (h.isAfter(_ujung) || h.isBefore(tambahHari(_ujung, -6))) _ujung = h;
  });

  @override
  Widget build(BuildContext context) {
    final u = p.uang;
    final kini = p.hariIni;
    final v = u.padaHari(_hari);
    final d = u.antara(_hari, _hari).toList();
    final keluar = u.keluar(_hari, _hari);
    int jumlah(bool Function(Transaksi) f) => d.where(f).fold(0, (a, t) => a + t.jumlah);
    final jatah = v.adaJatah ? v.jatahHarian : null;
    final sisa = v.adaJatah ? v.sisaAman : 0;
    final luar = [
      if (d.any((t) => t.pos == 3 || t.jenis == Jenis.zakat)) 'sedekah',
      if (d.any((t) => t.tetap != null)) 'tagihan tetap',
    ].join(' dan ');
    final kat = u.perKategori(_hari, _hari).entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final mingguan = [
      for (var i = 6; i >= 0; i--)
        () {
          final h = tambahHari(_ujung, -i);
          return (h, u.keluar(h, h));
        }(),
    ];
    final rata = mingguan.fold<int>(0, (a, e) => a + e.$2) / 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            TombolBulat(Bentuk.kiri, 'Hari sebelumnya', () => _ke(tambahHari(_hari, -1))),
            Expanded(
              child: Column(
                children: [
                  Text(
                    _hari == kini || _hari == tambahHari(kini, -1)
                        ? sebutHari(_hari, kini)
                        : namaHari[_hari.weekday - 1],
                    textAlign: TextAlign.center,
                    style: judul(20),
                  ),
                  Text(
                    '${namaHari[_hari.weekday - 1]}, ${_hari.day} ${namaBulan[_hari.month - 1]}',
                    textAlign: TextAlign.center,
                    style: isi(14, warna: Warna.teksRedup),
                  ),
                ],
              ),
            ),
            TombolBulat(
              Bentuk.kanan,
              'Hari berikutnya',
              _hari == kini ? null : () => _ke(tambahHari(_hari, 1)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        KartuHijau(
          atas: 'Uang keluar',
          besar: rupiah(keluar),
          bawah: [
            if (d.isEmpty)
              'Belum ada catatan'
            else if (jatah != null)
              sisa >= 0
                  ? '${rupiah(sisa)} di bawah jatah ${rupiah(jatah)}'
                  : 'Lewat ${rupiah(-sisa)} dari jatah ${rupiah(jatah)}',
            if (jatah != null && luar.isNotEmpty)
              '${luar[0].toUpperCase()}${luar.substring(1)} tidak dihitung ke jatah',
          ].join('. '),
          // Mengambil tabungan juga menambah dompet, tapi bukan uang masuk.
          baris: [
            ('Uang masuk', rupiah(jumlah((t) => t.jenis == Jenis.masuk || t.jenis == Jenis.ganti))),
            ('Talangan teman', rupiah(jumlah((t) => t.jenis == Jenis.talangan))),
          ],
        ),
        SubJudul(
          'Tujuh hari${_ujung == kini ? ' terakhir' : ''}',
          ket: 'Rata-rata ${rupiah(rata.round())}',
        ),
        Kotak(_grafik(mingguan, jatah)),
        if (kat.isNotEmpty) ...[
          const SubJudul('Per kategori'),
          Kotak(
            Column(
              children: [
                for (final (i, e) in kat.indexed) ...[
                  if (i > 0) const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: Text(e.key, style: isi(15, tebal: 700))),
                      Text(rupiah(e.value), style: isi(15, tebal: 700)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Palang(e.value / kat.first.value, Warna.hijauTua, tinggi: 16),
                ],
              ],
            ),
          ),
        ],
        SubJudul(
          'Catatan hari itu',
          aksi: 'Semua transaksi',
          tap: () => buka(context, LayarTransaksi(p)),
        ),
        if (d.isEmpty)
          const Keterangan('Belum ada catatan.')
        else
          Kartu([for (final t in d) barisTransaksi(context, p, t, tanpaHari: true)]),
        const SizedBox(height: 18),
        TombolBesar('Catat pengeluaran', tambah: true, tap: () => buka(context, CatatKeluar(p))),
      ],
    );
  }

  Widget _grafik(List<(DateTime, int)> d, int? jatah) {
    const tinggi = 120.0;
    final puncak = [...d.map((e) => e.$2), jatah ?? 0, 1].reduce(max);
    final garis = jatah == null ? null : tinggi * jatah / puncak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomPaint(
          foregroundPainter: garis == null ? null : _GarisJatah(garis, _tinggiNama(context)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (h, n) in d)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: h == _hari,
                    label: '${namaHari[h.weekday - 1]} ${h.day}, ${rupiah(n)}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _ke(h),
                      child: Column(
                        children: [
                          FittedBox(
                            child: Text(
                              n == 0 ? '0' : '${(n / 1000).round()}',
                              style: isi(13, tebal: h == _hari ? 700 : 500),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 26,
                            height: max(3, tinggi * n / puncak),
                            decoration: BoxDecoration(
                              color: h == _hari ? Warna.hijauTua : const Color(0xFFB5C8BE),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            ),
                          ),
                          SizedBox(
                            height: _tinggiNama(context),
                            child: Center(
                              child: Text(
                                namaHariPendek[h.weekday - 1],
                                style: isi(13, tebal: h == _hari ? 700 : 500),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          children: [
            Text('Angka dalam ribu rupiah', style: isi(14, warna: Warna.teksRedup)),
            if (jatah != null)
              Text('- - Jatah ${rupiah(jatah)}', style: isi(14, warna: Warna.teksRedup)),
          ],
        ),
      ],
    );
  }

  double _tinggiNama(BuildContext c) => MediaQuery.textScalerOf(c).scale(13) * 1.4 + 8;
}

class _GarisJatah extends CustomPainter {
  const _GarisJatah(this.tinggi, this.bawah);
  final double tinggi, bawah;

  @override
  void paint(Canvas c, Size s) {
    final y = s.height - bawah - tinggi;
    final cat = Paint()
      ..color = const Color(0xFF6E8A80)
      ..strokeWidth = 2;
    for (var x = 0.0; x < s.width; x += 10) {
      c.drawLine(Offset(x, y), Offset(min(x + 6, s.width), y), cat);
    }
  }

  @override
  bool shouldRepaint(_GarisJatah l) => l.tinggi != tinggi || l.bawah != bawah;
}
