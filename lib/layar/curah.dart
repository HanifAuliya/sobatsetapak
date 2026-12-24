import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catatan.dart';
import 'impian.dart';
import 'lembar.dart';
import 'umum.dart';

const pertanyaanCurah = [
  'Apa yang bikin berat hari ini?',
  'Apa yang kamu syukuri hari ini?',
  'Hari ini ngapain saja?',
  'Apa satu hal kecil yang berhasil hari ini?',
];

const warnaSuasana = [
  Warna.oranye, Color(0xFFF7B49C), Color(0xFFE3E9E4), Warna.hijauMuda, Warna.kuning, //
];

/// Versi lembutnya, untuk latar tulisan.
const latarSuasana = [
  Color(0xFFF9C6B1), Color(0xFFFBD9CB), Color(0xFFE3E9E4), Color(0xFFBFE3D6), Color(0xFFFFDE8F), //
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
          if (h != p.hariIni) ...[
            Text(sebutHari(h, p.hariIni), style: isi(15, warna: Warna.teksRedup)),
            const SizedBox(height: 12),
          ],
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
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pertanyaanCurah[_q], style: judul(20)),
                TextField(
                  controller: _t,
                  minLines: 11,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => _ubah(),
                  style: isi(17),
                  decoration: InputDecoration(
                    hintText: 'Tulis apa saja, tidak perlu rapi.',
                    hintStyle: isi(17, warna: Warna.teksRedup),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: InputBorder.none,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _q = (_q + 1) % pertanyaanCurah.length),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  child: Text('Ganti pertanyaan', style: isi(15, tebal: 700)),
                ),
              ],
            ),
          ),
          if (_sudah.isNotEmpty) Keterangan('Yang sudah kamu lakukan: $_sudah.'),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TombolBesar(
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
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TombolBesar(
                  'Selesai',
                  tap: () async {
                    _berubah = true;
                    await _simpan();
                    if (!context.mounted) return;
                    if (_lama == null) {
                      final semat = await showDialog<bool>(
                        context: context,
                        builder: (_) => const _Selesai(),
                      );
                      if (!context.mounted) return;
                      final c = p.diri.curah[_tgl];
                      if (semat == true && c != null) await sematkanCatatan(context, p, c);
                      if (!context.mounted) return;
                    }
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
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

  void _buka(String t) =>
      p.diri.curah.containsKey(t) ? buka<void>(context, BukaCatatan(p, t)) : _tulis(t);

  @override
  Widget build(BuildContext context) => Halaman(p, 'Tulisanku', (context) {
    final c = p.diri.curah;
    final q = _cari.text.trim().toLowerCase();
    final bulan = kunciBulan(_bulan);
    final d = c.values
        .where((x) => q.isEmpty ? x.tanggal.startsWith(bulan) : x.isi.toLowerCase().contains(q))
        .toList();
    final malam = c.keys.where((t) => t.startsWith(bulan)).length;
    final h = p.hariIni;
    final lalu = c[kunciTanggal(DateTime(h.year, h.month - 1, h.day))];
    final semat = p.diri.disematkan;
    return [
      if (semat.isNotEmpty && q.isEmpty) ...[
        const SubJudul('Tersemat di Hari ini'),
        for (final x in semat) ...[
          KartuCatatan(x, besar: true, tap: () => _buka(x.tanggal)),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
      ],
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
        tap: (x) => _buka(kunciTanggal(x)),
        kaki: malam == 0
            ? 'Ketuk tanggal untuk menulis di hari itu.'
            : '$malam malam menulis. Ketuk wajahnya untuk membuka catatan hari itu.',
      ),
      if (lalu != null && lalu.isi.isNotEmpty && q.isEmpty) ...[
        const SubJudul('Sebulan yang lalu'),
        KartuCatatan(lalu, tap: () => _buka(lalu.tanggal)),
      ],
      const SizedBox(height: 18),
      Isian(_cari, petunjuk: 'Cari kata di tulisanmu', ubah: (_) => setState(() {})),
      const SizedBox(height: 12),
      if (d.isEmpty)
        Keterangan(q.isEmpty ? 'Belum ada tulisan di bulan ini.' : 'Tidak ketemu.')
      else
        DuaKolom([for (final x in d) KartuCatatan(x, tap: () => _buka(x.tanggal))]),
    ];
  });
}

class _Selesai extends StatelessWidget {
  const _Selesai();

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Warna.dasar,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sudah dikeluarkan', style: judul(25)),
          const SizedBox(height: 12),
          Text(
            'Tulisanmu tersimpan di HP ini. Selamat istirahat.',
            style: isi(16, warna: Warna.teksRedup),
          ),
          const SizedBox(height: 20),
          TombolBesar('Tutup', tap: () => Navigator.pop(context)),
          const SizedBox(height: 8),
          TombolBesar(
            'Sematkan di Hari ini',
            utama: false,
            tap: () => Navigator.pop(context, true),
          ),
        ],
      ),
    ),
  );
}
