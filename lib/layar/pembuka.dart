import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'logo.dart';

/// Bukit dan jalan setapak, dengan nama aplikasi di atasnya. Dipakai layar muat dan pembuka.
class Pemandangan extends StatelessWidget {
  const Pemandangan({
    super.key,
    required this.bawah,
    this.masuk = kAlwaysCompleteAnimation,
    this.langkah = kAlwaysDismissedAnimation,
  });
  final List<Widget> bawah;

  /// Urutan munculnya, dari 0 (kosong) sampai 1 (lengkap).
  final Animation<double> masuk;

  /// Gelombang langkah yang berulang di jalan setapak.
  final Animation<double> langkah;

  double _di(double a, double b, [Curve lengkung = Curves.easeOutCubic]) =>
      Interval(a, b, curve: lengkung).transform(masuk.value);

  /// Naik sedikit sambil muncul.
  Widget _muncul(double a, double b, Widget anak) => AnimatedBuilder(
    animation: masuk,
    child: anak,
    builder: (_, anak) {
      final n = _di(a, b);
      return Opacity(
        opacity: n,
        child: Transform.translate(offset: Offset(0, 28 * (1 - n)), child: anak),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final besar = judul(
      68,
      tebal: 800,
      warna: Warna.teks,
    ).copyWith(height: 0.94, letterSpacing: -2);
    return Scaffold(
      backgroundColor: Warna.kuning,
      body: CustomPaint(
        painter: _Bukit(masuk, langkah),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 9,
                  child: FittedBox(
                    alignment: Alignment.topLeft,
                    fit: BoxFit.scaleDown,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedBuilder(
                          animation: masuk,
                          builder: (_, _) => Transform.scale(
                            scale: _di(0, 0.22, Curves.easeOutBack),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Warna.hijau,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: LogoJejak(76, kiri: _di(0.2, 0.34), kanan: _di(0.34, 0.48)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        _muncul(0.25, 0.5, Text('Sobat', style: besar)),
                        _muncul(0.35, 0.6, Text('Setapak', style: besar)),
                        const SizedBox(height: 20),
                        _muncul(
                          0.5,
                          0.75,
                          Text(
                            'Langkah kecil, hidup terarah.',
                            style: isi(20, tebal: 600, warna: Warna.teks),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Supaya judulnya tidak turun sampai ke bukit di layar pendek.
                const Spacer(flex: 11),
                ...bawah,
                const SizedBox(height: 14),
                _muncul(
                  0.55,
                  0.8,
                  Text(
                    'by hanifauliya',
                    textAlign: TextAlign.center,
                    style: isi(15, tebal: 600, warna: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Satu tapak di jalan: letak, arah, dan ukurannya yang mengecil ke arah puncak.
typedef _Tapak = ({Offset di, double arah, double ukuran});

class _Bukit extends CustomPainter {
  _Bukit(this.masuk, this.langkah) : super(repaint: Listenable.merge([masuk, langkah]));
  final Animation<double> masuk, langkah;

  static final List<_Tapak> _tapak = _susunTapak();

  /// Mengikuti garis tengah jalan, kiri dan kanan bergantian.
  static List<_Tapak> _susunTapak() {
    final garis =
        (Path()
              ..moveTo(150, 740)
              ..cubicTo(225, 725, 317, 706, 305, 641)
              ..cubicTo(290, 583, 181, 587, 192, 531)
              ..cubicTo(200, 489, 252, 472, 250, 390))
            .computeMetrics()
            .single;
    final hasil = <_Tapak>[];
    var jarak = 70.0;
    while (jarak < garis.length - 12) {
      final t = garis.getTangentForOffset(jarak)!;
      final ukuran = 1 - 0.78 * jarak / garis.length;
      final sisi = (hasil.length.isEven ? 6.5 : -6.5) * ukuran;
      final v = t.vector;
      hasil.add((
        di: t.position + Offset(-v.dy, v.dx) * sisi,
        arah: atan2(v.dy, v.dx) + pi / 2,
        ukuran: ukuran,
      ));
      jarak += 21 * ukuran;
    }
    return hasil;
  }

  @override
  void paint(Canvas c, Size s) {
    double di(double a, double b, [Curve lengkung = Curves.easeOutCubic]) =>
        Interval(a, b, curve: lengkung).transform(masuk.value);
    void isi(Path p, Color w) => c.drawPath(p, Paint()..color = w);

    c.scale(s.width / 390, s.height / 844);

    // Matahari terbit dari balik bukit.
    final terbit = di(0.3, 0.85);
    c.drawCircle(Offset(322, 500 - 96 * terbit), 44, Paint()..color = const Color(0xFFFFE7A8));

    c
      ..save()
      ..translate(0, 460 * (1 - di(0, 0.35)));
    isi(
      Path()
        ..moveTo(0, 520)
        ..cubicTo(90, 500, 150, 392, 250, 388)
        ..cubicTo(310, 386, 350, 430, 390, 452)
        ..lineTo(390, 844)
        ..lineTo(0, 844)
        ..close(),
      Warna.hijau,
    );
    c
      ..restore()
      ..save()
      ..translate(0, 240 * (1 - di(0.05, 0.4)));
    isi(
      Path()
        ..moveTo(0, 690)
        ..cubicTo(110, 640, 250, 660, 390, 610)
        ..lineTo(390, 844)
        ..lineTo(0, 844)
        ..close(),
      Warna.hijauTua,
    );
    c.restore();

    // Jalannya terbuka dari bawah ke puncak. Berhenti sebelum tepi bawah supaya
    // tulisan di sana tetap terbaca.
    c
      ..save()
      ..clipRect(Rect.fromLTRB(0, 742 - 354 * di(0.3, 0.75, Curves.easeInOut), 390, 742));
    isi(
      Path()
        ..moveTo(150, 740)
        ..cubicTo(210, 715, 285, 700, 270, 640)
        ..cubicTo(250, 590, 160, 590, 176, 530)
        ..cubicTo(188, 484, 246, 470, 247, 390)
        ..lineTo(253, 390)
        ..cubicTo(258, 474, 212, 494, 208, 532)
        ..cubicTo(202, 584, 330, 576, 340, 642)
        ..cubicTo(350, 712, 240, 735, 150, 740)
        ..close(),
      Warna.dasar,
    );
    c.restore();

    final sampai = di(0.4, 0.9, Curves.linear) * _tapak.length;
    for (final (i, t) in _tapak.indexed) {
      final tampak = (sampai - i).clamp(0.0, 1.0);
      if (tampak == 0) break;
      // Tapak yang sedang dilewati gelombang membesar sebentar.
      final jauh = (langkah.value * (_tapak.length + 6) - 3 - i).abs();
      final lompat = langkah.value == 0 ? 0.0 : max(0.0, 1 - jauh / 2.5);
      final cat = Paint()
        ..color = Color.lerp(
          Warna.hijauTua,
          const Color(0xFFE88A1A),
          lompat,
        )!.withValues(alpha: tampak);
      c
        ..save()
        ..translate(t.di.dx, t.di.dy)
        ..rotate(t.arah)
        ..scale(t.ukuran * (1 + 0.35 * lompat + 0.6 * (1 - tampak)))
        ..drawOval(Rect.fromCenter(center: const Offset(0, -3), width: 8, height: 12), cat)
        ..drawOval(Rect.fromCenter(center: const Offset(0, 7), width: 6, height: 6), cat)
        ..restore();
    }

    // Bendera berdiri begitu langkahnya sampai puncak.
    final tegak = di(0.86, 1, Curves.easeOutBack);
    if (tegak > 0) {
      c
        ..save()
        ..translate(250, 390)
        ..scale(1, tegak)
        ..drawRect(const Rect.fromLTWH(-1.25, -34, 2.5, 34), Paint()..color = Warna.hijauTua);
      isi(
        Path()
          ..moveTo(1, -34)
          ..lineTo(23, -27)
          ..lineTo(1, -19)
          ..close(),
        Colors.white,
      );
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Bukit l) => l.masuk != masuk || l.langkah != langkah;
}

/// Tampil setiap aplikasi dibuka, selama datanya dimuat.
class LayarMuat extends StatefulWidget {
  const LayarMuat(this.muat, {super.key});

  /// Selesai kalau datanya siap. Dipanggil lagi kalau gagal dan pengguna mencoba lagi.
  final Future<void> Function() muat;

  @override
  State<LayarMuat> createState() => _LayarMuatState();
}

class _LayarMuatState extends State<LayarMuat> with TickerProviderStateMixin {
  late final _masuk = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );
  late final _langkah = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  Object? _gagal;

  @override
  void initState() {
    super.initState();
    _masuk.addStatusListener((s) {
      if (s.isCompleted && _gagal == null && !_diam) _langkah.repeat();
    });
    _coba();
  }

  /// Pengguna mematikan animasi di pengaturan HP.
  bool get _diam => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_diam) {
      _masuk.value = 1;
      _langkah.reset();
    } else if (_masuk.isDismissed) {
      _masuk.forward();
    }
  }

  @override
  void dispose() {
    _masuk.dispose();
    _langkah.dispose();
    super.dispose();
  }

  Future<void> _coba() async {
    try {
      await widget.muat();
    } catch (e) {
      if (!mounted) return;
      _langkah.reset();
      setState(() => _gagal = e);
    }
  }

  @override
  Widget build(BuildContext context) => Pemandangan(
    masuk: _masuk,
    langkah: _langkah,
    bawah: _gagal == null
        ? const []
        : [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                'Datanya belum bisa dibuka. Catatanmu tidak dihapus.\n$_gagal',
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: isi(15, warna: Warna.teks),
              ),
            ),
            const SizedBox(height: 12),
            TombolBesar(
              'Coba lagi',
              tap: () {
                setState(() => _gagal = null);
                if (_masuk.isCompleted && !_diam) _langkah.repeat();
                _coba();
              },
            ),
          ],
  );
}
