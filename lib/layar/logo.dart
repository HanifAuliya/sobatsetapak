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
    child: CustomPaint(size: Size.square(ukuran), painter: const _Logo()),
  );
}

class _Logo extends CustomPainter {
  const _Logo();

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

/// Satu jejak kaki kecil.
class Tapak extends StatelessWidget {
  const Tapak(this.warna, {super.key, this.ukuran = 28});
  final Color warna;
  final double ukuran;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(ukuran * 0.7, ukuran), painter: _Tapak(warna));
}

class _Tapak extends CustomPainter {
  _Tapak(this.warna);
  final Color warna;

  @override
  void paint(Canvas c, Size s) {
    final cat = Paint()..color = warna;
    c
      ..translate(s.width / 2, s.height * 0.45)
      ..scale(s.height / 108)
      ..rotate(-0.14)
      ..drawOval(Rect.fromCenter(center: const Offset(0, -16), width: 46, height: 64), cat)
      ..drawOval(Rect.fromCenter(center: const Offset(2, 36), width: 32, height: 30), cat);
  }

  @override
  bool shouldRepaint(_Tapak l) => l.warna != warna;
}
