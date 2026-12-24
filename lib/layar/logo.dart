import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Dua jejak: kamu dan sobatmu. Bentuknya sama dengan ikon aplikasi.
class LogoJejak extends StatelessWidget {
  const LogoJejak(this.ukuran, {super.key, this.kiri = 1, this.kanan = 1});
  final double ukuran;

  /// Seberapa jauh tiap jejak sudah menapak, dari 0 sampai 1.
  final double kiri, kanan;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo Sobat Setapak',
    child: CustomPaint(size: Size.square(ukuran), painter: _Logo(kiri, kanan)),
  );
}

class _Logo extends CustomPainter {
  _Logo(this.kiri, this.kanan);
  final double kiri, kanan;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200);
    void jejak(double x, double y, double putar, double tumit, Color w, double tapak) {
      if (tapak == 0) return;
      final cat = Paint()..color = w.withValues(alpha: tapak);
      c
        ..save()
        ..translate(x, y)
        ..rotate(putar * pi / 180)
        ..scale(1.7 - 0.7 * tapak)
        ..drawOval(Rect.fromCenter(center: const Offset(0, -16), width: 46, height: 64), cat)
        ..drawOval(Rect.fromCenter(center: Offset(tumit, 36), width: 32, height: 30), cat)
        ..restore();
    }

    jejak(70, 122, -8, 2, Colors.white, kiri);
    jejak(131, 84, 8, -2, Warna.kuning, kanan);
  }

  @override
  bool shouldRepaint(_Logo l) => l.kiri != kiri || l.kanan != kanan;
}
