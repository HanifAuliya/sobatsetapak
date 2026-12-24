import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Warna {
  static const hijauTua = Color(0xFF0F3D33);
  static const hijau = Color(0xFF1B5C4A);
  static const hijauMuda = Color(0xFF9BD3BF);
  static const kuning = Color(0xFFFFC845);
  static const oranye = Color(0xFFF2805A);
  static const dasar = Color(0xFFF1F5F0);
  static const teks = Color(0xFF12332B);
  static const teksRedup = Color(0xFF4A655C);
  static const garis = Color(0xFFDFE8E1);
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
    surface: Warna.dasar,
    onSurface: Warna.teks,
  ),
  scaffoldBackgroundColor: Warna.dasar,
  fontFamily: 'Figtree',
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: Warna.hijauTua,
    behavior: SnackBarBehavior.floating,
  ),
);

class TombolBesar extends StatelessWidget {
  const TombolBesar(this.label, {super.key, this.tap, this.utama = true});
  final String label;
  final VoidCallback? tap;
  final bool utama;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: tap,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      backgroundColor: utama ? Warna.kuning : Colors.white,
      foregroundColor: Warna.teks,
      textStyle: isi(17, tebal: 700),
    ),
    child: Text(label, textAlign: TextAlign.center),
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
      shape: const StadiumBorder(),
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
