import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';

/// Penutup sebentar sebelum aplikasinya keluar. Ketuk untuk langsung keluar.
class LayarSampaiBesok extends StatefulWidget {
  const LayarSampaiBesok(this.p, {super.key});
  final Pengendali p;

  static Future<void> tampilkan(BuildContext context, Pengendali p) => Navigator.push(
    context,
    PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => LayarSampaiBesok(p),
      transitionsBuilder: (_, a, _, anak) => FadeTransition(opacity: a, child: anak),
    ),
  );

  @override
  State<LayarSampaiBesok> createState() => _LayarSampaiBesokState();
}

class _LayarSampaiBesokState extends State<LayarSampaiBesok> {
  late final Timer _tunggu = Timer(const Duration(milliseconds: 1900), _keluar);
  bool _sudah = false;

  @override
  void initState() {
    super.initState();
    _tunggu;
  }

  @override
  void dispose() {
    _tunggu.cancel();
    super.dispose();
  }

  void _keluar() {
    if (_sudah || !mounted) return;
    _sudah = true;
    _tunggu.cancel();
    final nav = Navigator.of(context);
    SystemNavigator.pop();
    // Kalau HP menahan aplikasinya tetap hidup, jangan sampai terbuka lagi di layar ini.
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) nav.pop();
    });
  }

  (String, String) get _tulisan {
    final p = widget.p, b = p.berikutnya, nama = (p.nama ?? '').trim();
    final siapa = nama.isEmpty ? '' : ', $nama';
    if (b == null) return ('Sampai nanti$siapa', 'Langkah kecil, hidup terarah.');
    final (w, at) = b;
    final besok = tanggalSaja(at) != p.hariIni;
    final nyala =
        p.alarmSholat &&
        (p.izin?.notif ?? false) &&
        (p.izin?.tepat ?? false) &&
        (p.atur[w] ?? const AturAlarm()).suara != Suara.mati;
    return (
      '${besok ? 'Sampai besok' : 'Sampai nanti'}$siapa',
      '${w.nama(at)} ${jam(at)}. ${nyala ? 'Alarmnya sudah nyala.' : 'Alarmnya belum nyala.'}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final (j, k) = _tulisan;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah) _keluar();
      },
      child: GestureDetector(
        onTap: _keluar,
        child: Scaffold(
          backgroundColor: Warna.hijauTua,
          body: CustomPaint(
            painter: const _Malam(),
            child: LayoutBuilder(
              builder: (_, b) => Container(
                height: b.maxHeight,
                padding: EdgeInsets.fromLTRB(28, b.maxHeight * 0.3, 28, 0),
                child: SizedBox(
                  width: double.infinity,
                  height: b.maxHeight * 0.2,
                  child: FittedBox(
                    alignment: Alignment.topLeft,
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: b.maxWidth - 56,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            j,
                            style: judul(
                              48,
                              tebal: 800,
                              warna: Colors.white,
                            ).copyWith(height: 1.05, letterSpacing: -1),
                          ),
                          const SizedBox(height: 12),
                          Text(k, style: isi(18, warna: const Color(0xFFCFE3DA))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Malam extends CustomPainter {
  const _Malam();

  @override
  void paint(Canvas c, Size s) {
    // Bulannya tetap bundar di layar yang lebih panjang.
    c.drawCircle(
      Offset(s.width * 290 / 390, s.height * 180 / 844),
      s.width * 44 / 390,
      Paint()..color = Warna.kuning,
    );
    c
      ..scale(s.width / 390, s.height / 844)
      ..drawPath(
        Path()
          ..moveTo(0, 560)
          ..cubicTo(90, 540, 150, 432, 250, 428)
          ..cubicTo(310, 426, 350, 470, 390, 492)
          ..lineTo(390, 844)
          ..lineTo(0, 844)
          ..close(),
        Paint()..color = Warna.hijau,
      )
      ..drawPath(
        Path()
          ..moveTo(60, 844)
          ..cubicTo(110, 780, 300, 740, 270, 670)
          ..cubicTo(250, 620, 160, 620, 176, 560)
          ..cubicTo(188, 514, 246, 500, 247, 430)
          ..lineTo(253, 430)
          ..cubicTo(258, 504, 212, 524, 208, 562)
          ..cubicTo(202, 614, 330, 606, 340, 672)
          ..cubicTo(352, 746, 220, 780, 190, 844)
          ..close(),
        Paint()..color = const Color(0xFF3A8A70),
      );
  }

  @override
  bool shouldRepaint(_Malam l) => false;
}
