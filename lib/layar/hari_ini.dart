import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'belajar.dart';
import 'catat_uang.dart';
import 'catatan.dart';
import 'curah.dart';
import 'foto_impian.dart';
import 'izin.dart';
import 'kebiasaan.dart';
import 'laporan.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'lokasi.dart';
import 'minggu.dart';
import 'notifikasi.dart';
import 'popup.dart';
import 'profil.dart';
import 'sholat.dart';
import 'umum.dart';

/// Bagian halaman utama yang bisa dimatikan. Namanya dipakai di pengaturan `beranda_mati`.
enum BagianUtama {
  catatan('Catatanku', 'Tulisan yang kamu sematkan'),
  uang('Uang hari ini', 'Sisa aman dan pengeluaran terbesar'),
  jadwal('Jadwalmu', 'Sholat, kebiasaan, dan kegiatan'),
  belajar('Jadwal belajar', 'Tiga sesi terdekat'),
  impian('Impian utama', 'Kemajuan tabungannya');

  const BagianUtama(this.nama, this.ket);
  final String nama, ket;
}

Set<String> bagianMati(Pengendali p) =>
    (p.pengaturan['beranda_mati'] ?? '').split(',').where((s) => s.isNotEmpty).toSet();

class LayarHariIni extends StatefulWidget {
  const LayarHariIni(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarHariIni> createState() => _LayarHariIniState();
}

class _LayarHariIniState extends State<LayarHariIni> {
  /// Baris yang pilihannya sedang terbuka: `w` untuk sholat, `k` untuk kebiasaan.
  String? _buka;
  Timer? _detak;

  Pengendali get p => widget.p;

  @override
  void initState() {
    super.initState();
    _detak = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _detak?.cancel();
    super.dispose();
  }

  static const _kunciPuncak = 'puncak_terakhir';
  bool _menunggu = false;

  /// Sekali sehari, dan baru muncul setelah layar lain ditutup.
  void _cekPuncak(int selesai, int total, {required bool terbuka}) {
    final tgl = kunciTanggal(p.hariIni);
    if (selesai < total || !terbuka || _menunggu || p.pengaturan[_kunciPuncak] == tgl) return;
    _menunggu = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await p.simpanPengaturan(_kunciPuncak, tgl);
      _menunggu = false;
      if (!mounted) return;
      final tulis = await popup<bool>(
        context,
        'Sampai puncak',
        '$selesai dari $total tapak hari ini. Besok mulai lagi dari bawah, pelan-pelan saja.',
        atas: const GambarPuncak(),
        tombol: const [
          ('Tulis curah pikiran', true, GayaTombol.utama),
          ('Tutup', false, GayaTombol.biasa),
        ],
      );
      if (tulis == true && mounted) await buka(context, TulisCurah(p));
    });
  }

  bool get _adaLatihan => p.diri.jadwalLatihan(p.hariIni) || p.diri.sudahLatihan(p.hariIni);

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final terbuka = ModalRoute.isCurrentOf(context) ?? true;
        final h = p.hariIni;
        final jadwal = p.jadwal(h);
        final tgl = kunciTanggal(h);
        final baris = <(DateTime, Widget)>[
          if (jadwal != null)
            for (final w in Waktu.values)
              if (!p.haid.sedang || p.catatan.containsKey('$tgl/${w.index}'))
                (jadwal.masuk[w]!, _sholat(w, jadwal.masuk[w]!)),
          for (final k in p.kebiasaanHariIni)
            (k.jamnya(h, jadwal) ?? tambahHari(h, 1), _kebiasaan(k)),
          for (final k in p.diri.kegiatanPada(h))
            (
              k.menit == null
                  ? tambahHari(h, 1)
                  : DateTime(h.year, h.month, h.day, k.menit! ~/ 60, k.menit! % 60),
              _kegiatan(k),
            ),
          if (_adaLatihan) (DateTime(h.year, h.month, h.day, 16, 30), _latihan()),
          (DateTime(h.year, h.month, h.day, 21, 30), _curah()),
        ]..sort((a, b) => a.$1.compareTo(b.$1));
        final kegiatan = p.diri.kegiatanPada(h);
        final selesai =
            p.sholatTercatat(h) +
            p.kebiasaanHariIni.where((k) => p.hasil.containsKey(k.id)).length +
            kegiatan.where((k) => k.selesai).length +
            (p.diri.sudahLatihan(h) ? 1 : 0) +
            (p.diri.curah.containsKey(tgl) ? 1 : 0);
        final total =
            1 +
            p.wajibDihitung(h) +
            p.kebiasaanHariIni.length +
            kegiatan.length +
            (_adaLatihan ? 1 : 0);
        _cekPuncak(selesai, total, terbuka: terbuka);
        final nama = p.nama ?? '';
        final mati = bagianMati(p);
        bool nyala(BagianUtama b) => !mati.contains(b.name);

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${namaHari[h.weekday - 1]}, ${h.day} ${namaBulan[h.month - 1]}',
                        style: isi(15, tebal: 500, warna: Warna.teksRedup),
                      ),
                      Text(nama.isEmpty ? 'Halo' : 'Halo, $nama', style: judul(28)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _Lonceng(p),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Profil',
                  onPressed: () => buka(context, LayarProfil(p)),
                  style: IconButton.styleFrom(
                    backgroundColor: Warna.hijauTua,
                    foregroundColor: Warna.kuning,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: nama.isEmpty
                      ? const Icon(Icons.person_outline)
                      : Text(
                          nama.characters.first.toUpperCase(),
                          style: judul(22, tebal: 800, warna: Warna.kuning),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (p.lokasi != null && p.izin?.lengkap == false) ...[
              PeringatanIzin(() => bukaLembar<void>(context, 'Izin alarm', LembarIzin(p))),
              const SizedBox(height: 12),
            ],
            if (p.lokasi != null && !p.alarmSholat) ...[AlarmMati(p), const SizedBox(height: 12)],
            if (p.lokasi == null)
              Sambutan(() => bukaLembar<void>(context, 'Lokasi', PilihLokasi(p)))
            else
              _Puncak(selesai, total),
            if (nyala(BagianUtama.catatan)) ..._catatan(),
            if (nyala(BagianUtama.uang)) ..._uang(),
            if (nyala(BagianUtama.jadwal)) ...[
              _Judul('Jadwalmu', [
                ('Minggu ini', false, () => buka(context, LayarMinggu(p))),
                (
                  'Tambah',
                  true,
                  () => bukaLembar<void>(context, 'Tambah ke jadwal', TambahJadwal(p, h)),
                ),
              ]),
              Kartu([for (final b in baris) b.$2]),
            ],
            if (nyala(BagianUtama.belajar)) ..._belajar(),
            if (nyala(BagianUtama.impian) && p.diri.utama != null) _impian(p.diri.utama!),
            const SizedBox(height: 18),
            TombolBesar(
              'Atur isi halaman ini',
              utama: false,
              tap: () => bukaLembar<void>(context, 'Isi halaman Hari ini', AturBeranda(p)),
            ),
          ],
        );
      },
    ),
  );

  List<Widget> _catatan() {
    final semat = p.diri.disematkan;
    return [
      _Judul('Catatanku', [
        ('Semua', false, () => buka(context, LayarCurah(p))),
        ('Tulis', true, () => buka(context, TulisCurah(p))),
      ]),
      if (semat.isEmpty)
        Kotak(
          Text(
            'Buka salah satu tulisanmu, lalu sematkan supaya terlihat di sini.',
            style: isi(15, warna: Warna.teksRedup),
          ),
        ),
      for (final (i, c) in semat.indexed) ...[
        if (i > 0) const SizedBox(height: 10),
        KartuCatatan(
          c,
          besar: true,
          tanggalDiAtas: true,
          tap: () => buka(context, BukaCatatan(p, c.tanggal)),
        ),
      ],
    ];
  }

  List<Widget> _uang() {
    final u = p.uang;
    final keluar = u.antara(p.hariIni, p.hariIni).where((t) => t.pengeluaran).toList()
      ..sort((a, b) => b.jumlah.compareTo(a.jumlah));
    final jumlah = keluar.fold<int>(0, (a, t) => a + t.jumlah);
    final lewat = u.sisaAman < 0;
    Widget angka(String nama, String nilai, TextStyle gaya, CrossAxisAlignment rata) => Column(
      crossAxisAlignment: rata,
      children: [
        Text(nama, style: isi(14, warna: Warna.teksRedup)),
        Text(nilai, style: gaya),
      ],
    );
    return [
      _Judul('Uang hari ini', [
        ('Laporan', false, () => buka(context, LayarLaporan(p, harian: true))),
        ('Catat', true, () => buka(context, CatatKeluar(p))),
      ]),
      Kotak(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 16,
              runSpacing: 8,
              children: [
                if (u.adaJatah)
                  angka(
                    lewat ? 'Lewat dari jatah' : 'Sisa aman',
                    rupiah(u.sisaAman.abs()),
                    judul(30, tebal: 800),
                    CrossAxisAlignment.start,
                  ),
                angka(
                  'Sudah keluar',
                  rupiah(jumlah),
                  isi(18, tebal: 700),
                  CrossAxisAlignment.start,
                ),
              ],
            ),
            if (u.adaJatah) ...[
              const SizedBox(height: 12),
              Batang(
                u.jatahHarian == 0 ? 1 : u.terpakaiHariIni / u.jatahHarian,
                lewat ? Warna.oranye : Warna.kuning,
              ),
            ],
            const SizedBox(height: 6),
            if (keluar.isEmpty)
              Text('Belum ada pengeluaran hari ini.', style: isi(15, warna: Warna.teksRedup)),
            for (final (i, t) in keluar.take(3).indexed) ...[
              if (i > 0) const Divider(height: 1, color: Warna.garis),
              barisTransaksi(context, p, t, tanpaHari: true),
            ],
            if (keluar.length > 3)
              Text('${keluar.length - 3} pengeluaran lain', style: isi(14, warna: Warna.teksRedup)),
          ],
        ),
      ),
    ];
  }

  List<Widget> _belajar() => [
    _Judul('Jadwal belajar', [
      ('Tambah', true, () => bukaLembar<void>(context, 'Tambah jadwal belajar', TambahBelajar(p))),
    ]),
    DaftarBelajar(p),
  ];

  Widget _impian(Impian i) =>
      Padding(padding: const EdgeInsets.only(top: 18), child: KartuImpian(p, i));

  Widget _sholat(Waktu w, DateTime masuk) {
    final s = p.catatan['${kunciTanggal(p.hariIni)}/${w.index}'];
    final nanti = masuk.isAfter(p.sekarang());
    final kunci = 'w${w.index}';
    return _Baris(
      nama: w.nama(p.hariIni),
      ket: jam(masuk),
      selesai: s != null,
      kiri: w.index.isEven,
      label: s?.nama ?? (nanti ? null : 'Catat'),
      warna: warnaStatus[s],
      tap: () => setState(() => _buka = _buka == kunci ? null : kunci),
      pilihan: _buka != kunci
          ? null
          : PilihStatus(s, (o) {
              setState(() => _buka = null);
              p.catat(w, o, hari: p.hariIni);
            }),
    );
  }

  Widget _kegiatan(Kegiatan k) => _Baris(
    nama: k.nama,
    ket: k.menit == null ? 'Kapan saja' : 'Jam ${jamMenit(k.menit!)}',
    selesai: k.selesai,
    kiri: k.id.isOdd,
    label: k.selesai ? 'Beres' : 'Selesai',
    warna: k.selesai ? Warna.kuning : null,
    buka: () => bukaLembar<void>(context, 'Ubah kegiatan', IsiKegiatan(p, p.hariIni, k: k)),
    tap: () => p.diri.ubahKegiatan(k, {'selesai': k.selesai ? 0 : 1}),
  );

  Widget _latihan() {
    final sudah = p.diri.sudahLatihan(p.hariIni);
    final g = p.diri.gerakanAktif.firstOrNull;
    return _Baris(
      nama: 'Workout',
      ket: g == null ? 'Latihan ringan' : '${g.nama} ${g.target} ${g.satuan}',
      selesai: sudah,
      kiri: true,
      label: sudah ? 'Beres' : 'Mulai',
      warna: sudah ? Warna.kuning : null,
      buka: () => buka(context, LayarLatihan(p)),
      tap: () => buka(context, sudah || g == null ? LayarLatihan(p) : SesiLatihan(p)),
    );
  }

  Widget _curah() {
    final c = p.diri.curah[kunciTanggal(p.hariIni)];
    return _Baris(
      nama: 'Curah pikiran',
      ket: 'Sebelum tidur',
      selesai: c != null,
      kiri: false,
      label: c == null ? 'Tulis' : 'Beres',
      warna: c == null ? null : Warna.kuning,
      buka: () => buka(context, LayarCurah(p)),
      tap: () => buka(context, TulisCurah(p)),
    );
  }

  /// Sekali bolong tidak apa-apa, besoknya diajak versi ringannya dulu.
  bool _bolongKemarin(Kebiasaan k) {
    final h = tambahHari(p.hariIni, -1);
    return k.ringan.isNotEmpty &&
        k.pada(h) &&
        p.semuaHasil.values.any((x) => x.containsKey(k.id)) &&
        !(p.semuaHasil[kunciTanggal(h)]?.containsKey(k.id) ?? false);
  }

  Widget _kebiasaan(Kebiasaan k) {
    final h = p.hasil[k.id];
    final kunci = 'k${k.id}';
    void catat(Hasil? x) {
      setState(() => _buka = null);
      p.catatKebiasaan(p.hariIni, k, x);
    }

    return _Baris(
      nama: k.judul,
      ket: h == null && _bolongKemarin(k) ? 'Kemarin bolong. ${k.ringan} juga cukup.' : k.kapan,
      selesai: h != null,
      kiri: k.id!.isOdd,
      label: h == null ? 'Selesai' : (h.ringan ? 'Versi ringan' : 'Beres'),
      warna: h == null ? null : (h.ringan ? Warna.hijauMuda : Warna.kuning),
      buka: () => bukaKebiasaan(context, p, k.id!),
      tap: () {
        if (h != null) {
          catat(null);
        } else if (k.ringan.isEmpty) {
          catat(Hasil(k.target));
        } else {
          setState(() => _buka = _buka == kunci ? null : kunci);
        }
      },
      pilihan: _buka != kunci
          ? null
          : TigaPilihan([
              (
                k.takaran.isEmpty ? 'Penuh' : 'Penuh, ${k.takaran}',
                Warna.dasar,
                () => catat(Hasil(k.target)),
              ),
              (k.ringan, Warna.dasar, () => catat(const Hasil(0, ringan: true))),
            ]),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.teks, this.aksi);
  final String teks;

  /// Nama, pakai tanda tambah atau tidak, dan yang dilakukan.
  final List<(String, bool, VoidCallback)> aksi;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 4),
    child: Row(
      children: [
        Expanded(child: Text(teks, style: isi(17, tebal: 700))),
        for (final (nama, tambah, tap) in aksi)
          TextButton.icon(
            onPressed: tap,
            icon: tambah ? const Ikon(Bentuk.tambah, size: 20) : null,
            label: Text(nama, style: isi(15, tebal: 700)),
          ),
      ],
    ),
  );
}

class AturBeranda extends StatelessWidget {
  const AturBeranda(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: p,
    builder: (context, _) {
      final mati = bagianMati(p);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Matikan yang tidak kamu perlukan.', style: isi(15, warna: Warna.teksRedup)),
          const SizedBox(height: 12),
          Kartu([
            for (final b in BagianUtama.values)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(b.nama, style: isi(16, tebal: 700)),
                subtitle: Text(b.ket, style: isi(14, warna: Warna.teksRedup)),
                activeTrackColor: Warna.hijau,
                value: !mati.contains(b.name),
                onChanged: (v) {
                  final m = {...mati};
                  v ? m.remove(b.name) : m.add(b.name);
                  p.simpanPengaturan('beranda_mati', m.isEmpty ? null : m.join(','));
                },
              ),
          ]),
          const SizedBox(height: 14),
          TombolBesar('Selesai', tap: () => Navigator.pop(context)),
        ],
      );
    },
  );
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.nama,
    required this.ket,
    required this.selesai,
    required this.kiri,
    required this.label,
    required this.warna,
    required this.tap,
    this.buka,
    this.pilihan,
  });
  final String nama, ket;
  final bool selesai, kiri;

  /// Null berarti belum waktunya, jadi tanpa tombol.
  final String? label;
  final Color? warna;
  final VoidCallback tap;
  final VoidCallback? buka;
  final Widget? pilihan;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 30,
              child: CustomPaint(
                painter: _Tapak(selesai ? Warna.kuning : const Color(0xFFC3D3C9), kiri ? -14 : 14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: buka,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nama, style: isi(16, tebal: 700)),
                      Text(ket, style: isi(14, warna: Warna.teksRedup)),
                    ],
                  ),
                ),
              ),
            ),
            if (label != null)
              FilledButton(
                onPressed: tap,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(92, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: warna ?? Warna.hijauTua,
                  foregroundColor: warna == null ? Colors.white : Warna.teks,
                ),
                child: Text(label!, style: isi(14, tebal: 700)),
              ),
          ],
        ),
      ),
      ?pilihan,
    ],
  );
}

void _gambarTapak(Canvas c, Offset o, double derajat, double skala, Color warna) {
  final cat = Paint()..color = warna;
  c
    ..save()
    ..translate(o.dx, o.dy)
    ..rotate(derajat * pi / 180)
    ..scale(skala)
    ..drawOval(Rect.fromCenter(center: const Offset(0, -4), width: 11, height: 16), cat)
    ..drawOval(Rect.fromCenter(center: const Offset(0, 9), width: 8, height: 8), cat)
    ..restore();
}

class _Tapak extends CustomPainter {
  _Tapak(this.warna, this.putar);
  final Color warna;
  final double putar;

  @override
  void paint(Canvas c, Size s) =>
      _gambarTapak(c, Offset(s.width / 2, s.height / 2), putar, 1.1, warna);

  @override
  bool shouldRepaint(_Tapak l) => l.warna != warna;
}

class _Lonceng extends StatelessWidget {
  const _Lonceng(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final baru = adaNotifBaru(p);
    return IconButton.filled(
      tooltip: baru ? 'Notifikasi, ada yang baru' : 'Notifikasi',
      onPressed: () => buka(context, LayarNotifikasi(p)),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: Warna.teks,
        minimumSize: const Size(48, 48),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Ikon(Bentuk.lonceng, size: 24),
          if (baru)
            Positioned(
              right: -1,
              top: -1,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: Warna.oranye,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Puncak extends StatelessWidget {
  const _Puncak(this.selesai, this.total);
  final int selesai, total;

  @override
  Widget build(BuildContext context) => Container(
    height: 256,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: Warna.hijauTua, borderRadius: BorderRadius.circular(28)),
    child: CustomPaint(
      painter: _Bukit(selesai, total),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 110, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$selesai dari $total tapak', style: judul(28, tebal: 800, warna: Colors.white)),
            const SizedBox(height: 6),
            Text(
              selesai == total
                  ? 'Sampai puncak. Besok lanjut lagi.'
                  : selesai == 0
                  ? 'Mulai dari satu tapak dulu.'
                  : 'Tinggal ${total - selesai} lagi ke puncak.',
              style: isi(15, warna: const Color(0xFFCFE3DA)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Bukit extends CustomPainter {
  _Bukit(this.selesai, this.total);
  final int selesai, total;

  @override
  void paint(Canvas c, Size s) {
    c
      ..scale(s.width / 350, s.height / 256)
      ..translate(0, -40)
      ..drawPath(
        Path()
          ..moveTo(0, 206)
          ..cubicTo(80, 186, 170, 106, 265, 104)
          ..cubicTo(300, 104, 326, 126, 350, 142)
          ..lineTo(350, 296)
          ..lineTo(0, 296)
          ..close(),
        Paint()..color = Warna.hijau,
      );
    final jalan = Path()
      ..moveTo(-10, 286)
      ..cubicTo(120, 282, 214, 268, 200, 236)
      ..cubicTo(186, 204, 112, 204, 150, 178)
      ..cubicTo(188, 152, 246, 160, 262, 112);
    c.drawPath(
      jalan,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3A8A70),
    );
    final puncak = selesai == total;
    c
      ..drawLine(
        const Offset(264, 112),
        const Offset(264, 64),
        Paint()
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white,
      )
      ..drawPath(
        Path()
          ..moveTo(266, 64)
          ..lineTo(296, 74)
          ..lineTo(266, 85)
          ..close(),
        Paint()..color = puncak ? Warna.kuning : Colors.white,
      );
    final m = jalan.computeMetrics().first;
    // Tapak mengecil kalau kegiatannya banyak, supaya tidak bertumpuk.
    final skala = min(1.0, 9 / total);
    for (var i = 0; i < total; i++) {
      final t = m.getTangentForOffset(34 + (m.length - 64) * i / max(1, total - 1))!;
      _gambarTapak(
        c,
        t.position,
        atan2(t.vector.dy, t.vector.dx) * 180 / pi + 90,
        skala,
        i < selesai ? Warna.kuning : Warna.teks,
      );
    }
  }

  @override
  bool shouldRepaint(_Bukit l) => l.selesai != selesai || l.total != total;
}
