import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'impian.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'umum.dart';

const _pertanyaan = [
  'Apa yang bikin berat hari ini?',
  'Apa yang kamu syukuri hari ini?',
  'Hari ini ngapain saja?',
  'Apa satu hal kecil yang berhasil hari ini?',
];

const warnaSuasana = [
  Warna.oranye, Color(0xFFF7B99F), Color(0xFFDFE8E1), Warna.hijauMuda, Warna.kuning, //
];

class Wajah extends StatelessWidget {
  const Wajah(this.suasana, {super.key, this.ukuran = 28});
  final int suasana;
  final double ukuran;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(ukuran), painter: _Wajah(suasana));
}

class _Wajah extends CustomPainter {
  _Wajah(this.s);
  final int s;

  @override
  void paint(Canvas c, Size z) {
    c.scale(z.width / 24);
    final isi = Paint()..color = Warna.teks;
    c
      ..drawCircle(const Offset(8, 9), 1.4, isi)
      ..drawCircle(const Offset(16, 9), 1.4, isi);
    final lengkung = const [-5.0, -2.5, 0.0, 3.0, 6.5][s];
    c.drawPath(
      Path()
        ..moveTo(7, 14.5 - lengkung / 5)
        ..quadraticBezierTo(12, 14.5 + lengkung * 0.8, 17, 14.5 - lengkung / 5),
      Paint()
        ..color = Warna.teks
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(_Wajah l) => l.s != s;
}

class TulisCurah extends StatefulWidget {
  const TulisCurah(this.p, {super.key, this.tanggal});
  final Pengendali p;
  final String? tanggal;

  @override
  State<TulisCurah> createState() => _TulisCurahState();
}

class _TulisCurahState extends State<TulisCurah> {
  Pengendali get p => widget.p;
  late final _tgl = widget.tanggal ?? kunciTanggal(p.hariIni);
  late final _lama = p.diri.curah[_tgl];
  late final _t = TextEditingController(text: _lama?.isi);
  late int _s = _lama?.suasana ?? 2;
  late bool _berubah = false;
  int _q = 0;
  Timer? _tunda;

  @override
  void dispose() {
    _tunda?.cancel();
    _t.dispose();
    super.dispose();
  }

  // Disimpan sendiri tidak lama setelah berhenti mengetik.
  void _ubah() {
    _berubah = true;
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 700), _simpan);
  }

  Future<void> _simpan() async {
    _tunda?.cancel();
    if (!_berubah) return;
    _berubah = false;
    await p.diri.simpanCurah(_tgl, _s, _t.text.trim());
  }

  String get _sudah {
    final h = DateTime.parse(_tgl);
    return [
      for (final w in Waktu.values)
        if (p.catatan.containsKey('$_tgl/${w.index}')) w.nama(h),
      for (final k in p.kebiasaan)
        if (p.semuaHasil[_tgl]?.containsKey(k.id) ?? false) k.nama,
      if (p.diri.sudahLatihan(h)) 'workout',
      for (final k in p.diri.kegiatanPada(h))
        if (k.selesai) k.nama,
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final h = DateTime.parse(_tgl);
    return PopScope(
      onPopInvokedWithResult: (_, _) => _simpan(),
      child: Halaman(
        p,
        'Curah pikiran',
        (context) => [
          Text(sebutHari(h, p.hariIni), style: isi(15, warna: Warna.teksRedup)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < 5; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == _s,
                    child: Material(
                      color: i == _s ? Warna.kuning : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          setState(() => _s = i);
                          _ubah();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            children: [
                              Wajah(i, ukuran: 32),
                              Text(namaSuasana[i], style: isi(13, tebal: 600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Text(_pertanyaan[_q], style: judul(20))),
              TextButton(
                onPressed: () => setState(() => _q = (_q + 1) % _pertanyaan.length),
                child: Text('Ganti', style: isi(15, tebal: 700)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _t,
            minLines: 8,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _ubah(),
            style: isi(17),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: 'Tulis apa saja, tidak perlu rapi.',
              hintStyle: isi(17, warna: Warna.teksRedup),
              contentPadding: const EdgeInsets.all(18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_sudah.isNotEmpty) Keterangan('Yang sudah kamu lakukan: $_sudah.'),
          const SizedBox(height: 14),
          TombolBesar(
            'Titip buat besok',
            utama: false,
            tap: () => bukaLembar<void>(
              context,
              'Titip buat besok',
              SatuIsian('Yang perlu dikerjakan', (s) async {
                await p.diri.tambahKegiatan(s, tambahHari(p.hariIni, 1), null);
                if (context.mounted) pesan(context, 'Masuk ke jadwal besok');
              }),
            ),
          ),
          const SizedBox(height: 8),
          TombolBesar(
            'Selesai',
            tap: () async {
              _berubah = true;
              await _simpan();
              if (!context.mounted) return;
              pesan(context, 'Sudah dikeluarkan. Selamat istirahat.');
              Navigator.pop(context);
            },
          ),
          if (_lama != null)
            TextButton(
              onPressed: () async {
                if (!await yakin(
                  context,
                  'Hapus tulisan ini?',
                  'Tulisan dan suasana hati di hari ini hilang.',
                  'Hapus',
                )) {
                  return;
                }
                _tunda?.cancel();
                _berubah = false;
                await p.diri.hapusCurah(_tgl);
                if (context.mounted) Navigator.pop(context);
              },
              child: Text('Hapus tulisan', style: isi(15, tebal: 700)),
            ),
        ],
      ),
    );
  }
}

class LayarCurah extends StatefulWidget {
  const LayarCurah(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarCurah> createState() => _LayarCurahState();
}

class _LayarCurahState extends State<LayarCurah> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);
  final _cari = TextEditingController();

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _tulis([String? t]) => buka(context, TulisCurah(p, tanggal: t));

  @override
  Widget build(BuildContext context) => Halaman(p, 'Tulisanku', (context) {
    final c = p.diri.curah;
    final q = _cari.text.trim().toLowerCase();
    final bulan = kunciBulan(_bulan);
    final d = c.values
        .where((x) => q.isEmpty ? x.tanggal.startsWith(bulan) : x.isi.toLowerCase().contains(q))
        .toList();
    final h = p.hariIni;
    final lalu = c[kunciTanggal(DateTime(h.year, h.month - 1, h.day))];
    return [
      TombolBesar(
        c.containsKey(kunciTanggal(h)) ? 'Lanjutkan tulisan hari ini' : 'Tulis hari ini',
        tap: _tulis,
      ),
      const SizedBox(height: 14),
      NavBulan(_bulan, h, (b) => setState(() => _bulan = b)),
      const SizedBox(height: 10),
      Kalender(
        _bulan,
        h,
        warna: (x) {
          final s = c[kunciTanggal(x)];
          return s == null ? (Colors.white, Warna.teks) : (warnaSuasana[s.suasana], Warna.teks);
        },
        isinya: (x) {
          final s = c[kunciTanggal(x)];
          return s == null ? null : Wajah(s.suasana);
        },
        tap: (x) => _tulis(kunciTanggal(x)),
      ),
      if (lalu != null && lalu.isi.isNotEmpty && q.isEmpty) ...[
        const SubJudul('Sebulan yang lalu'),
        Kotak(Text(lalu.isi, style: isi(16)), warna: warnaSuasana[lalu.suasana]),
      ],
      const SizedBox(height: 18),
      Isian(_cari, petunjuk: 'Cari tulisan', ubah: (_) => setState(() {})),
      const SizedBox(height: 12),
      if (d.isEmpty)
        Keterangan(q.isEmpty ? 'Belum ada tulisan di bulan ini.' : 'Tidak ketemu.')
      else
        Kartu([
          for (final x in d)
            BarisMenu(
              tanggalPanjang(DateTime.parse(x.tanggal)),
              x.isi.isEmpty
                  ? namaSuasana[x.suasana]
                  : x.isi.length > 90
                  ? '${x.isi.substring(0, 90)}…'
                  : x.isi,
              () => _tulis(x.tanggal),
            ),
        ]),
    ];
  });
}
