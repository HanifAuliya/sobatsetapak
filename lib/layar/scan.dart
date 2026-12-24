import 'dart:io';
import 'dart:isolate';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/nota.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'lembar.dart';
import 'popup.dart';
import 'sholat.dart';
import 'uang.dart';
import 'umum.dart';

Future<List<String>> _baca(String jalur) async {
  final r = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final t = await r.processImage(InputImage.fromFilePath(jalur));
    return barisNota([
      for (final b in t.blocks)
        for (final l in b.lines)
          Potongan(l.text, l.boundingBox.left, l.boundingBox.top, l.boundingBox.bottom),
    ]);
  } finally {
    await r.close();
  }
}

/// Lebar 1.000 piksel cukup untuk membaca nota lagi, dan ukurannya jauh di bawah batas database.
Future<Uint8List?> kecilkanNota(String jalur) => Isolate.run(() {
  final g = img.decodeImage(File(jalur).readAsBytesSync());
  if (g == null) return null;
  final tegak = img.bakeOrientation(g);
  final kecil = tegak.width > 1000 ? img.copyResize(tegak, width: 1000) : tegak;
  final isi = img.encodeJpg(kecil, quality: 70);
  return isi.length > 1200000 ? null : isi;
});

class ScanNota extends StatefulWidget {
  const ScanNota(this.p, {super.key});
  final Pengendali p;

  @override
  State<ScanNota> createState() => _ScanNotaState();
}

class _ScanNotaState extends State<ScanNota> with WidgetsBindingObserver {
  final _ambil = ImagePicker();
  CameraController? _kamera;
  bool _menyala = false, _ditutup = false, _lampu = false;

  /// Alasan kameranya tidak tampil.
  String? _galat;

  /// Foto yang sedang dibaca. Null berarti kameranya yang tampil.
  String? _foto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tertinggal();
    _nyalakan();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _kamera?.dispose();
    super.dispose();
  }

  // Kameranya dilepas selagi aplikasi di belakang supaya aplikasi lain bisa memakainya.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.inactive && _kamera != null) {
      _ditutup = true;
      _lepas();
    } else if (s == AppLifecycleState.resumed && _ditutup) {
      _ditutup = false;
      _nyalakan();
    }
  }

  void _lepas() {
    final k = _kamera;
    setState(() {
      _kamera = null;
      _lampu = false;
    });
    k?.dispose();
  }

  Future<void> _nyalakan() async {
    if (_menyala || _kamera != null) return;
    _menyala = true;
    CameraController? k;
    try {
      final semua = await availableCameras();
      final belakang =
          semua.where((c) => c.lensDirection == CameraLensDirection.back).firstOrNull ??
          semua.firstOrNull;
      if (belakang == null) throw CameraException('kosong', 'Tidak ada kamera');
      k = CameraController(belakang, ResolutionPreset.veryHigh, enableAudio: false);
      await k.initialize();
      await k.lockCaptureOrientation(DeviceOrientation.portraitUp);
      await k.setFlashMode(FlashMode.off);
      if (!mounted) return await k.dispose();
      setState(() {
        _kamera = k;
        _galat = null;
      });
    } catch (e) {
      await k?.dispose();
      final ditolak = e is CameraException && e.code.contains('AccessDenied');
      if (mounted) {
        setState(
          () => _galat = ditolak
              ? 'Kameranya belum diizinkan. Ketuk tombol kuning untuk mencoba lagi, atau '
                    'izinkan di Pengaturan HP, Aplikasi, Sobat Setapak, Izin.'
              : 'Kameranya tidak bisa dibuka. Ketuk tombol kuning untuk mencoba lagi, atau '
                    'pilih foto dari galeri.',
        );
      }
    } finally {
      _menyala = false;
    }
  }

  /// Android kadang menutup aplikasi selagi galeri terbuka. Fotonya masih bisa diambil lagi.
  Future<void> _tertinggal() async {
    if (!Platform.isAndroid) return;
    final f = (await _ambil.retrieveLostData()).file;
    if (f != null && mounted) await _proses(f.path);
  }

  Future<void> _jepret() async {
    final k = _kamera;
    if (k == null) return _nyalakan();
    if (k.value.isTakingPicture) return;
    try {
      final f = await k.takePicture();
      if (_lampu) await _senter(false);
      if (mounted) await _proses(f.path);
    } on CameraException {
      if (mounted) pesan(context, 'Fotonya belum terambil. Coba sekali lagi.');
    }
  }

  Future<void> _senter(bool nyala) async {
    try {
      await _kamera?.setFlashMode(nyala ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _lampu = nyala);
    } on CameraException {
      if (mounted) pesan(context, 'Lampunya tidak bisa dinyalakan di HP ini.');
    }
  }

  Future<void> _galeri() async {
    try {
      final f = await _ambil.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        maxHeight: 3200,
      );
      if (f != null && mounted) await _proses(f.path);
    } catch (_) {
      if (mounted) pesan(context, 'Galerinya tidak bisa dibuka.');
    }
  }

  void _manual() => Navigator.pushReplacement(
    context,
    MaterialPageRoute<void>(builder: (_) => CatatKeluar(widget.p)),
  );

  Future<void> _proses(String jalur) async {
    setState(() => _foto = jalur);
    Nota? n;
    try {
      n = bacaNota(await _baca(jalur));
    } catch (_) {
      // Dianggap tidak terbaca, pengguna ditawari foto ulang.
    }
    if (!mounted) return;
    if (n != null && n.barang.isNotEmpty) {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => PeriksaNota(widget.p, n!, foto: jalur)),
      );
      return;
    }
    final manual = await popup<bool>(
      context,
      'Notanya belum terbaca',
      'Coba foto lagi di tempat terang dan ratakan kertasnya. Bisa juga isi sendiri.',
      tombol: const [
        ('Foto lagi', false, GayaTombol.utama),
        ('Isi manual', true, GayaTombol.biasa),
      ],
    );
    if (!mounted) return;
    if (manual == true) return _manual();
    setState(() => _foto = null);
  }

  @override
  Widget build(BuildContext context) {
    final sibuk = _foto != null, k = _kamera;
    return Scaffold(
      backgroundColor: const Color(0xFF101A17),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 76,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TombolBulat(
                        Bentuk.silang,
                        'Tutup',
                        () => Navigator.pop(context),
                        latar: const Color(0xFFE3E9E4),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Scan nota',
                      textAlign: TextAlign.center,
                      style: isi(17, tebal: 700, warna: Colors.white),
                    ),
                  ),
                  SizedBox(
                    width: 76,
                    child: k == null || sibuk
                        ? null
                        : Semantics(
                            toggled: _lampu,
                            child: TextButton(
                              onPressed: () => _senter(!_lampu),
                              style: TextButton.styleFrom(padding: EdgeInsets.zero),
                              child: FittedBox(
                                child: Text(
                                  'Lampu',
                                  style: isi(
                                    15,
                                    tebal: 700,
                                    warna: _lampu ? Warna.kuning : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    // Yang terlihat di dalam bingkai persis yang difoto.
                    aspectRatio: k == null ? 9 / 16 : 1 / k.value.aspectRatio,
                    child: CustomPaint(
                      foregroundPainter: const _Bingkai(),
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _isiBingkai(k),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (sibuk) ...[
                Text('Membaca nota', style: judul(24, warna: Colors.white)),
                const SizedBox(height: 4),
                Text('Dibaca di HP ini, tanpa internet.', style: isi(15, warna: KartuHijau.redup)),
                const SizedBox(height: 26),
              ] else ...[
                Text(
                  'Luruskan nota di dalam bingkai',
                  textAlign: TextAlign.center,
                  style: isi(16, tebal: 600, warna: Colors.white),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _samping('Dari galeri', _galeri)),
                    Semantics(
                      button: true,
                      label: 'Ambil foto',
                      child: GestureDetector(
                        onTap: _jepret,
                        child: Container(
                          width: 84,
                          height: 84,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 5),
                          ),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(color: Warna.kuning, shape: BoxShape.circle),
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: _samping('Isi manual', _manual)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _isiBingkai(CameraController? k) {
    if (_foto case final f?) return _Membaca(f);
    if (k != null) return CameraPreview(k);
    if (_galat case final g?) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(
            g,
            textAlign: TextAlign.center,
            style: isi(16, warna: Colors.white),
          ),
        ),
      );
    }
    return const SizedBox.expand();
  }

  Widget _samping(String t, VoidCallback tap) => TextButton(
    onPressed: tap,
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: isi(15, tebal: 700, warna: Colors.white),
    ),
  );
}

/// Fotonya digelapkan dengan garis kuning yang naik turun.
class _Membaca extends StatefulWidget {
  const _Membaca(this.jalur);
  final String jalur;

  @override
  State<_Membaca> createState() => _MembacaState();
}

class _MembacaState extends State<_Membaca> with SingleTickerProviderStateMixin {
  late final _gerak = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _gerak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.file(
        File(widget.jalur),
        fit: BoxFit.contain,
        cacheWidth: 1080,
        color: const Color(0x80101A17),
        colorBlendMode: BlendMode.srcATop,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox(),
      ),
      AnimatedBuilder(
        animation: _gerak,
        builder: (_, garis) => Align(
          alignment: Alignment(0, -0.85 + 1.7 * Curves.easeInOut.transform(_gerak.value)),
          child: garis,
        ),
        child: Container(height: 4, color: Warna.kuning),
      ),
    ],
  );
}

/// Empat sudut bingkai kamera.
class _Bingkai extends CustomPainter {
  const _Bingkai();

  @override
  void paint(Canvas c, Size s) {
    final cat = Paint()
      ..color = Warna.kuning
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5;
    for (final (x, y) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      c
        ..save()
        ..translate(x > 0 ? 3 : s.width - 3, y > 0 ? 3 : s.height - 3)
        ..scale(x, y)
        ..drawPath(
          Path()
            ..moveTo(0, 36)
            ..lineTo(0, 12)
            ..quadraticBezierTo(0, 0, 12, 0)
            ..lineTo(36, 0),
          cat,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Bingkai l) => false;
}

class PeriksaNota extends StatefulWidget {
  const PeriksaNota(this.p, this.nota, {super.key, this.foto});
  final Pengendali p;
  final Nota nota;

  /// Letak fotonya, untuk disimpan bersama catatannya.
  final String? foto;

  @override
  State<PeriksaNota> createState() => _PeriksaNotaState();
}

class _PeriksaNotaState extends State<PeriksaNota> {
  late final u = widget.p.uang;
  late final _barang = [...widget.nota.barang];
  late final _pilih = List.filled(_barang.length, true, growable: true);
  late int _biaya = widget.nota.biaya;
  late final _toko = TextEditingController(text: widget.nota.toko);
  final _teman = TextEditingController();
  late int _dompet = dompetAwal(u, 'Tunai');
  String _kat = 'Makan';
  bool _talang = true, _menyimpan = false;

  /// Dikecilkan dari awal, selagi notanya diperiksa.
  late final Future<Uint8List?> _foto = widget.foto == null
      ? Future.value()
      : kecilkanNota(widget.foto!).catchError((_) => null);

  @override
  void initState() {
    super.initState();
    _foto;
  }

  @override
  void dispose() {
    _toko.dispose();
    _teman.dispose();
    super.dispose();
  }

  int get _semua => _barang.fold(0, (a, b) => a + b.harga);
  int get _dipilih => [
    for (final (i, b) in _barang.indexed)
      if (_pilih[i]) b.harga,
  ].fold(0, (a, b) => a + b);
  int get _bagian => bagianku(_dipilih, _semua, _biaya);
  int get _sisa => _semua + _biaya - _bagian;

  void _ubah([int? i]) => bukaLembar<void>(
    context,
    i == null ? 'Tambah barang' : 'Perbaiki barang',
    _IsiBarang(i == null ? null : _barang[i], (b) {
      setState(() {
        if (i == null) {
          _barang.add(b!);
          _pilih.add(true);
        } else if (b == null) {
          _barang.removeAt(i);
          _pilih.removeAt(i);
        } else {
          _barang[i] = b;
        }
      });
    }),
  );

  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
    final talang = _talang ? _sisa : 0, bagian = _bagian;
    final foto = await _foto;
    await u.catatKeluar(
      bagian <= 0
          ? null
          : Transaksi(
              pada: u.sekarang(),
              jenis: Jenis.keluar,
              jumlah: bagian,
              kategori: _kat,
              catatan: _toko.text.trim(),
              pos: kategoriKeluar[_kat],
              dompet: _dompet,
            ),
      talanganJumlah: talang,
      teman: _teman.text.trim(),
      untuk: _toko.text.trim(),
      dompetnya: _dompet,
      foto: foto,
    );
    if (!mounted) return;
    final lihat = await popup<bool>(
      context,
      'Nota tersimpan',
      foto == null ? '' : 'Fotonya ikut disimpan di catatan ini.',
      atas: Kartu([
        if (bagian > 0) BarisNilai(_kat, rupiah(bagian), ket: 'Pengeluaranmu'),
        if (talang > 0) BarisNilai('Talangan', rupiah(talang), ket: 'Belum diganti teman'),
      ]),
      tombol: [
        if (talang > 0) ('Lihat talangan', true, GayaTombol.utama),
        ('Selesai', false, talang > 0 ? GayaTombol.biasa : GayaTombol.utama),
      ],
    );
    if (!mounted) return;
    lihat == true
        ? await Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(builder: (_) => LayarTalangan(widget.p)),
          )
        : Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.nota.total;
    final hitung = _semua + _biaya;
    final adaSisa = _sisa > 0;
    final bisa =
        _dipilih > 0 && _bagian > 0 && (!adaSisa || !_talang || _teman.text.trim().isNotEmpty);
    return Halaman(
      widget.p,
      'Periksa nota',
      (_) => [
        Bagian('Tempatnya', Isian(_toko, petunjuk: 'Nama toko')),
        if (total != null && total != hitung) ...[
          Kotak(
            Text(
              'Di nota tertulis ${rupiah(total)}, tapi yang terbaca ${rupiah(hitung)}. '
              'Cek lagi harganya, ya.',
              style: isi(15, tebal: 600),
            ),
            warna: Warna.kuning,
          ),
          const SizedBox(height: 12),
        ],
        Text('Centang yang kamu bayar', style: isi(16, tebal: 700)),
        const SizedBox(height: 8),
        Kartu([
          for (final (i, b) in _barang.indexed)
            BarisCentang(
              b.nama,
              _pilih[i],
              () => setState(() => _pilih[i] = !_pilih[i]),
              kanan: rupiah(b.harga),
              kotak: true,
              ujung: IconButton(
                tooltip: 'Perbaiki ${b.nama}',
                onPressed: () => _ubah(i),
                icon: const Icon(Icons.edit_outlined, size: 20, color: Warna.teksRedup),
              ),
            ),
          BarisMenu('Tambah barang', 'Kalau ada yang tidak terbaca', _ubah),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          decoration: BoxDecoration(color: Warna.hijauTua, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              _jumlah('Barang yang kamu pilih', _dipilih),
              InkWell(
                onTap: () => bukaLembar<void>(
                  context,
                  'Pajak dan layanan',
                  _Biaya(_biaya, (n) => setState(() => _biaya = n)),
                ),
                child: _jumlah('Pajak sesuai porsimu, ketuk untuk ubah', _bagian - _dipilih),
              ),
              const Divider(height: 20, color: Warna.hijau),
              Row(
                children: [
                  Expanded(
                    child: Text('Bagianmu', style: isi(17, tebal: 700, warna: Colors.white)),
                  ),
                  Text(rupiah(_bagian), style: judul(28, tebal: 800, warna: Warna.kuning)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (adaSisa) ...[
          Bagian(
            'Sisanya ${rupiah(_sisa)}',
            Pilihanku(
              const [true, false],
              (x) => x ? 'Aku talangi dulu' : 'Mereka bayar sendiri',
              aktif: (x) => x == _talang,
              tap: (x) => setState(() => _talang = x),
            ),
          ),
          if (_talang)
            Bagian('Nama teman', Isian(_teman, petunjuk: 'Siapa', ubah: (_) => setState(() {}))),
        ],
        Bagian(
          'Kategori',
          Pilihanku(
            kategoriKeluar.keys,
            (x) => x,
            aktif: (x) => x == _kat,
            tap: (x) => setState(() => _kat = x),
          ),
        ),
        Bagian('Dibayar dari', PilihDompet(u, _dompet, (d) => setState(() => _dompet = d))),
        TombolBesar('Simpan ${rupiah(_bagian)}', tap: bisa && !_menyimpan ? _simpan : null),
        const SizedBox(height: 8),
        TombolBesar(
          'Foto ulang',
          utama: false,
          tap: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(builder: (_) => ScanNota(widget.p)),
          ),
        ),
      ],
    );
  }
}

Widget _jumlah(String nama, int n) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5),
  child: Row(
    children: [
      Expanded(
        child: Text(nama, style: isi(15, warna: KartuHijau.redup)),
      ),
      const SizedBox(width: 10),
      Text(rupiah(n), style: isi(15, warna: KartuHijau.redup)),
    ],
  ),
);

class _IsiBarang extends StatefulWidget {
  const _IsiBarang(this.b, this.simpan);
  final BarangNota? b;

  /// Null berarti barangnya dihapus.
  final ValueChanged<BarangNota?> simpan;

  @override
  State<_IsiBarang> createState() => _IsiBarangState();
}

class _IsiBarangState extends State<_IsiBarang> {
  late final _nama = TextEditingController(text: widget.b?.nama);
  late final _n = Nominal(widget.b?.harga ?? 0);

  @override
  void dispose() {
    _nama.dispose();
    _n.dispose();
    super.dispose();
  }

  void _selesai(BarangNota? b) {
    widget.simpan(b);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Nama', Isian(_nama, ubah: (_) => setState(() {}))),
      Bagian('Harga', IsianUang(_n, ubah: () => setState(() {}))),
      TombolBesar(
        'Simpan',
        tap: _nama.text.trim().isEmpty || _n.nilai == 0
            ? null
            : () => _selesai(BarangNota(_nama.text.trim(), _n.nilai)),
      ),
      if (widget.b != null)
        TextButton(
          onPressed: () => _selesai(null),
          child: Text('Hapus barang', style: isi(15, tebal: 700)),
        ),
    ],
  );
}

class _Biaya extends StatefulWidget {
  const _Biaya(this.n, this.simpan);
  final int n;
  final ValueChanged<int> simpan;

  @override
  State<_Biaya> createState() => _BiayaState();
}

class _BiayaState extends State<_Biaya> {
  late final _n = Nominal(widget.n.abs());
  late bool _diskon = widget.n < 0;

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Pilihanku(
        const [false, true],
        (x) => x ? 'Diskon' : 'Pajak dan layanan',
        aktif: (x) => x == _diskon,
        tap: (x) => setState(() => _diskon = x),
      ),
      const SizedBox(height: 14),
      IsianUang(_n),
      const SizedBox(height: 18),
      TombolBesar(
        'Simpan',
        tap: () {
          widget.simpan(_diskon ? -_n.nilai : _n.nilai);
          Navigator.pop(context);
        },
      ),
    ],
  );
}
