import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/nota.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'lembar.dart';
import 'sholat.dart';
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

class ScanNota extends StatefulWidget {
  const ScanNota(this.p, {super.key});
  final Pengendali p;

  @override
  State<ScanNota> createState() => _ScanNotaState();
}

class _ScanNotaState extends State<ScanNota> {
  final _ambil = ImagePicker();
  bool _sibuk = false, _gagal = false;

  @override
  void initState() {
    super.initState();
    _tertinggal();
  }

  /// Android kadang menutup aplikasi selagi kamera terbuka. Fotonya masih bisa diambil lagi.
  Future<void> _tertinggal() async {
    if (!Platform.isAndroid) return;
    final f = (await _ambil.retrieveLostData()).file;
    if (f != null && mounted) await _proses(f);
  }

  Future<void> _foto(ImageSource s) async {
    try {
      final f = await _ambil.pickImage(source: s, maxWidth: 2400, maxHeight: 3200);
      if (f != null) await _proses(f);
    } catch (_) {
      if (mounted) pesan(context, 'Kameranya tidak bisa dibuka. Coba ambil dari galeri.');
    }
  }

  Future<void> _proses(XFile f) async {
    setState(() {
      _sibuk = true;
      _gagal = false;
    });
    Nota? n;
    try {
      n = bacaNota(await _baca(f.path));
    } catch (_) {
      // Dianggap tidak terbaca, pengguna ditawari foto ulang.
    }
    if (!mounted) return;
    setState(() {
      _sibuk = false;
      _gagal = n == null || n.barang.isEmpty;
    });
    if (!_gagal) {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(builder: (_) => PeriksaNota(widget.p, n!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF101A17),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                TombolBulat(
                  Bentuk.silang,
                  'Tutup',
                  () => Navigator.pop(context),
                  latar: const Color(0xFFE3E9E4),
                ),
                Expanded(
                  child: Text(
                    'Scan nota',
                    textAlign: TextAlign.center,
                    style: isi(17, tebal: 700, warna: Colors.white),
                  ),
                ),
                const SizedBox(width: 44),
              ],
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 0.73,
                  child: CustomPaint(
                    painter: const _Bingkai(),
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Center(child: SingleChildScrollView(child: _pesan())),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (!_sibuk)
              Row(
                children: [
                  Expanded(child: _samping('Dari galeri', () => _foto(ImageSource.gallery))),
                  Semantics(
                    button: true,
                    label: 'Ambil foto',
                    child: GestureDetector(
                      onTap: () => _foto(ImageSource.camera),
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
                  Expanded(
                    child: _samping(
                      'Isi manual',
                      () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute<void>(builder: (_) => CatatKeluar(widget.p)),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    ),
  );

  Widget _samping(String t, VoidCallback tap) => TextButton(
    onPressed: tap,
    child: Text(
      t,
      textAlign: TextAlign.center,
      style: isi(15, tebal: 700, warna: Colors.white),
    ),
  );

  Widget _pesan() {
    final (j, k) = _sibuk
        ? ('Membaca nota...', '')
        : _gagal
        ? (
            'Notanya belum terbaca',
            'Foto di tempat terang dan ratakan kertasnya. Bisa juga isi sendiri.',
          )
        : (
            'Luruskan nota',
            'Ketuk tombol kuning untuk membuka kamera. Pastikan nama barang dan harganya '
                'masuk semua.',
          );
    return Column(
      children: [
        if (_sibuk) ...[
          const CircularProgressIndicator(color: Warna.kuning),
          const SizedBox(height: 18),
        ],
        Text(
          j,
          textAlign: TextAlign.center,
          style: judul(24, warna: Colors.white),
        ),
        if (k.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            k,
            textAlign: TextAlign.center,
            style: isi(16, warna: KartuHijau.redup),
          ),
        ],
      ],
    );
  }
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
  const PeriksaNota(this.p, this.nota, {super.key});
  final Pengendali p;
  final Nota nota;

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
  bool _talang = true;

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
    final talang = _talang ? _sisa : 0;
    await u.catatKeluar(
      _bagian <= 0
          ? null
          : Transaksi(
              pada: u.sekarang(),
              jenis: Jenis.keluar,
              jumlah: _bagian,
              kategori: _kat,
              catatan: _toko.text.trim(),
              pos: kategoriKeluar[_kat],
              dompet: _dompet,
            ),
      talanganJumlah: talang,
      teman: _teman.text.trim(),
      untuk: _toko.text.trim(),
      dompetnya: _dompet,
    );
    if (!mounted) return;
    pesan(
      context,
      talang > 0
          ? 'Tersimpan. ${rupiah(talang)} masuk ke Talangan.'
          : 'Tersimpan ${rupiah(_bagian)}',
    );
    Navigator.pop(context);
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
        TombolBesar('Simpan ${rupiah(_bagian)}', tap: bisa ? _simpan : null),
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
