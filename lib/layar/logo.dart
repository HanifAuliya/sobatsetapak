import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Dua jejak: kamu dan sobatmu. Bentuknya sama dengan ikon aplikasi.
class LogoJejak extends StatelessWidget {
  const LogoJejak(this.ukuran, {super.key});
  final double ukuran;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo Sobat Setapak',
    child: CustomPaint(size: Size.square(ukuran), painter: _Logo()),
  );
}

class _Logo extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200);
    void jejak(double x, double y, double putar, double tumit, Color w) {
      final cat = Paint()..color = w;
      c
        ..save()
        ..translate(x, y)
        ..rotate(putar * pi / 180)
        ..drawOval(Rect.fromCenter(center: const Offset(0, -16), width: 46, height: 64), cat)
        ..drawOval(Rect.fromCenter(center: Offset(tumit, 36), width: 32, height: 30), cat)
        ..restore();
    }

    jejak(70, 122, -8, 2, Colors.white);
    jejak(131, 84, 8, -2, Warna.kuning);
  }

  @override
  bool shouldRepaint(_Logo l) => false;
}
