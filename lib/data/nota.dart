/// Satu potongan teks dari foto nota, dengan letaknya di foto.
class Potongan {
  const Potongan(this.teks, this.kiri, this.atas, this.bawah);
  final String teks;
  final double kiri, atas, bawah;
}

class BarangNota {
  const BarangNota(this.nama, this.harga);
  final String nama;
  final int harga;
}

class Nota {
  const Nota({required this.toko, required this.barang, required this.biaya, this.total});
  final String toko;
  final List<BarangNota> barang;

  /// Pajak dan layanan dikurangi diskon.
  final int biaya;

  /// Total yang tertulis di nota.
  final int? total;

  int get jumlahBarang => barang.fold(0, (a, b) => a + b.harga);
}

/// Bagian pajak dan layanan mengikuti porsi barang yang dipilih.
int bagianku(int milikku, int semuaBarang, int biaya) =>
    semuaBarang == 0 ? 0 : milikku + (biaya * milikku / semuaBarang).round();

final _harga = RegExp(
  r'(?:rp\.?\s*)?(-?\d{1,3}(?:[.,]\s?\d{3})+|-?\d{3,8})(?:[.,]\d{2})?\s*$',
  caseSensitive: false,
);
final _total = RegExp(r'^(grand\s*)?total\b|^jumlah\b|^total\s*bayar', caseSensitive: false);
final _biaya = RegExp(r'\b(pajak|ppn|pb1|tax|service|layanan|serv\b|charge)', caseSensitive: false);
final _diskon = RegExp(
  r'\b(diskon|disc|discount|potongan|hemat|promo|voucher)',
  caseSensitive: false,
);
final _abaikan = RegExp(
  r'\b(sub\s*-?total|tunai|cash|kembali|kembalian|change|bayar|debit|kredit|qris|gopay|ovo|dana|'
  r'shopeepay|item|qty|telp|tlp|hp|npwp|kasir|meja|jl|jalan|no|dpp|pembulatan|rounding|card|kartu)\b',
  caseSensitive: false,
);
final _tanggal = RegExp(r'\d{1,4}[-/.]\d{1,2}[-/.]\d{2,4}|\d{1,2}[:.]\d{2}\s*(wib|wita|wit)?$');

/// Nama barang dan harganya sering terbaca sebagai potongan terpisah, jadi potongan yang
/// sejajar disatukan dulu jadi satu baris.
List<String> barisNota(List<Potongan> p) {
  final urut = [...p]..sort((a, b) => (a.atas + a.bawah).compareTo(b.atas + b.bawah));
  final baris = <List<Potongan>>[];
  for (final x in urut) {
    final tengah = (x.atas + x.bawah) / 2;
    final b = baris.lastOrNull;
    if (b != null) {
      final acuan = b.first;
      final t = (acuan.atas + acuan.bawah) / 2;
      final tinggi = (acuan.bawah - acuan.atas + x.bawah - x.atas) / 2;
      if ((tengah - t).abs() < tinggi * 0.55) {
        b.add(x);
        continue;
      }
    }
    baris.add([x]);
  }
  return [
    for (final b in baris)
      (b..sort((x, y) => x.kiri.compareTo(y.kiri))).map((x) => x.teks.trim()).join(' '),
  ];
}

Nota bacaNota(List<String> baris) {
  String? toko, namaGantung;
  int? total;
  var biaya = 0;
  final barang = <BarangNota>[];
  for (final mentah in baris) {
    final b = mentah.trim();
    if (b.isEmpty) continue;
    final huruf = RegExp(r'[A-Za-z]').allMatches(b).length;
    if (toko == null && huruf >= 3 && !_tanggal.hasMatch(b)) {
      toko = b;
      if (_harga.firstMatch(b) == null) continue;
    }
    final m = _harga.firstMatch(b);
    if (m == null || _tanggal.hasMatch(b)) {
      // Banyak kasir menulis nama barang di satu baris dan harganya di baris bawahnya.
      namaGantung = huruf >= 3 && !_abaikan.hasMatch(b) && !_tanggal.hasMatch(b) ? b : null;
      continue;
    }
    final n = int.parse(m[1]!.replaceAll(RegExp(r'[^\d]'), ''));
    final label = b.substring(0, m.start).trim();
    if (_diskon.hasMatch(label)) {
      biaya -= n;
    } else if (_total.hasMatch(label)) {
      if (total == null || n > total) total = n;
    } else if (_biaya.hasMatch(label)) {
      biaya += n;
    } else if (!_abaikan.hasMatch(label) && total == null) {
      var nama = _rapikan(label);
      if (RegExp(r'[A-Za-z]').allMatches(nama).length < 3) nama = _rapikan(namaGantung ?? '');
      if (nama.isNotEmpty && n > 0) barang.add(BarangNota(nama, n));
    }
    namaGantung = null;
  }
  return Nota(toko: toko ?? '', barang: barang, biaya: biaya, total: total);
}

/// Membuang jumlah dan harga satuan, misalnya "2 x 10.000 Es teh" jadi "Es teh".
String _rapikan(String s) => s
    .replaceAll(RegExp(r'\b\d+\s*[xX@]\s*(rp\.?)?\s*[\d.,]*', caseSensitive: false), ' ')
    .replaceAll(RegExp(r'[xX@]\s*\d[\d.,]*\s*$'), ' ')
    .replaceAll(RegExp(r'\s(rp\.?|=|:)\s*$', caseSensitive: false), ' ')
    .replaceAll(RegExp(r'\s\d{1,3}(?:[.,]\d{3})+\s*$'), ' ')
    .replaceAll(RegExp(r'^\d+\s+|\s\d{1,2}$'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
