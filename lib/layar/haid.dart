import 'package:material_ui/material_ui.dart';

import '../data/cadangan.dart' show pinCocok;
import '../data/diri.dart' show namaSuasana;
import '../data/haid.dart';
import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'gambar.dart';
import 'kunci.dart';
import 'lembar.dart';
import 'popup.dart';
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart' show LayarInfaq;
import 'umum.dart';

/// Kunci simpanan, nama, keterangan, dan gambarnya.
typedef Amalan = (String, String, String, Lambang);

const amalanHaid = <Amalan>[
  ('dzikir', 'Dzikir dan doa', 'Pagi dan petang', (Gambar.bulan, Warna.ubinKuning)),
  ('murottal', 'Dengar murottal', '10 menit', (Gambar.buku, Warna.ubinHijau)),
];

/// Membuka menu haid: pengaturan dulu kalau belum dinyalakan, atau PIN kalau dikunci.
Future<void> bukaHaid(BuildContext context, Pengendali p) =>
    buka<void>(context, p.haid.nyala ? _Kunci(p, LayarHaid(p)) : LayarAturHaid(p));

/// Pop-up kalau catatannya sudah lewat 15 hari dan belum ditandai selesai.
Future<void> tanyaKelamaan(BuildContext context, Pengendali p) async {
  final hari = kunciTanggal(p.hariIni);
  if (!p.haid.kelamaan || p.pengaturan['haid_tunda'] == hari) return;
  await p.simpanPengaturan('haid_tunda', hari);
  if (!context.mounted) return;
  final selesai = await popup<bool>(
    context,
    'Sudah lewat ${Haid.palingLama} hari',
    'Menurut mazhab Syafi\'i, haid paling lama 15 hari. Sesudahnya umumnya dihitung istihadhah, '
        'dan sholat wajib lagi. Alarm sholatmu sudah menyala lagi.\n\n'
        'Tanyakan ke ustazah untuk kepastiannya. Kalau tidak seperti biasanya, periksa ke '
        'tenaga kesehatan.',
    atas: const Align(
      alignment: Alignment.centerLeft,
      child: UbinGambar(Gambar.tetes, Warna.haidMuda, ukuran: 64, warna: Warna.haid),
    ),
    tombol: const [
      ('Catat sudah selesai', true, GayaTombol.utama),
      ('Ingatkan aku besok', false, GayaTombol.biasa),
    ],
  );
  if (selesai == true && context.mounted) bukaSelesai(context, p);
}

void bukaSelesai(BuildContext context, Pengendali p) =>
    bukaLembar<void>(context, 'Sudah selesai?', _Selesai(p)).ignore();

class _Kunci extends StatefulWidget {
  const _Kunci(this.p, this.anak);
  final Pengendali p;
  final Widget anak;

  @override
  State<_Kunci> createState() => _KunciState();
}

class _KunciState extends State<_Kunci> {
  late bool _buka = !widget.p.haid.pakaiPin || !widget.p.pengaturan.containsKey('pin');
  int _salah = 0;
  DateTime? _tunggu;

  bool get _ditahan => _tunggu != null && DateTime.now().isBefore(_tunggu!);

  @override
  Widget build(BuildContext context) => _buka
      ? widget.anak
      : Scaffold(
          body: PapanPin(
            key: ValueKey(_salah),
            judulnya: 'Buka catatanmu',
            ket: _ditahan
                ? 'Terlalu banyak salah. Tunggu setengah menit.'
                : _salah == 0
                ? 'Masukkan 4 angka PIN'
                : 'PIN-nya belum pas. Coba lagi.',
            lengkap: (pin) async {
              final benar = !_ditahan && await pinCocok(pin, widget.p.pengaturan['pin']!);
              if (!mounted) return;
              setState(() {
                _buka = benar;
                if (benar) return;
                _salah++;
                if (_salah % 5 == 0) {
                  _tunggu = DateTime.now().add(const Duration(seconds: 30));
                }
              });
            },
            tambahan: 'Batal',
            tapTambahan: () => Navigator.pop(context),
          ),
        );
}

/// Kartu merah muda lebar.
class _KartuMuda extends StatelessWidget {
  const _KartuMuda(this.anak);
  final Widget anak;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Warna.haidMuda, borderRadius: BorderRadius.circular(28)),
    child: anak,
  );
}

/// Lingkaran hari keberapa dengan judul di sampingnya.
class _HariKe extends StatelessWidget {
  const _HariKe(this.p, this.judulnya, this.ket, this.tombol);
  final Pengendali p;
  final String judulnya, ket;
  final List<Widget> tombol;

  @override
  Widget build(BuildContext context) {
    final n = p.haid.hariKe!;
    return _KartuMuda(
      Column(
        children: [
          Row(
            children: [
              Cincin(
                n / p.haid.lamanya,
                Warna.haid,
                Colors.white,
                Column(
                  children: [
                    Text('Hari ke', style: isi(14, tebal: 600)),
                    Text('$n', style: judul(44, tebal: 800, warna: Warna.haid)),
                  ],
                ),
                ukuran: 126,
                tebal: 14,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judulnya, style: judul(23)),
                    const SizedBox(height: 6),
                    Text(ket, style: isi(15)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (i, t) in tombol.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: t),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Penanda libur di layar lain. Tidak menyebut haid kalau disamarkan.
class KartuLibur extends StatelessWidget {
  const KartuLibur(this.p, {super.key, this.judulnya, this.ket});
  final Pengendali p;
  final String? judulnya, ket;

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.haidMuda,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => bukaHaid(context, p),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        child: Row(
          children: [
            const UbinGambar(Gambar.bulan, Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judulnya ?? '${p.haid.samar ? 'Libur' : 'Haid'}, hari ke-${p.haid.hariKe}',
                    style: isi(16, tebal: 700),
                  ),
                  Text(
                    ket ??
                        (p.haid.kelamaan
                            ? 'Sudah lewat 15 hari, sholat dihitung lagi'
                            : 'Sholat tidak dihitung bolong'),
                    style: isi(14),
                  ),
                ],
              ),
            ),
            const Ikon(Bentuk.kanan, size: 18, color: Warna.teks),
          ],
        ),
      ),
    ),
  );
}

/// Jalan pintas ke menu haid di luar masa haid. Tidak menyebut haid kalau disamarkan.
class KartuHaidNanti extends StatelessWidget {
  const KartuHaidNanti(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final x = p.haid, k = x.perkiraan;
    return KartuLibur(
      p,
      judulnya: x.samar
          ? 'Catatan bulanan'
          : k == null
          ? 'Catatan haid'
          : 'Haid berikutnya',
      ket: k == null
          ? 'Ketuk untuk mulai mencatat'
          : p.hariIni.isAfter(k.sampai)
          ? 'Sudah lewat dari perkiraan'
          : !p.hariIni.isBefore(k.dari)
          ? 'Perkiraannya sekitar hari ini'
          : '${_rentang(k.dari, k.sampai)}, ${selisihHari(p.hariIni, k.tengah)} hari lagi',
    );
  }
}

/// Isi layar Sholat selama haid.
class SholatLibur {
  const SholatLibur(this.p);
  final Pengendali p;

  List<Widget> isinya(BuildContext context) {
    final j = p.jadwal(p.hariIni)!;
    final sudah = p.haid.amalan[kunciTanggal(p.hariIni)] ?? const <String>{};
    // Yang masuk waktu sebelum haid mulai tetap perlu dicatat.
    final sisa = [
      for (final w in Waktu.values)
        if (p.dihitung(p.hariIni, w)) w,
    ];
    Widget selesai(bool beres, VoidCallback tap) =>
        TombolKecil(beres ? 'Beres' : 'Selesai', tap, gelap: !beres);
    return [
      _HariKe(
        p,
        'Sedang libur sholat',
        p.haid.alarmDiam
            ? 'Alarm didiamkan sampai kamu catat selesai.'
            : 'Alarm sholat tetap berbunyi.',
        [
          TombolBesar('Sudah selesai', tap: () => bukaSelesai(context, p)),
          TombolBesar('Buka catatan', utama: false, tap: () => bukaHaid(context, p)),
        ],
      ),
      const SubJudul('Jam sholat hari ini'),
      Kotak(
        Row(
          children: [
            for (final w in Waktu.values)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text(w.nama(p.hariIni), style: isi(14, warna: Warna.teksRedup)),
                      Text(jam(j.masuk[w]!), style: isi(16, tebal: 700)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      if (sisa.isNotEmpty) ...[
        const SizedBox(height: 12),
        Kartu([
          BarisMenu(
            'Sebelum libur',
            '${sisa.map((w) => w.nama(p.hariIni)).join(', ')} tetap bisa dicatat',
            () => bukaLembar<void>(context, tanggalPanjang(p.hariIni), IsiHari(p, p.hariIni)),
            lambang: const (Gambar.masjid, Warna.ubinHijau),
          ),
        ]),
      ],
      const SubJudul('Yang tetap bisa dikerjakan'),
      Kartu([
        for (final (kunci, nama, ket, l) in amalanHaid)
          BarisNilai(
            nama,
            '',
            ket: ket,
            lambang: l,
            kanan: selesai(sudah.contains(kunci), () => p.haid.catatAmalan(kunci)),
          ),
        BarisNilai(
          'Sedekah',
          '',
          ket: p.uang.infaqMingguIni ? 'Minggu ini sudah ada' : 'Minggu ini belum ada',
          lambang: const (Gambar.hati, Warna.ubinOranye),
          kanan: TombolKecil(
            p.uang.infaqMingguIni ? 'Beres' : 'Catat',
            () => buka(context, LayarInfaq(p)),
            gelap: !p.uang.infaqMingguIni,
          ),
        ),
      ]),
      const SizedBox(height: 14),
      Kartu([
        BarisMenu(
          'Tracker bulanan',
          'Hari libur tidak ikut dihitung',
          () => buka(context, LayarTracker(p)),
          lambang: const (Gambar.grafik, Warna.ubinAbu),
        ),
        BarisMenu(
          'Kalender sunnah',
          'Hari libur ditandai',
          () => buka(context, LayarSunnah(p)),
          lambang: const (Gambar.bulan, Warna.ubinKuning),
        ),
        menuPuasa(context, p),
      ]),
    ];
  }
}

Widget menuPuasa(BuildContext context, Pengendali p) => BarisMenu(
  'Qadha puasa',
  p.haid.hutangPuasa == 0
      ? 'Catat hutang puasa Ramadan'
      : 'Diganti ${p.haid.gantiPuasa.length} dari ${p.haid.hutangPuasa} hari',
  () => buka(context, LayarQadhaPuasa(p)),
  kanan: p.haid.hutangPuasa == 0 ? '' : '${p.haid.sisaPuasa}',
  lambang: const (Gambar.ulang, Warna.ubinKuning),
);

String _rentang(DateTime a, DateTime b) => a.month == b.month
    ? '${a.day} sampai ${tanggalPendek(b)}'
    : '${tanggalPendek(a)} sampai ${tanggalPendek(b)}';

class LayarHaid extends StatefulWidget {
  const LayarHaid(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarHaid> createState() => _LayarHaidState();
}

class _LayarHaidState extends State<LayarHaid> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);

  void _catat(DateTime h) => bukaLembar<void>(context, tanggalPanjang(h), _Harian(p, h)).ignore();

  bool _kira(DateTime h) {
    final x = p.haid;
    if (x.berjalan != null && !h.isAfter(x.kiraSelesai!)) return true;
    final k = x.perkiraan;
    return k != null && !h.isBefore(k.dari) && !h.isAfter(tambahHari(k.tengah, x.lamanya - 1));
  }

  /// Warna masa subur, hari ovulasinya lebih tua. Null kalau bukan.
  (Color, Color)? _subur(DateTime h) {
    final s = p.haid.subur.where((s) => s.pada(h)).firstOrNull;
    return s == null
        ? null
        : h == s.ovulasi
        ? (Warna.hijauTua, Colors.white)
        : (Warna.ubinHijau, Warna.teks);
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Haid', (context) {
    final x = p.haid, k = x.perkiraan, m = x.berjalan;
    final subur = x.subur.where((s) => !s.ovulasi.isBefore(p.hariIni)).firstOrNull;
    return [
      if (m != null)
        _HariKe(
          p,
          x.kelamaan ? 'Sudah lewat 15 hari' : 'Masih berjalan',
          'Mulai ${tanggalPanjang(m.mulai)}. '
          '${x.kelamaan
              ? 'Sholat dihitung lagi. Tanyakan ke ustazah, ya.'
              : x.kiraSelesai!.isBefore(p.hariIni)
              ? 'Lebih lama dari biasanya.'
              : 'Kira-kira selesai ${tanggalPendek(x.kiraSelesai!)}.'}',
          [
            TombolBesar('Catat hari ini', tap: () => _catat(p.hariIni)),
            TombolBesar('Sudah selesai', utama: false, tap: () => bukaSelesai(context, p)),
          ],
        )
      else
        _KartuMuda(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(k == null ? 'Belum ada catatan' : 'Perkiraan berikutnya', style: isi(15)),
              Text(
                k == null ? 'Mulai dari yang sekarang' : _rentang(k.dari, k.sampai),
                style: judul(30, tebal: 800, warna: Warna.haid),
              ),
              const SizedBox(height: 4),
              Text(
                k == null
                    ? 'Perkiraannya muncul setelah satu catatan.'
                    : p.hariIni.isAfter(k.sampai)
                    ? 'Sudah lewat dari perkiraan. Ini cuma hitungan rata-rata.'
                    : !p.hariIni.isBefore(k.dari)
                    ? 'Hari ini masuk rentangnya. Catat begitu mulai.'
                    : 'Sekitar ${selisihHari(p.hariIni, k.tengah)} hari lagi.',
                style: isi(15),
              ),
              const SizedBox(height: 16),
              TombolBesar(
                'Haid mulai',
                tap: () => bukaLembar<void>(context, 'Haid mulai', _Mulai(p)),
              ),
            ],
          ),
        ),
      const SizedBox(height: 18),
      NavBulan(_bulan, p.hariIni, (b) => setState(() => _bulan = b), depan: true),
      const SizedBox(height: 10),
      Kalender(
        _bulan,
        p.hariIni,
        warna: (h) => x.masaPada(h) != null
            ? (Warna.haid, Colors.white)
            : _subur(h) ?? (Warna.dasar, Warna.teks),
        kira: (h) {
          if (_kira(h)) return (Warna.haidMuda, Warna.teks, Warna.haid);
          final s = _subur(h);
          return s == null ? null : (s.$1, s.$2, Warna.hijauTua);
        },
        tap: (h) => x.masaPada(h) == null
            ? pesan(context, 'Tanggal ini di luar catatan. Tambah lewat Riwayat haid.')
            : _catat(h),
      ),
      const SizedBox(height: 10),
      const Wrap(
        alignment: WrapAlignment.center,
        spacing: 18,
        runSpacing: 6,
        children: [
          Tanda(Warna.haid, 'Tercatat'),
          Tanda(Warna.haidMuda, 'Perkiraan haid', tepi: Warna.haid),
          Tanda(Warna.ubinHijau, 'Masa subur', tepi: Warna.hijauTua),
          Tanda(Warna.hijauTua, 'Ovulasi'),
        ],
      ),
      if (m != null && k != null) ...[
        const SubJudul('Berikutnya'),
        Kartu([
          BarisNilai(
            _rentang(k.dari, k.sampai),
            '',
            ket: x.rataSiklus == null
                ? 'Dari perkiraanmu, ${x.jaraknya} hari'
                : 'Dari rata-rata ${x.jaraknya} hari',
            lambang: const (Gambar.kal, Warna.haidMuda),
          ),
        ]),
      ],
      if (subur != null) ...[
        const SubJudul('Perkiraan masa subur'),
        Kartu([
          BarisNilai(
            _rentang(subur.dari, subur.ovulasi),
            '',
            ket: subur.pada(p.hariIni)
                ? 'Hari ini masuk masa subur. Ovulasi sekitar ${tanggalPendek(subur.ovulasi)}'
                : 'Ovulasi sekitar ${tanggalPendek(subur.ovulasi)}',
            lambang: const (Gambar.kal, Warna.ubinHijau),
          ),
        ]),
      ],
      const SizedBox(height: 14),
      Kartu([
        BarisMenu(
          'Riwayat haid',
          x.masa.isEmpty
              ? 'Belum ada catatan'
              : 'Rata-rata ${x.lamanya} hari, jarak ${x.jaraknya} hari',
          () => buka(context, LayarRiwayatHaid(p)),
          lambang: const (Gambar.grafik, Warna.haidMuda),
        ),
        menuPuasa(context, p),
        BarisMenu(
          'Pengaturan',
          'Alarm, pengingat, privasi',
          () => buka(context, LayarAturHaid(p)),
          lambang: const (Gambar.kunci, Warna.ubinAbu),
        ),
      ]),
      const Keterangan(
        'Haid dan masa subur di sini hitungan rata-rata, jadi bisa meleset beberapa hari. '
        'Bukan nasihat kesehatan dan bukan alat KB.',
      ),
    ];
  });
}

class LayarAturHaid extends StatelessWidget {
  const LayarAturHaid(this.p, {super.key});
  final Pengendali p;

  Future<void> _pin(BuildContext context, bool nyala) async {
    if (nyala && !p.pengaturan.containsKey('pin')) {
      await buka<void>(context, BuatPin(p));
      if (!p.pengaturan.containsKey('pin')) return;
    }
    await p.haid.aturPin(nyala);
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Haid', (context) {
    final x = p.haid;
    return [
      _KartuMuda(
        BarisSakelar(
          'Pakai catatan haid',
          'Sholat yang libur tidak dihitung bolong, dan tapakmu tetap jalan.',
          x.nyala,
          x.nyalakan,
          besar: true,
        ),
      ),
      if (x.nyala) ...[
        const SubJudul('Biasanya'),
        Kartu([
          BarisAtur(
            'Lamanya',
            '${x.biasaLama} hari',
            kurang: x.biasaLama > 1 ? () => x.aturLama(x.biasaLama - 1) : null,
            tambah: x.biasaLama < Haid.palingLama ? () => x.aturLama(x.biasaLama + 1) : null,
          ),
          BarisAtur(
            'Jarak antar haid',
            '${x.biasaJarak} hari',
            ket: 'Dari mulai sampai mulai lagi',
            kurang: x.biasaJarak > 18 ? () => x.aturJarak(x.biasaJarak - 1) : null,
            tambah: x.biasaJarak < 60 ? () => x.aturJarak(x.biasaJarak + 1) : null,
          ),
        ]),
        const Keterangan(
          'Kira-kira saja dulu. Setelah dua kali mencatat, aplikasi memakai rata-ratamu sendiri.',
        ),
        const SubJudul('Pengingat dan privasi'),
        Kartu([
          BarisSakelar(
            'Diamkan alarm sholat',
            'Paling lama sampai hari ke-${Haid.palingLama}',
            x.alarmDiam,
            x.aturAlarmDiam,
          ),
          BarisSakelar(
            'Ingatkan sebelum perkiraan',
            'Dua hari sebelumnya',
            x.ingatMulai,
            x.aturIngatMulai,
          ),
          BarisSakelar(
            'Ingatkan cek selesai',
            'Mulai hari ke-${x.lamanya - 2 < 2 ? 2 : x.lamanya - 2}, sekali sehari',
            x.ingatSelesai,
            x.aturIngatSelesai,
          ),
          BarisSakelar(
            'Samarkan di halaman utama',
            'Ditulis "Libur", tanpa kata haid',
            x.samar,
            x.aturSamar,
          ),
          BarisSakelar(
            'Buka dengan PIN',
            'Menu haid terkunci',
            x.pakaiPin,
            (v) => _pin(context, v),
          ),
        ]),
        const SizedBox(height: 18),
        TombolBesar(
          x.masa.isEmpty ? 'Mulai mencatat' : 'Buka catatan',
          tap: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(builder: (_) => LayarHaid(p)),
          ),
        ),
        if (x.masa.isNotEmpty || x.harian.isNotEmpty) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              if (await yakin(
                context,
                'Hapus semua catatan haid?',
                'Tanggal, keluhan, dan catatannya hilang dan tidak bisa dikembalikan.',
                'Hapus semua',
              )) {
                await x.hapusSemua();
              }
            },
            child: Text(
              'Hapus semua catatan haid',
              style: isi(15, tebal: 700, warna: const Color(0xFFA63A17)),
            ),
          ),
        ],
      ] else
        const Keterangan(
          'Catatannya cuma ada di HP ini. Kalau dimatikan lagi, catatan lama tetap tersimpan.',
        ),
    ];
  });
}

/// Pilihan hari dan waktu sholat, dipakai saat mulai dan selesai.
class _HariWaktu extends StatelessWidget {
  const _HariWaktu(
    this.p, {
    required this.tanyaHari,
    required this.hari,
    required this.waktu,
    required this.lain,
    required this.ubah,
  });
  final Pengendali p;
  final String tanyaHari;
  final DateTime hari;
  final Waktu waktu;

  /// Memilih tanggal selain hari ini dan kemarin.
  final bool lain;
  final void Function(DateTime, Waktu, {required bool lain}) ubah;

  /// Waktu sholat terakhir yang sudah masuk di hari itu.
  static Waktu terakhir(Pengendali p, DateTime h) {
    final j = p.jadwal(h);
    if (j == null) return h == p.hariIni ? Waktu.subuh : Waktu.isya;
    return Waktu.values.lastWhere(
      (w) => !j.masuk[w]!.isAfter(p.sekarang()),
      orElse: () => Waktu.subuh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final batas = terakhir(p, hari);
    void pilih(DateTime h, {required bool lain}) {
      final b = terakhir(p, h);
      ubah(h, waktu.index > b.index ? b : waktu, lain: lain);
    }

    final kemarin = tambahHari(p.hariIni, -1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          tanyaHari,
          Pilihanku(
            const [0, 1, 2],
            (i) => const ['Hari ini', 'Kemarin', 'Pilih tanggal'][i],
            aktif: (i) => switch (i) {
              0 => !lain && hari == p.hariIni,
              1 => !lain && hari == kemarin,
              _ => lain,
            },
            tap: (i) => pilih(
              i == 0
                  ? p.hariIni
                  : i == 1
                  ? kemarin
                  : hari,
              lain: i == 2,
            ),
          ),
        ),
        if (lain) ...[
          PilihTanggal(p, hari, (h) => pilih(h, lain: true)),
          const SizedBox(height: 18),
        ],
        Bagian(
          'Di waktu',
          Pilihanku(
            Waktu.values.where((w) => w.index <= batas.index),
            (w) => w.nama(hari),
            aktif: (w) => w == waktu,
            tap: (w) => ubah(hari, w, lain: lain),
          ),
        ),
      ],
    );
  }
}

/// Kalender untuk memilih satu tanggal yang sudah lewat.
class PilihTanggal extends StatefulWidget {
  const PilihTanggal(this.p, this.nilai, this.tap, {super.key});
  final Pengendali p;
  final DateTime nilai;
  final ValueChanged<DateTime> tap;

  @override
  State<PilihTanggal> createState() => _PilihTanggalState();
}

class _PilihTanggalState extends State<PilihTanggal> {
  late DateTime _bulan = DateTime(widget.nilai.year, widget.nilai.month);

  @override
  Widget build(BuildContext context) => Column(
    children: [
      NavBulan(_bulan, widget.p.hariIni, (b) => setState(() => _bulan = b)),
      const SizedBox(height: 10),
      Kalender(
        _bulan,
        widget.p.hariIni,
        dipilih: widget.nilai,
        warna: (h) => h == widget.nilai ? (Warna.kuning, Warna.teks) : (Warna.dasar, Warna.teks),
        tap: widget.tap,
      ),
    ],
  );
}

/// Kotak pesan di dalam lembar.
class _Pesan extends StatelessWidget {
  const _Pesan(this.judulnya, this.ket, this.warna);
  final String judulnya, ket;
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: warna, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(judulnya, style: isi(16, tebal: 700)),
        if (ket.isNotEmpty) Text(ket, style: isi(15)),
      ],
    ),
  );
}

class _Mulai extends StatefulWidget {
  const _Mulai(this.p);
  final Pengendali p;

  @override
  State<_Mulai> createState() => _MulaiState();
}

class _MulaiState extends State<_Mulai> {
  Pengendali get p => widget.p;
  late DateTime _h = p.hariIni;
  late Waktu _w = _HariWaktu.terakhir(p, _h);
  bool _lain = false;

  /// Null berarti ikut catatan sholatnya.
  bool? _pilihSudah;

  bool get _tercatat => p.catatan.containsKey('${kunciTanggal(_h)}/${_w.index}');
  bool get _sudah => _pilihSudah ?? true;

  Future<void> _simpan() async {
    final nav = Navigator.of(context);
    await p.haid.simpanMasa(_h, null, mulaiWaktu: _w);
    if (!_sudah && !_tercatat) await p.ubahQadha(_w, (p.qadha[_w.index] ?? 0) + 1);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final salah = p.haid.tolak(_h, null);
    final nama = _w.nama(_h);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HariWaktu(
          p,
          tanyaHari: 'Kapan',
          hari: _h,
          waktu: _w,
          lain: _lain,
          ubah: (h, w, {required lain}) => setState(() {
            _h = h;
            _w = w;
            _lain = lain;
          }),
        ),
        if (!_tercatat)
          Bagian(
            '$nama waktu itu sudah dikerjakan?',
            Pilihanku(
              const [true, false],
              (x) => x ? 'Sudah' : 'Belum',
              aktif: (x) => x == _sudah,
              tap: (x) => setState(() => _pilihSudah = x),
            ),
          ),
        if (salah != null)
          _Pesan('Tanggalnya belum bisa dipakai', salah, Warna.ubinOranye)
        else
          Text(
            !_sudah && !_tercatat
                ? 'Satu $nama masuk daftar qadha. Kalau ragu hukumnya, tanyakan ke ustazah.'
                : p.haid.alarmDiam
                ? 'Alarm sholat didiamkan sampai kamu catat selesai, paling lama 15 hari.'
                : 'Alarm sholat tetap berbunyi. Bisa didiamkan di Pengaturan.',
            style: isi(15, warna: Warna.teksRedup),
          ),
        const SizedBox(height: 18),
        TombolBesar('Simpan', tap: salah == null ? _simpan : null),
      ],
    );
  }
}

class _Selesai extends StatefulWidget {
  const _Selesai(this.p);
  final Pengendali p;

  @override
  State<_Selesai> createState() => _SelesaiState();
}

class _SelesaiState extends State<_Selesai> {
  Pengendali get p => widget.p;
  late final Masa _m = p.haid.berjalan!;
  late DateTime _h = p.hariIni;
  late Waktu _w = _HariWaktu.terakhir(p, _h);
  bool _lain = false;

  Future<void> _simpan() async {
    final nav = Navigator.of(context);
    await p.haid.simpanMasa(_m.mulai, _h, id: _m.id, mulaiWaktu: _m.mulaiWaktu, selesaiWaktu: _w);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final salah =
        p.haid.tolak(_m.mulai, _h, id: _m.id) ??
        (_h == _m.mulai && _m.mulaiWaktu != null && _w.index < _m.mulaiWaktu!.index
            ? 'Selesainya sebelum mulai.'
            : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HariWaktu(
          p,
          tanyaHari: 'Suci sejak',
          hari: _h,
          waktu: _w,
          lain: _lain,
          ubah: (h, w, {required lain}) => setState(() {
            _h = h;
            _w = w;
            _lain = lain;
          }),
        ),
        salah != null
            ? _Pesan('Tanggalnya belum bisa dipakai', salah, Warna.ubinOranye)
            : _Pesan(
                'Sholat dihitung lagi mulai ${_w.nama(_h)}',
                'Setelah mandi wajib. Alarm sholat ikut menyala lagi.',
                Warna.hijauMuda,
              ),
        const SizedBox(height: 18),
        TombolBesar('Simpan', tap: salah == null ? _simpan : null),
        const SizedBox(height: 8),
        TombolBesar('Masih ragu, cek besok', utama: false, tap: () => Navigator.pop(context)),
      ],
    );
  }
}

class _Harian extends StatefulWidget {
  const _Harian(this.p, this.h);
  final Pengendali p;
  final DateTime h;

  @override
  State<_Harian> createState() => _HarianState();
}

class _HarianState extends State<_Harian> {
  Pengendali get p => widget.p;
  late final _awal = p.haid.harian[kunciTanggal(widget.h)] ?? const HarianHaid();
  late Deras? _deras = _awal.deras;
  late final Set<String> _keluhan = {..._awal.keluhan};
  late int? _suasana = _awal.suasana;
  late final _t = TextEditingController(text: _awal.isi);

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = p.haid.masaPada(widget.h);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (m != null) ...[
          Text(
            'Hari ke-${selisihHari(m.mulai, widget.h) + 1}',
            style: isi(15, warna: Warna.teksRedup),
          ),
          const SizedBox(height: 14),
        ],
        Bagian(
          'Derasnya',
          Pilihanku(
            Deras.values,
            (x) => x.nama,
            aktif: (x) => x == _deras,
            tap: (x) => setState(() => _deras = _deras == x ? null : x),
          ),
        ),
        Bagian(
          'Keluhan',
          Pilihanku(
            Haid.pilihanKeluhan,
            (x) => x,
            aktif: _keluhan.contains,
            tap: (x) => setState(() => _keluhan.remove(x) || _keluhan.add(x)),
          ),
        ),
        Bagian(
          'Suasana hati',
          Pilihanku(
            [for (var i = namaSuasana.length - 1; i >= 0; i--) i],
            (i) => namaSuasana[i],
            aktif: (i) => i == _suasana,
            tap: (i) => setState(() => _suasana = _suasana == i ? null : i),
          ),
        ),
        Bagian('Catatan', Isian(_t, petunjuk: 'Kalau ada yang mau diingat', panjang: 200)),
        TombolBesar(
          'Simpan',
          tap: () async {
            final nav = Navigator.of(context);
            await p.haid.simpanHarian(
              widget.h,
              HarianHaid(deras: _deras, keluhan: _keluhan, suasana: _suasana, isi: _t.text.trim()),
            );
            nav.pop();
          },
        ),
      ],
    );
  }
}

class LayarRiwayatHaid extends StatelessWidget {
  const LayarRiwayatHaid(this.p, {super.key});
  final Pengendali p;

  static const _urutan = [
    'pertama', 'kedua', 'ketiga', 'keempat', 'kelima', 'keenam', 'ketujuh', //
  ];
  static String _hari(int n) => n <= _urutan.length ? _urutan[n - 1] : 'ke-$n';

  @override
  Widget build(BuildContext context) => Halaman(p, 'Riwayat haid', (context) {
    final x = p.haid, s = x.siklus;
    final selesai = x.masa.where((m) => m.selesai != null).take(6).length;
    Widget angka(String nama, String nilai, String ket) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: Warna.haidMuda, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(nama, style: isi(14)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(nilai, style: judul(32, tebal: 800, warna: Warna.haid)),
            ),
            Text(ket, style: isi(14)),
          ],
        ),
      ),
    );
    return [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            angka(
              'Rata-rata lama',
              '${x.lamanya} hari',
              selesai == 0 ? 'Dari perkiraanmu' : 'Dari $selesai kali haid',
            ),
            const SizedBox(width: 10),
            angka(
              'Rata-rata jarak',
              '${x.jaraknya} hari',
              s.isEmpty ? 'Dari perkiraanmu' : 'Paling pendek ${s.reduce((a, b) => a < b ? a : b)}',
            ),
          ],
        ),
      ),
      const SubJudul('Tiap haid'),
      if (x.masa.isEmpty)
        const Keterangan('Belum ada catatan.')
      else
        Kartu([
          for (final (i, m) in x.masa.take(12).indexed)
            _barisMasa(context, m, i == 0 ? null : selisihHari(m.mulai, x.masa[i - 1].mulai)),
        ]),
      if (x.seringMuncul.isNotEmpty) ...[
        const SubJudul('Yang sering muncul'),
        Kartu([
          for (final (nama, kali, hari) in x.seringMuncul)
            BarisNilai(nama, '$kali kali', ket: 'Biasanya hari ${hari.map(_hari).join(' dan ')}'),
        ]),
      ],
      if (x.masa.isNotEmpty)
        const Keterangan('Ketuk satu baris untuk mengubah tanggal atau menghapusnya.'),
      const SizedBox(height: 8),
      TombolBesar(
        'Tambah yang sudah lewat',
        utama: false,
        tambah: true,
        tap: () => bukaLembar<void>(context, 'Tambah haid', _UbahMasa(p, null)),
      ),
    ];
  });

  Widget _barisMasa(BuildContext context, Masa m, int? jarak) {
    final n = p.haid.lama(m);
    return InkWell(
      onTap: () => bukaLembar<void>(context, 'Ubah haid', _UbahMasa(p, m)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(tanggalPendek(m.mulai), style: isi(16, tebal: 700))),
                Text('$n hari', style: isi(16, tebal: 700)),
              ],
            ),
            const SizedBox(height: 6),
            Batang(n / (jarak ?? p.haid.jaraknya), Warna.haid, dasar: Warna.haidMuda),
            const SizedBox(height: 6),
            Text(
              m.selesai == null
                  ? 'Masih berjalan'
                  : jarak == null
                  ? 'Yang terakhir'
                  : 'Jarak ke berikutnya $jarak hari',
              style: isi(14, warna: Warna.teksRedup),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mengubah tanggal satu masa, atau menambah yang sudah lewat kalau [m] null.
class _UbahMasa extends StatefulWidget {
  const _UbahMasa(this.p, this.m);
  final Pengendali p;
  final Masa? m;

  @override
  State<_UbahMasa> createState() => _UbahMasaState();
}

class _UbahMasaState extends State<_UbahMasa> {
  Pengendali get p => widget.p;
  Masa? get m => widget.m;
  late DateTime _mulai = m?.mulai ?? tambahHari(p.hariIni, -p.haid.jaraknya);
  late DateTime? _selesai = m == null ? tambahHari(_mulai, p.haid.lamanya - 1) : m!.selesai;
  int _yang = 0;

  Future<void> _simpan() async {
    final nav = Navigator.of(context);
    await p.haid.simpanMasa(
      _mulai,
      _selesai,
      id: m?.id,
      // Waktu sholatnya tetap berlaku selama tanggalnya tidak diganti.
      mulaiWaktu: _mulai == m?.mulai ? m?.mulaiWaktu : null,
      selesaiWaktu: _selesai != null && _selesai == m?.selesai ? m?.selesaiWaktu : null,
    );
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final salah = p.haid.tolak(_mulai, _selesai, id: m?.id);
    final s = _selesai;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s != null)
          Segmen(
            ['Mulai ${tanggalPendek(_mulai)}', 'Selesai ${tanggalPendek(s)}'],
            _yang,
            (i) => setState(() => _yang = i),
          )
        else
          Text('Mulai ${tanggalPanjang(_mulai)}, masih berjalan', style: isi(15)),
        const SizedBox(height: 14),
        PilihTanggal(
          key: ValueKey(_yang),
          p,
          _yang == 0 ? _mulai : s!,
          (h) => setState(() => _yang == 0 ? _mulai = h : _selesai = h),
        ),
        const SizedBox(height: 14),
        if (salah != null) ...[
          _Pesan('Tanggalnya belum bisa dipakai', salah, Warna.ubinOranye),
          const SizedBox(height: 14),
        ],
        TombolBesar('Simpan', tap: salah == null ? _simpan : null),
        if (m != null) ...[
          const SizedBox(height: 8),
          TombolBesar(
            'Hapus catatan ini',
            utama: false,
            tap: () async {
              final nav = Navigator.of(context);
              if (await yakin(
                context,
                'Hapus catatan ${tanggalPendek(m!.mulai)}?',
                'Hari-harinya dihitung seperti biasa lagi.',
                'Hapus',
              )) {
                await p.haid.hapusMasa(m!.id);
                nav.pop();
              }
            },
          ),
        ],
      ],
    );
  }
}

class LayarQadhaPuasa extends StatelessWidget {
  const LayarQadhaPuasa(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Qadha puasa', (context) {
    final x = p.haid, h = p.hariIni;
    final ganti = x.gantiPuasa.toList()..sort((a, b) => b.compareTo(a));
    final n = ganti.length, tgl = kunciTanggal(h);
    final ramadan = ramadanBerikutnya(h);
    final minggu = (selisihHari(h, ramadan) / 7).round();
    return [
      KartuHijau(
        atas: 'Belum diganti',
        besar: '${x.sisaPuasa} hari',
        bawah: x.hutangPuasa == 0
            ? 'Isi dulu jumlah hutangnya di bawah.'
            : n >= x.hutangPuasa
            ? 'Lunas. Alhamdulillah.'
            : 'Sudah diganti $n dari ${x.hutangPuasa} hari',
        isinya: x.hutangPuasa == 0
            ? null
            : Batang(n / x.hutangPuasa, Warna.kuning, dasar: const Color(0xFF0A2A23)),
      ),
      const SizedBox(height: 14),
      Kartu([
        BarisAtur(
          'Hutang puasa',
          '${x.hutangPuasa} hari',
          ket: 'Dari Ramadan',
          kurang: x.hutangPuasa > 0 ? () => x.aturHutangPuasa(x.hutangPuasa - 1) : null,
          tambah: x.hutangPuasa < 99 ? () => x.aturHutangPuasa(x.hutangPuasa + 1) : null,
        ),
      ]),
      SubJudul(
        'Sudah diganti',
        aksi: 'Tanggal lain',
        tap: () => bukaLembar<void>(context, 'Puasa qadha tanggal berapa?', _TanggalPuasa(p)),
      ),
      if (ganti.isEmpty)
        const Keterangan('Belum ada. Satu hari dulu juga berarti.')
      else
        Kartu([
          for (final t in ganti)
            BarisNilai(
              tanggalPanjang(DateTime.parse(t)),
              '',
              kanan: TombolBulat(
                Bentuk.silang,
                'Hapus ${tanggalPendek(DateTime.parse(t))}',
                () => x.catatGantiPuasa(DateTime.parse(t), false),
                latar: Colors.transparent,
              ),
            ),
        ]),
      const SizedBox(height: 18),
      Bagian(
        'Ingatkan puasa',
        Pilihanku(
          List.generate(7, (i) => i),
          (i) => namaHari[i],
          aktif: (i) => x.hariPuasa & (1 << i) != 0,
          tap: (i) => x.aturHariPuasa(x.hariPuasa ^ (1 << i)),
        ),
      ),
      Text(
        'Malam sebelumnya kamu diingatkan, dan harinya masuk ke jadwal selama masih ada hutang.',
        style: isi(15, warna: Warna.teksRedup),
      ),
      const SizedBox(height: 18),
      _Pesan(
        'Ramadan berikutnya sekitar ${tanggalPendek(ramadan)}',
        'Kurang lebih $minggu minggu lagi. Tanggal pastinya menunggu penetapan.',
        Warna.ubinKuning,
      ),
      const SizedBox(height: 18),
      TombolBesar(
        x.gantiPuasa.contains(tgl) ? 'Hari ini sudah tercatat' : 'Hari ini sudah puasa qadha',
        tap: x.gantiPuasa.contains(tgl) || x.sedang || x.sisaPuasa == 0
            ? null
            : () => x.catatGantiPuasa(h, true),
      ),
    ];
  });
}

class _TanggalPuasa extends StatefulWidget {
  const _TanggalPuasa(this.p);
  final Pengendali p;

  @override
  State<_TanggalPuasa> createState() => _TanggalPuasaState();
}

class _TanggalPuasaState extends State<_TanggalPuasa> {
  late DateTime _h = tambahHari(widget.p.hariIni, -1);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PilihTanggal(widget.p, _h, (h) => setState(() => _h = h)),
      const SizedBox(height: 18),
      TombolBesar(
        'Simpan ${tanggalPendek(_h)}',
        tap: () async {
          final nav = Navigator.of(context);
          await widget.p.haid.catatGantiPuasa(_h, true);
          nav.pop();
        },
      ),
    ],
  );
}
