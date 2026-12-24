// Dijalankan di emulator oleh tool/uji_rilis.sh: apakah pembaca nota tetap jalan
// setelah kode rilis diperkecil. Hasilnya dibaca dari logcat.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final r = PictureRecorder();
    final c = Canvas(r)..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    final t = ParagraphBuilder(ParagraphStyle(fontSize: 64))
      ..pushStyle(TextStyle(color: const Color(0xFF000000)))
      ..addText('BERAS 75.000\nTEH BOTOL 8.500\nTOTAL 83.500');
    c.drawParagraph(
      t.build()..layout(const ParagraphConstraints(width: 900)),
      const Offset(60, 60),
    );
    final g = await r.endRecording().toImage(1000, 500);
    final f = File('${Directory.systemTemp.path}/nota.png');
    await f.writeAsBytes((await g.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
    final b = TextRecognizer();
    final h = await b.processImage(InputImage.fromFilePath(f.path));
    await b.close();
    // ignore: avoid_print
    print('UJI_SCAN ${h.text.replaceAll('\n', ' | ')}');
  } catch (e) {
    // ignore: avoid_print
    print('UJI_SCAN GAGAL $e');
  }
}
