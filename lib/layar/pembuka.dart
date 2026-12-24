import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'logo.dart';

/// Bukit dan jalan setapak, dengan nama aplikasi di atasnya. Dipakai layar muat dan pembuka.
class Pemandangan extends StatelessWidget {
  const Pemandangan({super.key, required this.bawah});
  final List<Widget> bawah;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Warna.kuning,
    body: CustomPaint(
      painter: _Bukit(),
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
                      Container(
                        decoration: BoxDecoration(
                          color: Warna.hijau,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const LogoJejak(76),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Sobat\nSetapak',
                        style: judul(
                          68,
                          tebal: 800,
                          warna: Warna.teks,
                        ).copyWith(height: 0.94, letterSpacing: -2),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Langkah kecil, hidup terarah.',
                        style: isi(20, tebal: 600, warna: Warna.teks),
                      ),
                    ],
                  ),
                ),
              ),
              // Supaya judulnya tidak turun sampai ke bukit di layar pendek.
              const Spacer(flex: 11),
              ...bawah,
              const SizedBox(height: 14),
              Text(
                'by hanifauliya',
                textAlign: TextAlign.center,
                style: isi(15, tebal: 600, warna: Colors.white),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Bukit extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 390, s.height / 844);
    void isi(Path p, Color w) => c.drawPath(p, Paint()..color = w);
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
    isi(
      Path()
        ..moveTo(0, 690)
        ..cubicTo(110, 640, 250, 660, 390, 610)
        ..lineTo(390, 844)
        ..lineTo(0, 844)
        ..close(),
      Warna.hijauTua,
    );
    // Jalannya berhenti sebelum tepi bawah supaya tulisan di sana tetap terbaca.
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
  }

  @override
  bool shouldRepaint(_Bukit l) => false;
}

/// Tampil setiap aplikasi dibuka, selama datanya dimuat.
class LayarMuat extends StatefulWidget {
  const LayarMuat(this.muat, {super.key});

  /// Selesai kalau datanya siap. Dipanggil lagi kalau gagal dan pengguna mencoba lagi.
  final Future<void> Function() muat;

  @override
  State<LayarMuat> createState() => _LayarMuatState();
}

class _LayarMuatState extends State<LayarMuat> with SingleTickerProviderStateMixin {
  late final _gerak = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
    ..repeat();
  Object? _gagal;

  @override
  void initState() {
    super.initState();
    _coba();
  }

  @override
  void dispose() {
    _gerak.dispose();
    super.dispose();
  }

  Future<void> _coba() async {
    try {
      await widget.muat();
    } catch (e) {
      if (mounted) setState(() => _gagal = e);
    }
  }

  @override
  Widget build(BuildContext context) => Pemandangan(
    bawah: _gagal == null
        ? [
            AnimatedBuilder(
              animation: _gerak,
              builder: (_, _) => CustomPaint(
                size: const Size.fromHeight(32),
                painter: _Langkah((_gerak.value * 5).floor()),
              ),
            ),
          ]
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
                _coba();
              },
            ),
          ],
  );
}

/// Empat tapak yang menyala satu per satu.
class _Langkah extends CustomPainter {
  _Langkah(this.menyala);
  final int menyala;

  @override
  void paint(Canvas c, Size s) {
    for (var i = 0; i < 4; i++) {
      final cat = Paint()..color = i < menyala ? Warna.kuning : Warna.hijau;
      c
        ..save()
        ..translate(s.width / 2 + (i - 1.5) * 28, s.height / 2 + (i.isEven ? 5 : -5))
        ..rotate(pi / 2)
        ..drawOval(Rect.fromCenter(center: const Offset(0, -4), width: 11, height: 16), cat)
        ..drawOval(Rect.fromCenter(center: const Offset(0, 9), width: 8, height: 8), cat)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Langkah l) => l.menyala != menyala;
}
