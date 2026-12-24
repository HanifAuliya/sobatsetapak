import 'jadwal.dart';

enum Ukuran {
  centang('Dicentang saja'),
  durasi('Durasi'),
  jumlah('Jumlah');

  const Ukuran(this.nama);
  final String nama;
}

const namaHariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const semuaHari = 127;

class Kebiasaan {
  const Kebiasaan({
    this.id,
    required this.nama,
    this.ukuran = Ukuran.centang,
    this.target = 1,
    this.satuan = '',
    this.hari = semuaHari,
    this.habis = Waktu.isya,
    this.menit,
    this.ringan = '',
    this.ingatkan = true,
    this.aktif = true,
    this.impian,
    this.belajar = false,
  });

  final int? id;
  final String nama;
  final Ukuran ukuran;
  final int target;
  final String satuan;

  /// Satu bit tiap hari, Senin bit pertama.
  final int hari;

  /// Dikerjakan setelah sholat ini, kecuali [menit] diisi.
  final Waktu habis;

  /// Jam tertentu, dihitung dalam menit sejak tengah malam.
  final int? menit;
  final String ringan;
  final bool ingatkan;

  /// False berarti sedang berhenti dulu. Catatannya tetap ada.
  final bool aktif;

  /// Id impian yang didukung kebiasaan ini.
  final int? impian;

  /// Ikut tampil di jadwal belajar halaman utama.
  final bool belajar;

  bool pada(DateTime h) => hari & (1 << (h.weekday - 1)) != 0;

  String get takaran => ukuran == Ukuran.centang ? '' : '$target $satuan';
  String get judul => takaran.isEmpty ? nama : '$nama $takaran';

  String get kapan => menit == null
      ? 'Habis ${habis.nama(DateTime(2026, 1, 1))}'
      : 'Jam ${jam(DateTime(2026, 1, 1, menit! ~/ 60, menit! % 60))}';

  String get ringkasHari => switch (hari) {
    semuaHari => 'Tiap hari',
    31 => 'Senin sampai Jumat',
    96 => 'Sabtu dan Minggu',
    _ => [
      for (var i = 0; i < 7; i++)
        if (hari & (1 << i) != 0) namaHariPendek[i],
    ].join(', '),
  };

  /// Null kalau patokannya sholat tapi lokasi belum dipilih. Diberi jeda 30 menit
  /// setelah masuk waktu supaya tidak bertabrakan dengan sholatnya.
  DateTime? jamnya(DateTime h, JadwalHari? jadwal) => menit != null
      ? DateTime(h.year, h.month, h.day, menit! ~/ 60, menit! % 60)
      : jadwal?.masuk[habis]!.add(const Duration(minutes: 30));

  Map<String, Object?> baris() => {
    'nama': nama,
    'ukuran': ukuran.name,
    'target': target,
    'satuan': satuan,
    'hari': hari,
    'habis': habis.index,
    'menit': menit,
    'ringan': ringan,
    'ingatkan': ingatkan ? 1 : 0,
    'aktif': aktif ? 1 : 0,
    'impian_id': impian,
    'belajar': belajar ? 1 : 0,
  };

  static Kebiasaan dari(Map<String, Object?> b) => Kebiasaan(
    id: b['id']! as int,
    nama: b['nama']! as String,
    ukuran: Ukuran.values.byName(b['ukuran']! as String),
    target: b['target']! as int,
    satuan: b['satuan']! as String,
    hari: b['hari']! as int,
    habis: Waktu.values[b['habis']! as int],
    menit: b['menit'] as int?,
    ringan: b['ringan']! as String,
    ingatkan: b['ingatkan'] == 1,
    aktif: b['aktif'] == 1,
    impian: b['impian_id'] as int?,
    belajar: b['belajar'] == 1,
  );
}

/// Hasil satu hari. Versi ringan tetap dihitung satu tapak.
class Hasil {
  const Hasil(this.nilai, {this.ringan = false});
  final int nilai;
  final bool ringan;
}
