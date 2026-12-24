import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/kebiasaan.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';

const namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const namaHari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String tanggalPendek(DateTime t) => '${t.day} ${namaBulan[t.month - 1]}';
String tanggalPanjang(DateTime t) => '${namaHari[t.weekday - 1]}, ${tanggalPendek(t)}';

/// "Hari ini", "Kemarin", atau tanggalnya.
String sebutHari(DateTime t, DateTime hariIni) {
  final n = (hariIni.difference(DateTime(t.year, t.month, t.day)).inHours / 24).round();
  return switch (n) {
    0 => 'Hari ini',
    1 => 'Kemarin',
    -1 => 'Besok',
    _ => tanggalPanjang(t),
  };
}

Future<T?> buka<T>(BuildContext c, Widget layar) =>
    Navigator.push<T>(c, MaterialPageRoute<T>(builder: (_) => layar));

void pesan(BuildContext c, String s, {VoidCallback? urungkan}) => ScaffoldMessenger.of(c)
  ..clearSnackBars()
  ..showSnackBar(
    SnackBar(
      content: Text(s, style: isi(15, warna: Colors.white)),
      persist: false,
      action: urungkan == null
          ? null
          : SnackBarAction(label: 'Urungkan', textColor: Warna.kuning, onPressed: urungkan),
    ),
  );

Future<bool> yakin(BuildContext c, String judulnya, String ket, String label) async =>
    await showDialog<bool>(
      context: c,
      builder: (c) => AlertDialog(
        backgroundColor: Warna.dasar,
        title: Text(judulnya, style: judul(22)),
        content: Text(ket, style: isi(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Batal', style: isi(16, tebal: 700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(label, style: isi(16, tebal: 700, warna: const Color(0xFFB3401B))),
          ),
        ],
      ),
    ) ??
    false;

class Kepala extends StatelessWidget {
  const Kepala(this.teks, {super.key, this.kanan});
  final String teks;
  final Widget? kanan;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filled(
        tooltip: 'Kembali',
        onPressed: () => Navigator.maybePop(context),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Warna.teks,
          minimumSize: const Size(44, 44),
        ),
        icon: const Icon(Icons.chevron_left),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(teks, style: judul(26))),
      ?kanan,
    ],
  );
}

/// Layar dengan tombol kembali yang ikut berubah saat datanya berubah.
class Halaman extends StatelessWidget {
  const Halaman(this.p, this.judulnya, this.isinya, {super.key, this.kanan});
  final Pengendali p;
  final String judulnya;
  final List<Widget> Function(BuildContext) isinya;
  final Widget? kanan;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: p,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Kepala(judulnya, kanan: kanan),
              const SizedBox(height: 18),
              ...isinya(context),
            ],
          ),
        ),
      ),
    ),
  );
}

class SubJudul extends StatelessWidget {
  const SubJudul(this.teks, {super.key, this.aksi, this.tap});
  final String teks;
  final String? aksi;
  final VoidCallback? tap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(teks, style: isi(17, tebal: 700))),
        if (aksi != null)
          TextButton(
            onPressed: tap,
            child: Text(aksi!, style: isi(15, tebal: 700)),
          ),
      ],
    ),
  );
}

class KartuHijau extends StatelessWidget {
  const KartuHijau({super.key, required this.atas, required this.besar, this.bawah, this.isinya});
  final String atas, besar;
  final String? bawah;
  final Widget? isinya;

  static const redup = Color(0xFFCFE3DA);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: Warna.hijauTua, borderRadius: BorderRadius.circular(28)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(atas, style: isi(15, warna: redup)),
        Text(besar, style: judul(34, tebal: 800, warna: Colors.white)),
        if (bawah != null) ...[
          const SizedBox(height: 4),
          Text(bawah!, style: isi(15, warna: redup)),
        ],
        if (isinya != null) ...[const SizedBox(height: 14), isinya!],
      ],
    ),
  );
}

/// Kartu putih untuk isi yang bukan daftar.
class Kotak extends StatelessWidget {
  const Kotak(this.anak, {super.key, this.warna = Colors.white});
  final Widget anak;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(22)),
    child: anak,
  );
}

class Batang extends StatelessWidget {
  const Batang(this.nilai, this.warna, {super.key, this.dasar = Warna.garis});
  final double nilai;
  final Color warna, dasar;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: LinearProgressIndicator(
      value: nilai.isFinite ? nilai.clamp(0, 1).toDouble() : 0,
      minHeight: 10,
      color: warna,
      backgroundColor: dasar,
    ),
  );
}

/// Nama di kiri, nilai di kanan.
class BarisNilai extends StatelessWidget {
  const BarisNilai(this.nama, this.nilai, {super.key, this.ket = '', this.tap, this.kanan});
  final String nama, nilai, ket;
  final VoidCallback? tap;
  final Widget? kanan;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: tap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(nama, style: isi(16, tebal: 700)),
                  if (ket.isNotEmpty) Text(ket, style: isi(14, warna: Warna.teksRedup)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(nilai, style: isi(16, tebal: 700)),
            if (kanan != null) ...[const SizedBox(width: 10), kanan!],
          ],
        ),
      ),
    ),
  );
}

class BarisCentang extends StatelessWidget {
  const BarisCentang(this.nama, this.aktif, this.tap, {super.key, this.ket = '', this.kanan});
  final String nama, ket;
  final bool aktif;
  final VoidCallback? tap;
  final String? kanan;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: aktif,
    child: InkWell(
      onTap: tap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: aktif ? Warna.kuning : null,
                borderRadius: BorderRadius.circular(10),
                border: aktif ? null : Border.all(color: const Color(0xFF6E8A80), width: 2),
              ),
              child: aktif ? const Icon(Icons.check, size: 20, color: Warna.teks) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama, style: isi(16, tebal: 700)),
                    if (ket.isNotEmpty) Text(ket, style: isi(14, warna: Warna.teksRedup)),
                  ],
                ),
              ),
            ),
            if (kanan != null) ...[
              const SizedBox(width: 8),
              Text(kanan!, style: isi(16, tebal: 700)),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Angka dengan tombol kurang dan tambah. Tombol yang null tidak bisa ditekan.
class BarisAtur extends StatelessWidget {
  const BarisAtur(this.nama, this.nilai, {super.key, this.ket = '', this.kurang, this.tambah});
  final String nama, nilai, ket;
  final VoidCallback? kurang, tambah;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 66),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: isi(16, tebal: 700)),
                if (ket.isNotEmpty) Text(ket, style: isi(14, warna: Warna.teksRedup)),
              ],
            ),
          ),
        ),
        _tombol('Kurangi $nama', Icons.remove, kurang),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 54),
          child: Text(nilai, textAlign: TextAlign.center, style: isi(16, tebal: 700)),
        ),
        _tombol('Tambah $nama', Icons.add, tambah),
      ],
    ),
  );

  Widget _tombol(String n, IconData i, VoidCallback? tap) => IconButton.filled(
    tooltip: n,
    onPressed: tap,
    style: IconButton.styleFrom(backgroundColor: Warna.dasar, foregroundColor: Warna.teks),
    icon: Icon(i),
  );
}

class Pilihanku<T> extends StatelessWidget {
  const Pilihanku(this.isinya, this.nama, {super.key, required this.aktif, required this.tap});
  final Iterable<T> isinya;
  final String Function(T) nama;
  final bool Function(T) aktif;
  final ValueChanged<T> tap;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [for (final x in isinya) Pilihan(nama(x), aktif: aktif(x), tap: () => tap(x))],
  );
}

/// Judul kecil di atas isian.
class Bagian extends StatelessWidget {
  const Bagian(this.teks, this.anak, {super.key});
  final String teks;
  final Widget anak;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(teks, style: isi(15, tebal: 700)),
        const SizedBox(height: 8),
        anak,
      ],
    ),
  );
}

class _TitikRibuan extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue lama, TextEditingValue baru) {
    var a = baru.text.replaceAll(RegExp(r'\D'), '');
    if (a.length > 11) return lama;
    a = a.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final t = a.isEmpty ? '' : rupiah(int.parse(a)).substring(2);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class Nominal extends TextEditingController {
  Nominal([int n = 0]) : super(text: n == 0 ? '' : rupiah(n).substring(2));
  int get nilai => int.tryParse(text.replaceAll('.', '')) ?? 0;
  set nilai(int n) => text = n == 0 ? '' : rupiah(n).substring(2);
}

class IsianUang extends StatelessWidget {
  const IsianUang(this.kendali, {super.key, this.ubah, this.fokus = false, this.petunjuk = '0'});
  final Nominal kendali;
  final VoidCallback? ubah;
  final bool fokus;
  final String petunjuk;

  @override
  Widget build(BuildContext context) => Isian(
    kendali,
    petunjuk: petunjuk,
    fokus: fokus,
    angka: true,
    panjang: 15,
    awalan: 'Rp',
    format: [_TitikRibuan()],
    ubah: (_) => ubah?.call(),
  );
}

class NavBulan extends StatelessWidget {
  const NavBulan(this.bulan, this.hariIni, this.geser, {super.key});
  final DateTime bulan, hariIni;
  final ValueChanged<DateTime> geser;

  @override
  Widget build(BuildContext context) {
    final terakhir = bulan.year == hariIni.year && bulan.month == hariIni.month;
    return Row(
      children: [
        IconButton(
          tooltip: 'Bulan sebelumnya',
          onPressed: () => geser(DateTime(bulan.year, bulan.month - 1)),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            '${namaBulan[bulan.month - 1]} ${bulan.year}',
            textAlign: TextAlign.center,
            style: judul(20),
          ),
        ),
        IconButton(
          tooltip: 'Bulan berikutnya',
          onPressed: terakhir ? null : () => geser(DateTime(bulan.year, bulan.month + 1)),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

const kotakKosong = Color(0xFFE6EEE8);

/// Hijau makin tua untuk nilai yang makin banyak.
(Color, Color) warnaTingkat(int n, int penuh) {
  const w = [
    kotakKosong, Color(0xFFCFE3DA), Color(0xFF9BD3BF), //
    Color(0xFF5FAE95), Color(0xFF2F7A63), Warna.hijauTua,
  ];
  final i = n <= 0 || penuh <= 0 ? 0 : (n * 5 / penuh).ceil().clamp(1, 5);
  return (w[i], i > 3 ? Colors.white : Warna.teks);
}

class Kalender extends StatelessWidget {
  const Kalender(
    this.bulan,
    this.hariIni, {
    super.key,
    required this.warna,
    this.tap,
    this.isinya,
    this.dipilih,
  });
  final DateTime bulan, hariIni;

  /// Warna kotak dan tulisannya. Tanggal yang belum datang selalu polos.
  final (Color, Color) Function(DateTime) warna;
  final ValueChanged<DateTime>? tap;

  /// Pengganti angka tanggal.
  final Widget? Function(DateTime)? isinya;
  final DateTime? dipilih;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
    child: GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 5,
      crossAxisSpacing: 5,
      children: [
        for (final n in namaHariPendek)
          Center(
            child: Text(n, style: isi(13, warna: Warna.teksRedup)),
          ),
        for (var i = 1; i < bulan.weekday; i++) const SizedBox(),
        for (var d = 1; d <= DateTime(bulan.year, bulan.month + 1, 0).day; d++)
          _kotak(DateTime(bulan.year, bulan.month, d)),
      ],
    ),
  );

  Widget _kotak(DateTime h) {
    final nanti = h.isAfter(hariIni);
    final (latar, teks) = nanti ? (Colors.white, Warna.teksRedup) : warna(h);
    final bentuk = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: h == (dipilih ?? hariIni)
          ? const BorderSide(color: Warna.kuning, width: 3)
          : BorderSide.none,
    );
    return Material(
      color: latar,
      shape: bentuk,
      child: InkWell(
        customBorder: bentuk,
        onTap: nanti || tap == null ? null : () => tap!(h),
        child: Center(
          child:
              (nanti ? null : isinya?.call(h)) ??
              Text(
                '${h.day}',
                style: isi(15, tebal: nanti ? 400 : 700, warna: teks),
              ),
        ),
      ),
    );
  }
}

class Keterangan extends StatelessWidget {
  const Keterangan(this.teks, {super.key});
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(teks, style: isi(15, warna: Warna.teksRedup)),
  );
}
