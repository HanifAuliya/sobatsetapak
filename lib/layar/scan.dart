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
  Widget build(BuildContext context) => Halaman(
    widget.p,
    'Scan nota',
    (context) => _sibuk
        ? [
            const SizedBox(height: 80),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 18),
            Center(child: Text('Membaca nota...', style: isi(17, tebal: 600))),
          ]
        : [
            if (_gagal)
              const KartuHijau(
                atas: 'Notanya belum terbaca',
                besar: 'Coba sekali lagi',
                bawah: 'Foto di tempat terang dan ratakan kertasnya. Bisa juga isi sendiri.',
              )
            else
              const KartuHijau(
                atas: 'Foto notanya, pilih yang kamu bayar',
                besar: 'Luruskan nota',
                bawah:
                    'Pastikan nama barang dan harganya masuk semua. Dibaca langsung di HP, '
                    'tanpa internet.',
              ),
            const SizedBox(height: 18),
            TombolBesar('Ambil foto', tap: () => _foto(ImageSource.camera)),
            const SizedBox(height: 8),
            TombolBesar('Dari galeri', utama: false, tap: () => _foto(ImageSource.gallery)),
            const SizedBox(height: 8),
            TombolBesar(
              'Isi manual',
              utama: false,
              tap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute<void>(builder: (_) => CatatKeluar(widget.p)),
              ),
            ),
          ],
  );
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
            Row(
              children: [
                Expanded(
                  child: BarisCentang(
                    b.nama,
                    _pilih[i],
                    () => setState(() => _pilih[i] = !_pilih[i]),
                    kanan: rupiah(b.harga),
                  ),
                ),
                IconButton(
                  tooltip: 'Perbaiki ${b.nama}',
                  onPressed: () => _ubah(i),
                  icon: const Icon(Icons.edit_outlined, size: 20, color: Warna.teksRedup),
                ),
              ],
            ),
          BarisMenu('Tambah barang', 'Kalau ada yang tidak terbaca', _ubah),
        ]),
        const SizedBox(height: 14),
        Kartu([
          BarisNilai('Barang yang kamu pilih', rupiah(_dipilih)),
          BarisNilai(
            'Pajak, layanan, dan diskon',
            rupiah(_bagian - _dipilih),
            ket: 'Sesuai porsimu dari ${rupiah(_biaya)}. Ketuk untuk memperbaiki.',
            tap: () => bukaLembar<void>(
              context,
              'Pajak dan layanan',
              _Biaya(_biaya, (n) => setState(() => _biaya = n)),
            ),
          ),
          BarisNilai('Bagianmu', rupiah(_bagian)),
        ]),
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
