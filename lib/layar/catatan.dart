import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'curah.dart';
import 'lembar.dart';
import 'umum.dart';

/// Satu tulisan. Warnanya mengikuti suasana hati.
class KartuCatatan extends StatelessWidget {
  const KartuCatatan(
    this.c, {
    super.key,
    required this.tap,
    this.besar = false,
    this.tanggalDiAtas = false,
  });
  final Curah c;
  final bool tanggalDiAtas;
  final VoidCallback tap;

  /// Untuk catatan tersemat, yang boleh tampil seluruhnya.
  final bool besar;

  @override
  Widget build(BuildContext context) {
    final tanggal = Text(tanggalPanjang(DateTime.parse(c.tanggal)), style: isi(14));
    final semua = besar && c.semat == Semat.semua && c.lanjutan.isNotEmpty;
    return Material(
      color: latarSuasana[c.suasana],
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Wajah(c.suasana, ukuran: 32),
                  const SizedBox(width: 8),
                  Expanded(child: tanggalDiAtas ? tanggal : const SizedBox()),
                  if (besar) const Icon(Icons.push_pin, size: 18, color: Warna.teks),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                c.kalimat,
                maxLines: besar ? 6 : 5,
                overflow: TextOverflow.ellipsis,
                style: judul(besar ? 23 : 18),
              ),
              if (semua) ...[const SizedBox(height: 8), Text(c.lanjutan, style: isi(16))],
              if (!tanggalDiAtas) ...[const SizedBox(height: 10), tanggal],
            ],
          ),
        ),
      ),
    );
  }
}

class DuaKolom extends StatelessWidget {
  const DuaKolom(this.anak, {super.key});
  final List<Widget> anak;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var k = 0; k < 2; k++) ...[
        if (k > 0) const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = k; i < anak.length; i += 2) ...[anak[i], const SizedBox(height: 10)],
            ],
          ),
        ),
      ],
    ],
  );
}

class BukaCatatan extends StatefulWidget {
  const BukaCatatan(this.p, this.tanggal, {super.key});
  final Pengendali p;
  final String tanggal;

  @override
  State<BukaCatatan> createState() => _BukaCatatanState();
}

class _BukaCatatanState extends State<BukaCatatan> {
  Pengendali get p => widget.p;
  late String _tgl = widget.tanggal;

  Future<void> _hapus() async {
    if (!await yakin(
      context,
      'Hapus tulisan ini?',
      'Tulisan dan suasana hati di hari ini hilang.',
      'Hapus',
    )) {
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    await p.diri.hapusCurah(_tgl);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: p,
    builder: (context, _) {
      final c = p.diri.curah[_tgl];
      if (c == null) return const Scaffold();
      // Urut dari yang terbaru.
      final urut = p.diri.curah.keys.toList();
      final i = urut.indexOf(_tgl);
      final h = DateTime.parse(_tgl);
      final belajar = [
        for (final k in p.kebiasaan)
          if (k.belajar) p.semuaHasil[_tgl]?[k.id]?.nilai ?? 0,
      ].fold<int>(0, (a, n) => a + n);
      final tapak =
          1 +
          Waktu.values.where((w) => p.catatan.containsKey('$_tgl/${w.index}')).length +
          (p.semuaHasil[_tgl]?.length ?? 0) +
          p.diri.kegiatanPada(h).where((k) => k.selesai).length +
          (p.diri.sudahLatihan(h) ? 1 : 0);
      final tersemat = p.diri.disematkan.any((x) => x.tanggal == _tgl);
      void geser(int n) => setState(() => _tgl = urut[i + n]);
      return Scaffold(
        backgroundColor: latarSuasana[c.suasana],
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v > 200 && i < urut.length - 1) geser(1);
                    if (v < -200 && i > 0) geser(-1);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      Row(
                        children: [
                          _bulat('Tutup', Bentuk.silang, () => Navigator.pop(context)),
                          const Spacer(),
                          _bulat(
                            'Catatan sebelumnya',
                            Bentuk.kiri,
                            i < urut.length - 1 ? () => geser(1) : null,
                          ),
                          const SizedBox(width: 8),
                          _bulat(
                            'Catatan berikutnya',
                            Bentuk.kanan,
                            i > 0 ? () => geser(-1) : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Align(alignment: Alignment.centerLeft, child: Wajah(c.suasana, ukuran: 104)),
                      const SizedBox(height: 8),
                      Text(tanggalPanjang(h), style: isi(15, tebal: 600)),
                      const SizedBox(height: 8),
                      Text(c.kalimat, style: judul(c.kalimat.length > 120 ? 24 : 34)),
                      if (c.lanjutan.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(c.lanjutan, style: isi(18)),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Kotak(
                      Row(
                        children: [
                          _angka('Tapak', '$tapak'),
                          _angka('Belajar', belajar == 0 ? 'Tidak ada' : '$belajar menit'),
                          _angka('Workout', p.diri.sudahLatihan(h) ? 'Beres' : 'Tidak ada'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: () => tersemat
                          ? p.diri.sematkan(c, Semat.tidak)
                          : sematkanCatatan(context, p, c),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                      icon: Icon(tersemat ? Icons.push_pin : Icons.push_pin_outlined, size: 20),
                      label: Text(
                        tersemat ? 'Lepas dari Hari ini' : 'Sematkan di Hari ini',
                        style: isi(17, tebal: 700),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TombolBesar(
                            'Ubah',
                            utama: false,
                            tap: () => buka(context, TulisCurah(p, tanggal: _tgl)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: TombolBesar('Hapus', utama: false, tap: _hapus)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _angka(String nama, String nilai) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(nama, style: isi(13, warna: Warna.teksRedup)),
        Text(nilai, style: isi(16, tebal: 700)),
      ],
    ),
  );

  Widget _bulat(String nama, Bentuk ikon, VoidCallback? tap) => IconButton.filled(
    tooltip: nama,
    onPressed: tap,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: Warna.teks,
      minimumSize: const Size(44, 44),
    ),
    icon: Ikon(ikon),
  );
}

Future<void> sematkanCatatan(BuildContext context, Pengendali p, Curah c) =>
    bukaLembar<void>(context, 'Sematkan catatan', _Sematkan(p, c));

class _Sematkan extends StatefulWidget {
  const _Sematkan(this.p, this.c);
  final Pengendali p;
  final Curah c;

  @override
  State<_Sematkan> createState() => _SematkanState();
}

class _SematkanState extends State<_Sematkan> {
  Semat _cara = Semat.kalimat;

  /// Hari tambahan setelah hari ini. Null berarti sampai dilepas.
  int? _lama;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian(
        'Yang terlihat di Hari ini',
        Pilihanku(
          const [Semat.kalimat, Semat.semua],
          (s) => s == Semat.kalimat ? 'Kalimat pertama' : 'Seluruh catatan',
          aktif: (s) => s == _cara,
          tap: (s) => setState(() => _cara = s),
        ),
      ),
      Bagian(
        'Sampai kapan',
        Pilihanku<int?>(
          const [0, 6, null],
          (n) => switch (n) {
            0 => 'Hari ini saja',
            6 => 'Seminggu',
            _ => 'Sampai aku lepas',
          },
          aktif: (n) => n == _lama,
          tap: (n) => setState(() => _lama = n),
        ),
      ),
      TombolBesar(
        'Sematkan',
        tap: () async {
          final n = _lama;
          await widget.p.diri.sematkan(
            widget.c,
            _cara,
            sampai: n == null ? null : kunciTanggal(tambahHari(widget.p.hariIni, n)),
          );
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}
