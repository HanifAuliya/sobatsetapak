import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';
import 'logo.dart';

enum GayaTombol { utama, biasa, bahaya }

/// Kartu di tengah layar. Null kalau ditutup lewat ketukan di luar kartunya.
Future<T?> popup<T>(
  BuildContext context,
  String judulnya,
  String ket, {
  Widget? atas,
  required List<(String, T, GayaTombol)> tombol,
}) => showDialog<T>(
  context: context,
  barrierColor: const Color(0xA8081C17),
  builder: (c) => Dialog(
    insetPadding: const EdgeInsets.all(24),
    backgroundColor: Warna.dasar,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (atas != null) ...[atas, const SizedBox(height: 14)],
          Text(judulnya, style: judul(25)),
          if (ket.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(ket, style: isi(16, warna: Warna.teksRedup)),
          ],
          const SizedBox(height: 14),
          for (final (label, nilai, gaya) in tombol)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: gaya == GayaTombol.bahaya
                  ? FilledButton(
                      onPressed: () => Navigator.pop(c, nilai),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: const Color(0xFFA63A17),
                        foregroundColor: Colors.white,
                        textStyle: isi(17, tebal: 700),
                      ),
                      child: Text(label, textAlign: TextAlign.center),
                    )
                  : TombolBesar(
                      label,
                      utama: gaya == GayaTombol.utama,
                      tap: () => Navigator.pop(c, nilai),
                    ),
            ),
        ],
      ),
    ),
  ),
);

/// Bukit dengan jejak kuning sampai ke benderanya.
class GambarPuncak extends StatelessWidget {
  const GambarPuncak({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: const AspectRatio(
      aspectRatio: 298 / 150,
      child: ColoredBox(
        color: Warna.hijauTua,
        child: CustomPaint(painter: _SampaiPuncak()),
      ),
    ),
  );
}

class _SampaiPuncak extends CustomPainter {
  const _SampaiPuncak();

  @override
  void paint(Canvas c, Size s) {
    c
      ..scale(s.width / 298)
      ..drawPath(
        Path()
          ..moveTo(0, 150)
          ..cubicTo(60, 130, 100, 58, 150, 56)
          ..cubicTo(200, 56, 240, 118, 298, 134)
          ..lineTo(298, 150)
          ..close(),
        Paint()..color = Warna.hijau,
      )
      ..drawLine(
        const Offset(150, 60),
        const Offset(150, 20),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    final kuning = Paint()..color = Warna.kuning;
    c.drawPath(
      Path()
        ..moveTo(152, 20)
        ..lineTo(186, 31)
        ..lineTo(152, 42)
        ..close(),
      kuning,
    );
    for (final (x, y, putar) in const [
      (34.0, 142.0, 66),
      (52.0, 136.0, 60),
      (70.0, 122.0, 50),
      (84.0, 106.0, 42),
      (98.0, 92.0, 42),
      (112.0, 78.0, 44),
      (126.0, 68.0, 55),
      (139.0, 64.0, 70),
    ]) {
      c
        ..save()
        ..translate(x, y)
        ..rotate(putar * pi / 180)
        ..drawOval(Rect.fromCenter(center: const Offset(0, -4), width: 10, height: 15), kuning)
        ..drawOval(Rect.fromCenter(center: const Offset(0, 8), width: 7.2, height: 7.2), kuning)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_SampaiPuncak l) => false;
}

/// Jejak kuning besar dengan tulisan di sampingnya.
class SatuTapak extends StatelessWidget {
  const SatuTapak({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Tapak(Warna.kuning, ukuran: 66),
      const SizedBox(width: 14),
      Expanded(
        child: Text('Satu tapak menyala', style: judul(22, warna: Warna.hijauTua)),
      ),
    ],
  );
}
