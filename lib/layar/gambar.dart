import 'package:material_ui/material_ui.dart';
import 'package:path_parsing/path_parsing.dart';

import '../tema.dart';

/// Gambar garis tipis 20 x 20, ditulis sebagai jalur SVG dari rancangan.
enum Gambar {
  makan('M6 3 V17 M3.8 3 V6.5 Q3.8 8.7 6 8.7 Q8.2 8.7 8.2 6.5 V3 M14 17 V3 Q11 5 11 10.5 H14'),
  kopi(
    'M4 7 H13 V12 Q13 16 8.5 16 Q4 16 4 12 Z M13 8.3 H14.3 Q16.5 8.3 16.5 10.3 Q16.5 12.3 13 12.3 M7 4.5 V3 M10 4.5 V3',
  ),
  mobil('M3 13.5 V10 L5 5.5 H15 L17 10 V13.5 Z M3 10 H17 M6 13.5 V15.5 M14 13.5 V15.5'),
  tas('M5 7 H15 L16 17 H4 Z M7.5 7 V6 Q7.5 3 10 3 Q12.5 3 12.5 6 V7'),
  hati('M10 16.5 L4 10.5 Q2.3 7.2 4.8 5 Q8 3.4 10 6.5 Q12 3.4 15.2 5 Q17.7 7.2 16 10.5 Z'),
  kal('M4 5 H16 V16.5 H4 Z M4 9 H16 M7.5 3 V6 M12.5 3 V6'),
  dua(
    'M7 9 A2.5 2.5 0 1 0 7 4 A2.5 2.5 0 1 0 7 9 M2.5 16 Q2.5 11.5 7 11.5 Q11.5 11.5 11.5 16 M12.7 9 A2.3 2.3 0 1 0 12.3 4.6 M14 11.7 Q17.5 12.2 17.5 16',
  ),
  daftar('M5 3.5 H15 V16.5 H5 Z M8 7.5 H12.2 M8 10.5 H12.2 M8 13.5 H10.5'),
  bendera('M5 17 V3.5 M5 4 L15.5 7.2 L5 10.6'),
  dompet('M3.5 6 H16 V16 H3.5 Z M3.5 6 L12.5 3.3 V6 M12.5 11 H16'),
  koin('M10 16.8 A6.8 6.8 0 1 0 10 3.2 A6.8 6.8 0 1 0 10 16.8 M10 7 V13'),
  bulan('M15.8 12 A6.6 6.6 0 1 1 9 3.6 A5.2 5.2 0 0 0 15.8 12 Z'),
  grafik('M4.5 16.5 V10.5 M10 16.5 V4 M15.5 16.5 V8'),
  ulang('M15.6 8 A6 6 0 1 0 16 11.5 M16 4 V8 H12'),
  lokasi(
    'M10 17 Q4.5 11.5 4.5 8 A5.5 5.5 0 0 1 15.5 8 Q15.5 11.5 10 17 M10 9.8 A1.8 1.8 0 1 0 10 6.2 A1.8 1.8 0 1 0 10 9.8',
  ),
  bel('M4 14.5 H16 L14.5 12 V8.5 A4.5 4.5 0 0 0 5.5 8.5 V12 Z M8.5 17 H11.5'),
  kunci('M5 9 H15 V16.5 H5 Z M7 9 V6.5 A3 3 0 0 1 13 6.5 V9'),
  buku('M10 5.5 Q7 3.5 3.5 4.5 V15 Q7 14 10 16 Q13 14 16.5 15 V4.5 Q13 3.5 10 5.5 V16'),
  barbel('M5 6 V14 M15 6 V14 M2.5 8 V12 M17.5 8 V12 M5 10 H15'),
  pena('M4 16 L5 12.4 L13.4 4 L16 6.6 L7.6 15 Z'),
  tambah('M10 4.5 V15.5 M4.5 10 H15.5'),
  bagi('M9 4 A6.5 6.5 0 1 0 16 11 H9 Z M12 3.5 A5 5 0 0 1 16.5 8 H12 Z'),
  unduh('M10 3.5 V12 M6.5 9 L10 12.5 L13.5 9 M4 16.5 H16'),
  sampah('M4.5 6 H15.5 M8 6 V4 H12 V6 M6 6 L6.8 16.5 H13.2 L14 6'),
  tetes('M10 3 Q15 9 15 12 A5 5 0 0 1 5 12 Q5 9 10 3 Z'),
  masuk('M15 5 L5.5 14.5 M5.5 7.5 V14.5 H12.5'),
  film('M3.5 5 H16.5 V15 H3.5 Z M8.3 7.8 L12.3 10 L8.3 12.2 Z'),
  matahari(
    'M10 13.4 A3.4 3.4 0 1 0 10 6.6 A3.4 3.4 0 1 0 10 13.4 M10 2.5 V3.6 M10 16.4 V17.5 M2.5 10 H3.6 M16.4 10 H17.5 M4.7 4.7 L5.5 5.5 M14.5 14.5 L15.3 15.3 M4.7 15.3 L5.5 14.5 M14.5 5.5 L15.3 4.7',
  ),
  masjid(
    'M4 16.8 V11 H16 V16.8 Z M5.2 11 Q4.8 7.2 10 4.6 Q15.2 7.2 14.8 11 M10 4.6 V2.8 M8.4 16.8 V14.6 Q10 12.6 11.6 14.6 V16.8',
  ),
  orang('M10 9.2 A3 3 0 1 0 10 3.2 A3 3 0 1 0 10 9.2 M4 16.8 Q4 11.8 10 11.8 Q16 11.8 16 16.8'),
  gunung('M2.5 16.5 L8.2 8 L11.2 12 L13 10 L17.5 16.5 Z M8.2 8 V3 L11.6 4.4 L8.2 5.8');

  const Gambar(this.jalur);
  final String jalur;
}

class _KeJalur extends PathProxy {
  final p = Path();
  @override
  void moveTo(double x, double y) => p.moveTo(x, y);
  @override
  void lineTo(double x, double y) => p.lineTo(x, y);
  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) =>
      p.cubicTo(x1, y1, x2, y2, x3, y3);
  @override
  void close() => p.close();
}

final _simpanan = <Gambar, Path>{};

Path jalurSvg(String s) {
  final j = _KeJalur();
  writeSvgPathDataToPath(s, j);
  return j.p;
}

class Garisan extends StatelessWidget {
  const Garisan(this.gambar, {super.key, this.ukuran = 20, this.warna});
  final Gambar gambar;
  final double ukuran;
  final Color? warna;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(ukuran),
    painter: _Pena(gambar, warna ?? DefaultTextStyle.of(context).style.color ?? Warna.teks),
  );
}

class _Pena extends CustomPainter {
  const _Pena(this.gambar, this.warna);
  final Gambar gambar;
  final Color warna;

  @override
  void paint(Canvas c, Size s) => c
    ..scale(s.width / 20)
    ..drawPath(
      _simpanan[gambar] ??= jalurSvg(gambar.jalur),
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

  @override
  bool shouldRepaint(_Pena l) => l.gambar != gambar || l.warna != warna;
}

/// Gambar di atas kotak kecil berwarna, di depan nama menu.
class UbinGambar extends StatelessWidget {
  const UbinGambar(this.gambar, this.latar, {super.key, this.ukuran = 40, this.warna});
  final Gambar gambar;
  final Color latar;
  final double ukuran;
  final Color? warna;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: ukuran,
      height: ukuran,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: latar, borderRadius: BorderRadius.circular(ukuran * 0.35)),
      child: Garisan(
        gambar,
        ukuran: ukuran > 50
            ? ukuran / 2
            : ukuran > 34
            ? 20
            : 18,
        warna: warna ?? Warna.teks,
      ),
    ),
  );
}

/// Gambar dan warna kotaknya.
typedef Lambang = (Gambar, Color);

const _kategori = <String, Lambang>{
  'Makan': (Gambar.makan, Warna.ubinOranye),
  'Jajan': (Gambar.kopi, Warna.ubinKuning),
  'Transportasi': (Gambar.mobil, Warna.ubinHijau),
  'Belanja': (Gambar.tas, Warna.ubinKuning),
  'Hiburan': (Gambar.film, Warna.ubinAbu),
  'Sedekah': (Gambar.hati, Warna.ubinOranye),
  'Zakat': (Gambar.koin, Warna.ubinKuning),
  'Tabungan': (Gambar.bendera, Warna.ubinKuning),
  'Gaji': (Gambar.koin, Warna.ubinKuning),
};

Lambang lambangKategori(String k, {bool masuk = false, bool talangan = false}) => talangan
    ? (Gambar.dua, Warna.ubinHijau)
    : _kategori[k] ?? (masuk ? (Gambar.masuk, Warna.ubinHijau) : (Gambar.daftar, Warna.ubinAbu));
