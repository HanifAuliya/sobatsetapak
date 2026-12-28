import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/haid.dart';
import '../data/kebiasaan.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'alam.dart';
import 'gambar.dart';
import 'popup.dart';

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

/// Huruf pertamanya dikecilkan untuk di tengah kalimat. Nama bulan dan sholat tetap.
String kecil(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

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
    await popup<bool>(
      c,
      judulnya,
      ket,
      tombol: [(label, true, GayaTombol.bahaya), ('Batal', false, GayaTombol.biasa)],
    ) ??
    false;

class TombolBulat extends StatelessWidget {
  const TombolBulat(this.bentuk, this.nama, this.tap, {super.key, this.latar = Colors.white});
  final Bentuk bentuk;
  final String nama;
  final VoidCallback? tap;
  final Color latar;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: latar == Colors.white && tap != null ? bayangan : null,
    ),
    child: _tombol(),
  );

  Widget _tombol() => IconButton.filled(
    tooltip: nama,
    onPressed: tap,
    style: IconButton.styleFrom(
      backgroundColor: latar,
      foregroundColor: Warna.teks,
      disabledBackgroundColor: latar.withValues(alpha: 0.5),
      disabledForegroundColor: Warna.teks.withValues(alpha: 0.35),
      fixedSize: const Size(44, 44),
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: Ikon(bentuk),
  );
}

/// Dua pilihan yang bergantian mengisi layar yang sama.
class Segmen extends StatelessWidget {
  const Segmen(this.nama, this.aktif, this.tap, {super.key});
  final List<String> nama;
  final int aktif;
  final ValueChanged<int> tap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: Warna.garis, borderRadius: BorderRadius.circular(24)),
    child: Row(
      children: [
        for (final (i, n) in nama.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == aktif,
              child: Material(
                color: i == aktif ? Colors.white : Colors.transparent,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => tap(i),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Center(
                      child: Text(
                        n,
                        style: isi(
                          15,
                          tebal: i == aktif ? 700 : 600,
                          warna: i == aktif ? Warna.teks : Warna.teksRedup,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class Kepala extends StatelessWidget {
  const Kepala(this.teks, {super.key, this.kanan});
  final String teks;
  final Widget? kanan;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      TombolBulat(Bentuk.kiri, 'Kembali', () => Navigator.maybePop(context)),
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
  const SubJudul(this.teks, {super.key, this.aksi, this.tap, this.ket});
  final String teks;

  /// Tulisan di kanan yang tidak bisa diketuk.
  final String? ket;
  final String? aksi;
  final VoidCallback? tap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: aksi == null
        ? const EdgeInsets.only(top: 18, bottom: 8)
        : const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(child: Text(teks, style: isi(17, tebal: 700))),
        if (aksi != null)
          TextButton(
            onPressed: tap,
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.only(left: 12),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(aksi!, style: isi(15, tebal: 700)),
          ),
        if (ket != null) ...[const SizedBox(width: 10), Text(ket!, style: isi(15, tebal: 700))],
      ],
    ),
  );
}

class KartuHijau extends StatelessWidget {
  const KartuHijau({
    super.key,
    required this.atas,
    required this.besar,
    this.bawah,
    this.isinya,
    this.baris = const [],
    this.sorot = false,
    this.muda = false,
  });
  final String atas, besar;
  final String? bawah;
  final Widget? isinya;

  /// Angka tambahan di bawah garis: satu berjajar, dua atau lebih jadi kolom.
  final List<(String, String)> baris;

  /// Angkanya kuning.
  final bool sorot;

  /// Latar hijau muda dengan tulisan gelap.
  final bool muda;

  static const redup = Color(0xFFCFE3DA);

  @override
  Widget build(BuildContext context) {
    final kecil = muda ? Warna.teks : redup;
    final teks = muda ? Warna.teks : Colors.white;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: muda ? Warna.hijauMuda : Warna.hijauTua,
        borderRadius: BorderRadius.circular(28),
      ),
      child: CustomPaint(
        painter: muda ? null : const BukitKartu(),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(atas, style: isi(15, warna: kecil)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  besar,
                  style: judul(
                    44,
                    tebal: 800,
                    warna: sorot ? Warna.kuning : teks,
                  ).copyWith(letterSpacing: -0.9, height: 1.14),
                ),
              ),
              if (bawah != null) ...[
                const SizedBox(height: 4),
                Text(bawah!, style: isi(15, warna: kecil)),
              ],
              if (isinya != null) ...[const SizedBox(height: 14), isinya!],
              if (baris.isNotEmpty) ...[
                const SizedBox(height: 16),
                Divider(height: 1, color: muda ? const Color(0xFF7DBFA8) : Warna.hijau),
                const SizedBox(height: 14),
                if (baris.length == 1)
                  Row(
                    children: [
                      Expanded(
                        child: Text(baris.first.$1, style: isi(15, warna: kecil)),
                      ),
                      const SizedBox(width: 10),
                      Text(baris.first.$2, style: isi(19, tebal: 700, warna: teks)),
                    ],
                  )
                else
                  Row(
                    children: [
                      for (final (n, v) in baris)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n, style: isi(14, warna: kecil)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(v, style: isi(18, tebal: 700, warna: teks)),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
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
    decoration: BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(22),
      boxShadow: warna == Colors.white ? bayangan : null,
    ),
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
      borderRadius: BorderRadius.circular(6),
      color: warna,
      backgroundColor: dasar,
    ),
  );
}

class TombolKecil extends StatelessWidget {
  const TombolKecil(this.label, this.tap, {super.key, this.gelap = false});
  final String label;
  final VoidCallback? tap;
  final bool gelap;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: tap,
    style: FilledButton.styleFrom(
      minimumSize: const Size(72, 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      backgroundColor: gelap ? Warna.hijauTua : Warna.kuning,
      foregroundColor: gelap ? Colors.white : Warna.teks,
      disabledBackgroundColor: Warna.garis,
      disabledForegroundColor: Warna.teks,
    ),
    child: Text(label, textAlign: TextAlign.center, style: isi(14, tebal: 700)),
  );
}

/// Batang grafik: kiri rata, kanan sedikit membulat, tanpa alas.
class Palang extends StatelessWidget {
  const Palang(this.nilai, this.warna, {super.key, this.tinggi = 14});
  final double nilai, tinggi;
  final Color warna;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: nilai.isFinite ? nilai.clamp(0.012, 1).toDouble() : 0.012,
      child: Container(
        height: tinggi,
        decoration: BoxDecoration(
          color: warna,
          borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
        ),
      ),
    ),
  );
}

/// Kotak kecil berwarna dengan artinya.
class Tanda extends StatelessWidget {
  const Tanda(this.warna, this.nama, {super.key, this.tepi});
  final Color? tepi;
  final Color warna;
  final String nama;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: warna,
          borderRadius: BorderRadius.circular(4),
          border: tepi == null ? null : Border.all(color: tepi!),
        ),
      ),
      const SizedBox(width: 6),
      Text(nama, style: isi(14, warna: Warna.teksRedup)),
    ],
  );
}

/// Nama di kiri, nilai di kanan.
class BarisNilai extends StatelessWidget {
  const BarisNilai(
    this.nama,
    this.nilai, {
    super.key,
    this.ket = '',
    this.tap,
    this.kanan,
    this.lambang,
  });
  final Lambang? lambang;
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
            if (lambang case (final g, final w)) ...[UbinGambar(g, w), const SizedBox(width: 12)],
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
  const BarisCentang(
    this.nama,
    this.aktif,
    this.tap, {
    super.key,
    this.ket = '',
    this.kanan,
    this.redup = false,
    this.kotak = false,
    this.ujung,
  });
  final String nama, ket;
  final bool aktif;

  /// Tulisan kanannya keterangan, bukan angka penting.
  final bool redup;

  /// Centang kotak untuk daftar barang, selain itu bulat.
  final bool kotak;
  final Widget? ujung;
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
                borderRadius: BorderRadius.circular(kotak ? 9 : 14),
                border: aktif ? null : Border.all(color: const Color(0xFF6E8A80), width: 2),
              ),
              alignment: Alignment.center,
              child: aktif ? const Ikon(Bentuk.centang, size: 18, color: Warna.teks) : null,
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
              Text(kanan!, style: redup ? isi(14, warna: Warna.teksRedup) : isi(16, tebal: 700)),
            ],
            if (ujung != null) ...[const SizedBox(width: 8), ujung!],
          ],
        ),
      ),
    ),
  );
}

/// Angka dengan tombol kurang dan tambah. Tombol yang null tidak bisa ditekan.
class BarisAtur extends StatelessWidget {
  const BarisAtur(
    this.nama,
    this.nilai, {
    super.key,
    this.ket = '',
    this.kurang,
    this.tambah,
    this.titik,
  });
  final String nama, nilai, ket;
  final Color? titik;
  final VoidCallback? kurang, tambah;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 66),
    child: Row(
      children: [
        if (titik != null) ...[
          CircleAvatar(radius: 6, backgroundColor: titik),
          const SizedBox(width: 12),
        ],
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
        const SizedBox(width: 10),
        _tombol('Kurangi $nama', Bentuk.kurang, kurang),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 62),
          child: Text(nilai, textAlign: TextAlign.center, style: isi(16, tebal: 700)),
        ),
        _tombol('Tambah $nama', Bentuk.tambah, tambah),
      ],
    ),
  );

  Widget _tombol(String n, Bentuk i, VoidCallback? tap) =>
      TombolBulat(i, n, tap, latar: Warna.dasar);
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
  const NavBulan(this.bulan, this.hariIni, this.geser, {super.key, this.depan = false});

  /// Boleh melihat dua bulan ke depan.
  final bool depan;
  final DateTime bulan, hariIni;
  final ValueChanged<DateTime> geser;

  @override
  Widget build(BuildContext context) {
    final ujung = DateTime(hariIni.year, hariIni.month + (depan ? 2 : 0));
    final terakhir = !bulan.isBefore(ujung);
    return Row(
      children: [
        TombolBulat(
          Bentuk.kiri,
          'Bulan sebelumnya',
          () => geser(DateTime(bulan.year, bulan.month - 1)),
        ),
        Expanded(
          child: Text(
            '${namaBulan[bulan.month - 1]} ${bulan.year}',
            textAlign: TextAlign.center,
            style: judul(20),
          ),
        ),
        TombolBulat(
          Bentuk.kanan,
          'Bulan berikutnya',
          terakhir ? null : () => geser(DateTime(bulan.year, bulan.month + 1)),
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
    this.arti,
    this.kaki = '',
    this.kepala = '',
    this.putus,
    this.kira,
  });

  /// Perkiraan di hari yang belum datang: warna kotak, tulisan, dan garis putusnya.
  final (Color, Color, Color)? Function(DateTime)? kira;

  /// Jadwal yang belum dikerjakan, digambar bergaris putus.
  final bool Function(DateTime)? putus;

  /// Arti warna paling muda dan paling tua.
  final (String, String)? arti;
  final String kaki, kepala;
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
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: bayangan,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kepala.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(kepala, style: isi(16, tebal: 700)),
          ),
        GridView.count(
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
        if (arti != null) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(arti!.$1, style: isi(13, warna: Warna.teksRedup)),
              const SizedBox(width: 8),
              for (var i = 0; i <= 5; i++)
                Container(
                  width: 20,
                  height: 14,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    color: warnaTingkat(i, 5).$1,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              const SizedBox(width: 3),
              Text(arti!.$2, style: isi(13, warna: Warna.teksRedup)),
            ],
          ),
        ],
        if (kaki.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 12),
            child: Text(kaki, style: isi(15)),
          ),
      ],
    ),
  );

  Widget _kotak(DateTime h) {
    final nanti = h.isAfter(hariIni);
    final mungkin = nanti ? kira?.call(h) : null;
    final (latar, teks) = mungkin != null
        ? (mungkin.$1, mungkin.$2)
        : nanti
        ? (Colors.white, Warna.teksRedup)
        : warna(h);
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
        child: CustomPaint(
          painter: mungkin != null
              ? _TepiPutus(mungkin.$3)
              : putus?.call(h) ?? false
              ? const _TepiPutus()
              : null,
          child: Center(
            child:
                (nanti ? null : isinya?.call(h)) ??
                Text(
                  '${h.day}',
                  style: isi(15, tebal: nanti && mungkin == null ? 400 : 700, warna: teks),
                ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan berukuran sama dalam beberapa kolom.
class Petak extends StatelessWidget {
  const Petak(this.kolom, this.isinya, {super.key, this.latar = Warna.dasar});
  final int kolom;
  final Color latar;
  final List<(String, bool, VoidCallback)> isinya;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) => Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (n, aktif, tap) in isinya)
          SizedBox(
            width: (b.maxWidth - 6 * (kolom - 1)) / kolom - 0.01,
            child: Semantics(
              button: true,
              selected: aktif,
              child: Material(
                color: aktif ? Warna.hijauTua : latar,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: tap,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        n,
                        style: isi(14, tebal: 700, warna: aktif ? Colors.white : Warna.teks),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class BarisSakelar extends StatelessWidget {
  const BarisSakelar(this.nama, this.ket, this.nilai, this.ubah, {super.key, this.besar = false});
  final bool besar;
  final String nama, ket;
  final bool nilai;
  final ValueChanged<bool> ubah;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => ubah(!nilai),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: besar ? judul(23) : isi(16, tebal: 700)),
                Text(ket, style: besar ? isi(15) : isi(14, warna: Warna.teksRedup)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          label: nama,
          child: Switch(
            value: nilai,
            activeTrackColor: Warna.hijau,
            inactiveTrackColor: const Color(0xFF6E8A80),
            inactiveThumbColor: Colors.white,
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            // Tanpa ikon, bulatannya mengecil saat mati.
            thumbIcon: const WidgetStatePropertyAll(Icon(null)),
            onChanged: ubah,
          ),
        ),
      ],
    ),
  );
}

class _TepiPutus extends CustomPainter {
  const _TepiPutus([this.warna = const Color(0xFF6E8A80)]);
  final Color warna;

  @override
  void paint(Canvas c, Size s) {
    final jalur = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & s).deflate(1), const Radius.circular(12)));
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final m in jalur.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 8) {
        c.drawPath(m.extractPath(d, d + 4.5), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_TepiPutus l) => l.warna != warna;
}

/// Lingkaran kemajuan dengan isi di tengahnya.
class Cincin extends StatelessWidget {
  const Cincin(
    this.nilai,
    this.warna,
    this.dasar,
    this.anak, {
    super.key,
    this.ukuran = 270,
    this.tebal = 18,
  });
  final double tebal;
  final double nilai, ukuran;
  final Color warna, dasar;
  final Widget anak;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: ukuran,
    child: CustomPaint(
      painter: _Cincin(nilai.isFinite ? nilai.clamp(0, 1) : 0, warna, dasar, tebal),
      child: Padding(
        padding: EdgeInsets.all(tebal + ukuran * 0.06),
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: anak),
        ),
      ),
    ),
  );
}

class _Cincin extends CustomPainter {
  const _Cincin(this.nilai, this.warna, this.dasar, this.tebal);
  final double nilai, tebal;
  final Color warna, dasar;

  @override
  void paint(Canvas c, Size s) {
    final kotak = (Offset.zero & s).deflate(tebal / 2);
    final cat = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = tebal;
    c.drawOval(kotak, cat..color = dasar);
    if (nilai > 0) c.drawArc(kotak, -1.5708, nilai * 6.2832, false, cat..color = warna);
  }

  @override
  bool shouldRepaint(_Cincin l) => l.nilai != nilai || l.warna != warna || l.dasar != dasar;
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

/// Boleh tidak dijawab.
class PilihKelamin extends StatelessWidget {
  const PilihKelamin(this.dipilih, this.ubah, {super.key});
  final Kelamin? dipilih;
  final ValueChanged<Kelamin> ubah;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Kamu', style: isi(15, tebal: 700)),
      const SizedBox(height: 8),
      Pilihanku(Kelamin.values, (k) => k.nama, aktif: (k) => k == dipilih, tap: ubah),
      const SizedBox(height: 8),
      Text(switch (dipilih) {
        Kelamin.perempuan => 'Menu haid ikut menyala. Hari haid tidak dihitung bolong.',
        Kelamin.lakiLaki => 'Menu haid tidak ditampilkan.',
        null => 'Untuk mengatur menu haid. Boleh dilewati.',
      }, style: isi(15, warna: Warna.teksRedup)),
    ],
  );
}
