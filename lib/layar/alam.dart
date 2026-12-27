import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../tema.dart';

/// Langit di kartu utama ikut waktu.
enum Langit {
  pagi(
    [Color(0xFF1C5A5E), Color(0xFF3F8580), Color(0xFFF6C58E)],
    Color(0xFFF9D48A),
    [Color(0xFF3C8A74), Color(0xFF2A7560), Color(0xFF1F6350)],
    (70, 176, 22),
  ),
  siang(
    [Color(0xFF15604F), Color(0xFF2C8069), Color(0xFF9BD3BF)],
    Color(0xFFFFE08A),
    [Color(0xFF4F9E86), Color(0xFF2F7F68), Color(0xFF1F6350)],
    (196, 92, 20),
  ),
  sore(
    [Color(0xFF14463B), Color(0xFF7D6A48), Color(0xFFFFB45C)],
    Warna.kuning,
    [Color(0xFF3A6B52), Color(0xFF215F4C), Warna.hijau],
    (92, 184, 26),
  ),
  malam(
    [Color(0xFF0A2624), Warna.hijauTua, Color(0xFF1F5648)],
    Color(0xFFF4EFD8),
    [Color(0xFF1C4F43), Color(0xFF174539), Color(0xFF123C32)],
    (216, 84, 17),
  );

  const Langit(this.langit, this.cahaya, this.bukit, this.letak);
  final List<Color> langit, bukit;
  final Color cahaya;

  /// Letak dan jari-jari matahari atau bulannya.
  final (double, double, double) letak;

  static Langit pada(DateTime t, JadwalHari? j) {
    DateTime jam(int x) => DateTime(t.year, t.month, t.day, x);
    final subuh = j?.masuk[Waktu.subuh] ?? jam(5);
    final ashar = j?.masuk[Waktu.ashar] ?? jam(15);
    final maghrib = j?.masuk[Waktu.maghrib] ?? jam(18);
    if (t.isBefore(subuh) || !t.isBefore(maghrib)) return malam;
    if (t.isBefore(jam(10))) return pagi;
    return t.isBefore(ashar) ? siang : sore;
  }
}

/// Jejak kaki kecil, menghadap ke atas kalau [derajat] nol.
void gambarTapak(Canvas c, Offset o, double derajat, double skala, Color warna) {
  final cat = Paint()..color = warna;
  c
    ..save()
    ..translate(o.dx, o.dy)
    ..rotate(derajat * pi / 180)
    ..scale(skala)
    ..drawOval(Rect.fromCenter(center: const Offset(0, -4), width: 11, height: 16), cat)
    ..drawOval(Rect.fromCenter(center: const Offset(0, 9), width: 8, height: 8), cat)
    ..restore();
}

/// Bukit berlapis dengan bendera di puncak. Kalau [total] diisi, ada jalan dengan jejaknya.
class Pemandangan extends CustomPainter {
  const Pemandangan(this.langit, {this.selesai = 0, this.total = 0});
  final Langit langit;
  final int selesai, total;

  @override
  void paint(Canvas c, Size s) {
    final jalan = total > 0;
    // Bagian gambar yang harus terlihat: atas, tinggi.
    final (atas, tinggi) = jalan ? (40.0, 256.0) : (48.0, 196.0);
    final skala = max(s.width / 350, s.height / tinggi);
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..translate((s.width - 350 * skala) / 2, s.height - tinggi * skala)
      ..scale(skala)
      ..translate(0, -atas);
    const semua = Rect.fromLTRB(0, 40, 350, 296);
    c.drawRect(
      const Rect.fromLTRB(-400, -400, 750, 296),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: langit.langit,
          stops: const [0, 0.38, 0.72],
        ).createShader(semua),
    );
    if (langit == Langit.malam) {
      for (final (x, y, r) in const [
        (232.0, 62.0, 1.6),
        (318.0, 58.0, 2.0),
        (334.0, 96.0, 1.4),
        (206.0, 100.0, 1.4),
        (292.0, 120.0, 1.5),
        (188.0, 58.0, 1.2),
      ]) {
        c.drawCircle(Offset(x, y), r, Paint()..color = langit.cahaya);
      }
    }
    final (mx, my, mr) = langit.letak;
    c
      ..drawCircle(Offset(mx, my), mr * 1.9, Paint()..color = langit.cahaya.withValues(alpha: 0.22))
      ..drawCircle(Offset(mx, my), mr, Paint()..color = langit.cahaya)
      ..drawPath(
        Path()
          ..moveTo(0, 188)
          ..cubicTo(50, 160, 96, 176, 140, 164)
          ..cubicTo(184, 152, 230, 128, 290, 146)
          ..cubicTo(326, 157, 336, 160, 350, 150)
          ..lineTo(350, 296)
          ..lineTo(0, 296)
          ..close(),
        Paint()..color = langit.bukit[0],
      )
      ..drawPath(
        Path()
          ..moveTo(0, 214)
          ..cubicTo(80, 192, 170, 112, 265, 110)
          ..cubicTo(300, 110, 326, 132, 350, 148)
          ..lineTo(350, 296)
          ..lineTo(0, 296)
          ..close(),
        Paint()..color = langit.bukit[1],
      )
      ..drawPath(
        Path()
          ..moveTo(0, 250)
          ..cubicTo(60, 222, 130, 236, 190, 250)
          ..cubicTo(250, 264, 310, 222, 350, 226)
          ..lineTo(350, 296)
          ..lineTo(0, 296)
          ..close(),
        Paint()..color = langit.bukit[2],
      );
    final jalur = Path()
      ..moveTo(-10, 286)
      ..cubicTo(120, 282, 214, 268, 200, 236)
      ..cubicTo(186, 204, 112, 204, 150, 178)
      ..cubicTo(188, 152, 246, 160, 262, 112);
    if (jalan) {
      c.drawPath(
        jalur,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 24
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xE6E9D9A6),
      );
      for (final (x, y, r) in const [
        (306.0, 196.0, 8.0),
        (322.0, 204.0, 10.0),
        (338.0, 192.0, 9.0),
        (26.0, 190.0, 8.0),
        (42.0, 198.0, 6.0),
      ]) {
        c.drawPath(
          Path()
            ..moveTo(x, y)
            ..relativeLineTo(-r, r * 1.9)
            ..relativeLineTo(2 * r, 0)
            ..close(),
          Paint()..color = const Color(0xFF0D352C),
        );
      }
    }
    c
      ..drawLine(
        const Offset(264, 112),
        const Offset(264, 64),
        Paint()
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white,
      )
      ..drawPath(
        Path()
          ..moveTo(266, 64)
          ..lineTo(296, 74)
          ..lineTo(266, 85)
          ..close(),
        Paint()..color = jalan && selesai >= total ? Warna.kuning : Colors.white,
      );
    if (jalan) {
      final m = jalur.computeMetrics().first;
      // Tapak mengecil kalau kegiatannya banyak, supaya tidak bertumpuk.
      final kecil = min(1.0, 9 / total) * 0.9;
      for (var i = 0; i < total; i++) {
        final t = m.getTangentForOffset(34 + (m.length - 64) * i / max(1, total - 1))!;
        gambarTapak(
          c,
          t.position,
          atan2(t.vector.dy, t.vector.dx) * 180 / pi + 90,
          kecil,
          i < selesai ? Warna.hijauTua : const Color(0xFFC2AE74),
        );
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(Pemandangan l) =>
      l.langit != langit || l.selesai != selesai || l.total != total;
}

/// Dua lapis bukit samar di bawah kartu hijau tua.
class BukitKartu extends CustomPainter {
  const BukitKartu();

  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 350;
    c
      ..save()
      ..clipRect(Offset.zero & s)
      ..translate(0, s.height - 90 * k)
      ..scale(k)
      ..drawPath(
        Path()
          ..moveTo(0, 62)
          ..cubicTo(70, 30, 130, 20, 200, 44)
          ..cubicTo(270, 68, 310, 60, 350, 34)
          ..lineTo(350, 90)
          ..lineTo(0, 90)
          ..close(),
        Paint()..color = const Color(0xFF174F40),
      )
      ..drawPath(
        Path()
          ..moveTo(0, 84)
          ..cubicTo(90, 56, 170, 58, 240, 72)
          ..cubicTo(310, 86, 330, 74, 350, 62)
          ..lineTo(350, 90)
          ..lineTo(0, 90)
          ..close(),
        Paint()..color = Warna.hijau,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(BukitKartu l) => false;
}
