import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Warna {
  static const hijauTua = Color(0xFF0F3D33);
  static const hijau = Color(0xFF1B5C4A);
  static const hijauMuda = Color(0xFF9BD3BF);
  static const kuning = Color(0xFFFFC845);
  static const oranye = Color(0xFFF2805A);

  /// Latar layar.
  static const latar = Color(0xFFF8FAF6);

  /// Isi yang agak gelap di atas kartu putih.
  static const dasar = Color(0xFFF1F5F0);
  static const teks = Color(0xFF12332B);
  static const teksRedup = Color(0xFF4A655C);
  static const garis = Color(0xFFDFE8E1);

  /// Garis tipis di tepi tombol dan pilihan putih.
  static const tepi = Color(0x210F3D33);
  static const ubinKuning = Color(0xFFFFEFC2);
  static const ubinOranye = Color(0xFFFCE0D3);
  static const ubinHijau = Color(0xFFD6EEE5);
  static const ubinAbu = Color(0xFFE8EFEA);
  static const haidMuda = Color(0xFFF9DEE3);
  static const haid = Color(0xFFB8475F);
}

const garisTepi = BorderSide(color: Warna.tepi, width: 1.5);

const bayangan = [
  BoxShadow(color: Color(0x0D0F3D33), offset: Offset(0, 1), blurRadius: 2),
  BoxShadow(color: Color(0x120F3D33), offset: Offset(0, 6), blurRadius: 20),
];

/// Bayangan lembut di bawah kartu putih.
class Bayang extends StatelessWidget {
  const Bayang(this.anak, {super.key, this.lengkung = 22});
  final Widget anak;
  final double lengkung;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(lengkung), boxShadow: bayangan),
    child: anak,
  );
}

/// Kedua huruf ini font variabel, jadi tebalnya diatur lewat sumbu `wght`.
TextStyle judul(double ukuran, {Color? warna, int tebal = 700}) => TextStyle(
  fontFamily: 'Bricolage',
  fontSize: ukuran,
  height: 1.2,
  color: warna,
  fontVariations: [FontVariation('wght', tebal.toDouble())],
);

TextStyle isi(double ukuran, {Color? warna, int tebal = 400}) => TextStyle(
  fontFamily: 'Figtree',
  fontSize: ukuran,
  height: 1.35,
  color: warna,
  fontVariations: [FontVariation('wght', tebal.toDouble())],
);

ThemeData tema() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: Warna.hijauTua,
    primary: Warna.hijauTua,
    surface: Warna.latar,
    onSurface: Warna.teks,
  ),
  scaffoldBackgroundColor: Warna.latar,
  fontFamily: 'Figtree',
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: Warna.hijauTua,
    behavior: SnackBarBehavior.floating,
  ),
);

enum Bentuk { tambah, kurang, centang, kiri, kanan, silang, scan, lonceng }

/// Ikon garis tebal berujung bulat, sama seperti di rancangan.
class Ikon extends StatelessWidget {
  const Ikon(this.bentuk, {super.key, this.size, this.color});
  final Bentuk bentuk;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size ?? 20),
    painter: _Garis(bentuk, color ?? IconTheme.of(context).color ?? Warna.teks),
  );
}

class _Garis extends CustomPainter {
  const _Garis(this.bentuk, this.warna);
  final Bentuk bentuk;
  final Color warna;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 20);
    final kuas = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = bentuk == Bentuk.lonceng ? 1.7 : 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (bentuk == Bentuk.lonceng) {
      c
        ..drawPath(
          Path()
            ..moveTo(4, 14.5)
            ..lineTo(16, 14.5)
            ..lineTo(14.5, 12)
            ..lineTo(14.5, 8.5)
            ..arcToPoint(
              const Offset(5.5, 8.5),
              radius: const Radius.circular(4.5),
              clockwise: false,
            )
            ..lineTo(5.5, 12)
            ..close(),
          kuas,
        )
        ..drawLine(const Offset(8.5, 17), const Offset(11.5, 17), kuas);
      return;
    }
    final garis = switch (bentuk) {
      Bentuk.tambah => const [
        [Offset(10, 4.5), Offset(10, 15.5)],
        [Offset(4.5, 10), Offset(15.5, 10)],
      ],
      Bentuk.kurang => const [
        [Offset(4.5, 10), Offset(15.5, 10)],
      ],
      Bentuk.centang => const [
        [Offset(4.5, 10.5), Offset(8.5, 14.2), Offset(15.5, 6.2)],
      ],
      Bentuk.kiri => const [
        [Offset(12.5, 4), Offset(6.5, 10), Offset(12.5, 16)],
      ],
      Bentuk.kanan => const [
        [Offset(7.5, 4), Offset(13.5, 10), Offset(7.5, 16)],
      ],
      Bentuk.silang => const [
        [Offset(5, 5), Offset(15, 15)],
        [Offset(15, 5), Offset(5, 15)],
      ],
      Bentuk.scan => const [
        [Offset(3, 7), Offset(3, 3), Offset(7, 3)],
        [Offset(13, 3), Offset(17, 3), Offset(17, 7)],
        [Offset(17, 13), Offset(17, 17), Offset(13, 17)],
        [Offset(7, 17), Offset(3, 17), Offset(3, 13)],
        [Offset(6.5, 10), Offset(13.5, 10)],
      ],
      Bentuk.lonceng => const <List<Offset>>[],
    };
    for (final g in garis) {
      c.drawPath(Path()..addPolygon(g, false), kuas);
    }
  }

  @override
  bool shouldRepaint(_Garis l) => l.bentuk != bentuk || l.warna != warna;
}

class TombolBesar extends StatelessWidget {
  const TombolBesar(
    this.label, {
    super.key,
    this.tap,
    this.utama = true,
    this.tambah = false,
    this.gelap = false,
  });
  final String label;
  final VoidCallback? tap;
  final bool utama;

  /// Dengan tanda tambah di depan tulisannya.
  final bool tambah;

  /// Hijau tua, untuk di atas kartu kuning.
  final bool gelap;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: tap,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      backgroundColor: gelap
          ? Warna.hijauTua
          : utama
          ? Warna.kuning
          : Colors.white,
      foregroundColor: gelap ? Colors.white : Warna.teks,
      side: gelap || utama ? null : garisTepi,
      textStyle: isi(17, tebal: 700),
    ),
    child: tambah
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Ikon(Bentuk.tambah),
              const SizedBox(width: 8),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          )
        : Text(label, textAlign: TextAlign.center),
  );
}

class Pilihan extends StatelessWidget {
  const Pilihan(this.label, {super.key, required this.aktif, required this.tap});
  final String label;
  final bool aktif;
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: aktif,
    child: Material(
      color: aktif ? Warna.hijauTua : Colors.white,
      shape: StadiumBorder(side: aktif ? BorderSide.none : garisTepi),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: isi(15, tebal: 600, warna: aktif ? Colors.white : Warna.teks),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class Isian extends StatelessWidget {
  const Isian(
    this.kendali, {
    super.key,
    this.petunjuk = '',
    this.fokus = false,
    this.angka = false,
    this.selesai,
    this.ubah,
    this.panjang,
    this.awalan,
    this.format,
  });
  final TextEditingController kendali;
  final String petunjuk;
  final bool fokus, angka;
  final VoidCallback? selesai;
  final ValueChanged<String>? ubah;
  final int? panjang;
  final String? awalan;
  final List<TextInputFormatter>? format;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder tepi(Color w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: w, width: 2),
    );
    return TextField(
      controller: kendali,
      autofocus: fokus,
      maxLength: panjang ?? (angka ? 5 : 60),
      inputFormatters: format,
      keyboardType: angka ? TextInputType.number : null,
      textCapitalization: TextCapitalization.sentences,
      onSubmitted: (_) => selesai?.call(),
      onChanged: ubah,
      style: isi(18, tebal: 600),
      decoration: InputDecoration(
        counterText: '',
        filled: true,
        fillColor: Colors.white,
        // Supaya awalannya tetap terlihat sebelum diisi.
        floatingLabelBehavior: FloatingLabelBehavior.always,
        prefixText: awalan,
        prefixStyle: isi(18, tebal: 600),
        hintText: petunjuk,
        hintStyle: isi(18, warna: Warna.teksRedup),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        enabledBorder: tepi(const Color(0xFFC3D3C9)),
        focusedBorder: tepi(const Color(0xFF3A8A70)),
      ),
    );
  }
}
