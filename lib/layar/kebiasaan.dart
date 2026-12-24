import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/evaluasi.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'lembar.dart';
import 'minggu.dart';
import 'sholat.dart';
import 'umum.dart';

void bukaKebiasaan(BuildContext c, Pengendali p, int id) =>
    Navigator.push(c, MaterialPageRoute<void>(builder: (_) => LayarKebiasaan(p, id)));

void bukaFormKebiasaan(
  BuildContext c,
  Pengendali p, {
  Kebiasaan? k,
  int? impian,
  Kebiasaan? contoh,
}) => buka<void>(c, FormKebiasaan(p, k ?? contoh, impian: impian));

class LayarKebiasaan extends StatefulWidget {
  const LayarKebiasaan(this.p, this.id, {super.key});
  final Pengendali p;
  final int id;

  @override
  State<LayarKebiasaan> createState() => _LayarKebiasaanState();
}

class _LayarKebiasaanState extends State<LayarKebiasaan> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);
  Map<String, Hasil> _hasil = {};

  @override
  void initState() {
    super.initState();
    p.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    p.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    final b = _bulan;
    final h = await p.db.hasilKebiasaan(widget.id, b, DateTime(b.year, b.month + 1, 0));
    if (mounted && b == _bulan) setState(() => _hasil = h);
  }

  void _geser(DateTime b) {
    setState(() {
      _bulan = b;
      _hasil = {};
    });
    _muat();
  }

  void _isi(Kebiasaan k, DateTime h) => bukaLembar<void>(
    context,
    '${h.day} ${namaBulan[h.month - 1]}',
    _IsiHasil(p, k, h, _hasil[kunciTanggal(h)]),
  );

  @override
  Widget build(BuildContext context) {
    final k = p.kebiasaan.firstWhere((x) => x.id == widget.id);
    final h = p.hasil[k.id];
    final untuk = p.diri.impian.where((i) => i.id == k.impian).firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Kepala(k.nama),
            const SizedBox(height: 18),
            if (k.aktif)
              KartuHijau(
                atas: [
                  k.pada(p.hariIni)
                      ? 'Hari ini, ${kecil(k.kapan)}.'
                      : 'Hari ini libur, tapi boleh dicatat.',
                  if (untuk != null) 'Untuk ${untuk.nama}',
                ].join(' '),
                besar: h != null && h.ringan
                    ? 'Versi ringan'
                    : k.ukuran == Ukuran.centang
                    ? (h == null ? 'Belum dicatat' : 'Beres')
                    : '${h?.nilai ?? 0} dari ${k.target} ${k.satuan}',
                isinya: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (h == null && k.ukuran == Ukuran.durasi) ...[
                      TombolBesar(
                        'Mulai hitung waktu',
                        tap: () => buka(context, HitungWaktu(p, k)),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () => _isi(k, p.hariIni),
                        child: Text(
                          'Sudah, isi manual',
                          style: isi(15, tebal: 600, warna: Colors.white),
                        ),
                      ),
                    ] else
                      TombolBesar(
                        h == null ? 'Catat hari ini' : 'Ubah catatan',
                        tap: () => _isi(k, p.hariIni),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            NavBulan(_bulan, p.hariIni, _geser),
            const SizedBox(height: 10),
            Kalender(_bulan, p.hariIni, warna: (h) => _warna(k, h), tap: (h) => _isi(k, h)),
            const SizedBox(height: 12),
            Text(_ringkasan(k), style: isi(15)),
            const SizedBox(height: 14),
            Kartu([
              BarisNilai(
                'Versi ringan',
                k.ringan.isEmpty ? 'Belum ada' : k.ringan,
                ket: 'Untuk hari sibuk',
              ),
              BarisNilai(
                'Pengingat',
                !k.ingatkan
                    ? 'Tidak'
                    : k.menit == null
                    ? 'Sekali, ${kecil(k.kapan)}'
                    : 'Sekali, ${k.kapan.substring(4)}',
              ),
            ]),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TombolBesar(
                    'Ubah',
                    utama: false,
                    tap: () => bukaFormKebiasaan(context, p, k: k),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TombolBesar(
                    k.aktif ? 'Berhenti dulu' : 'Mulai lagi',
                    utama: !k.aktif,
                    tap: () => p.simpanKebiasaan(
                      Kebiasaan.dari({...k.baris(), 'id': k.id, 'aktif': k.aktif ? 0 : 1}),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _ringkasan(Kebiasaan k) {
    if (_hasil.isEmpty) return 'Belum ada catatan di bulan ini.';
    final jumlah = _hasil.values.fold(0, (a, h) => a + h.nilai);
    final h = p.hariIni;
    final akhir = DateTime(_bulan.year, _bulan.month + 1, 0);
    final hari = hariDi(_bulan, akhir.isAfter(h) ? h : akhir).toList();
    final total = k.ukuran == Ukuran.centang || jumlah == 0
        ? ''
        : k.ukuran == Ukuran.durasi && jumlah >= 60
        ? ', sekitar ${(jumlah / 60).round()} jam'
        : ', total $jumlah ${k.satuan}';
    final ringan = _hasil.values.where((h) => h.ringan).length;
    return '${_hasil.length} dari ${hari.length} hari$total.'
        '${ringan > 0 ? ' $ringan di antaranya versi ringan.' : ''}';
  }

  (Color, Color) _warna(Kebiasaan k, DateTime h) {
    final x = _hasil[kunciTanggal(h)];
    return x == null
        ? (k.pada(h) ? kotakKosong : Colors.white, Warna.teks)
        : x.ringan
        ? (Warna.hijauMuda, Warna.teks)
        : (Warna.hijauTua, Colors.white);
  }
}

class _IsiHasil extends StatefulWidget {
  const _IsiHasil(this.p, this.k, this.hari, this.hasil);
  final Pengendali p;
  final Kebiasaan k;
  final DateTime hari;
  final Hasil? hasil;

  @override
  State<_IsiHasil> createState() => _IsiHasilState();
}

class _IsiHasilState extends State<_IsiHasil> {
  late final _t = TextEditingController(
    text: '${widget.hasil == null || widget.hasil!.ringan ? widget.k.target : widget.hasil!.nilai}',
  );

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _simpan(Hasil? h) async {
    await widget.p.catatKebiasaan(widget.hari, widget.k, h);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.k;
    final nilai = int.tryParse(_t.text) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (k.ukuran != Ukuran.centang) ...[
          Text(
            k.ukuran == Ukuran.durasi ? 'Berapa menit?' : 'Berapa ${k.satuan}?',
            style: isi(15, tebal: 700),
          ),
          const SizedBox(height: 8),
          Isian(_t, angka: true, ubah: (_) => setState(() {})),
          const SizedBox(height: 14),
        ],
        TombolBesar(
          k.ukuran == Ukuran.centang ? 'Sudah dikerjakan' : 'Simpan',
          tap: k.ukuran == Ukuran.centang
              ? () => _simpan(const Hasil(1))
              : nilai > 0
              ? () => _simpan(Hasil(nilai))
              : null,
        ),
        if (k.ringan.isNotEmpty) ...[
          const SizedBox(height: 8),
          TombolBesar(
            'Versi ringan: ${k.ringan}',
            utama: false,
            tap: () => _simpan(const Hasil(0, ringan: true)),
          ),
        ],
        if (widget.hasil != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _simpan(null),
            child: Text('Hapus catatan hari ini', style: isi(15, tebal: 700)),
          ),
        ],
      ],
    );
  }
}

class FormKebiasaan extends StatefulWidget {
  const FormKebiasaan(this.p, this.k, {super.key, this.impian});
  final Pengendali p;
  final Kebiasaan? k;
  final int? impian;

  @override
  State<FormKebiasaan> createState() => _FormKebiasaanState();
}

class _FormKebiasaanState extends State<FormKebiasaan> {
  late final Kebiasaan? _k = widget.k;
  late final _nama = TextEditingController(text: _k?.nama);
  late final _ringan = TextEditingController(text: _k?.ringan);
  late final _satuan = TextEditingController(
    text: _k?.ukuran == Ukuran.jumlah ? _k!.satuan : 'halaman',
  );
  late Ukuran _ukuran = _k?.ukuran ?? Ukuran.centang;
  late int _target = _ukuran == Ukuran.centang ? 10 : _k!.target;
  late int _hari = _k?.hari ?? semuaHari;
  late Waktu _habis = _k?.habis ?? Waktu.isya;
  late int? _menit = _k?.menit;
  late int? _impian = _k?.impian ?? widget.impian;
  late bool _ingatkan = _k?.ingatkan ?? true;

  @override
  void dispose() {
    _nama.dispose();
    _ringan.dispose();
    _satuan.dispose();
    super.dispose();
  }

  int get _langkah => _ukuran == Ukuran.durasi ? 5 : 1;

  bool get _bisa =>
      _nama.text.trim().isNotEmpty &&
      _hari != 0 &&
      (_ukuran != Ukuran.jumlah || _satuan.text.trim().isNotEmpty);

  Future<void> _jam() async {
    final m = await pilihJam(context, _menit);
    if (m != null) setState(() => _menit = m);
  }

  Future<void> _simpan() async {
    await widget.p.simpanKebiasaan(
      Kebiasaan(
        id: _k?.id,
        nama: _nama.text.trim(),
        ukuran: _ukuran,
        target: _ukuran == Ukuran.centang ? 1 : _target,
        satuan: switch (_ukuran) {
          Ukuran.centang => '',
          Ukuran.durasi => 'menit',
          Ukuran.jumlah => _satuan.text.trim(),
        },
        hari: _hari,
        habis: _habis,
        menit: _menit,
        ringan: _ringan.text.trim(),
        ingatkan: _ingatkan,
        aktif: _k?.aktif ?? true,
        impian: _impian,
        belajar: _k?.belajar ?? false,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  Widget _bagian(String j, Widget isinya) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(j, style: isi(15, tebal: 700)),
        const SizedBox(height: 8),
        isinya,
      ],
    ),
  );

  Widget _pilihan(List<Widget> p) => Wrap(spacing: 8, runSpacing: 8, children: p);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Kepala(_k?.id == null ? 'Kebiasaan baru' : 'Ubah kebiasaan'),
            const SizedBox(height: 18),
            _bagian(
              'Nama kebiasaan',
              Isian(_nama, petunjuk: 'Misalnya Belajar', ubah: (_) => setState(() {})),
            ),
            _bagian(
              'Cara mengukur',
              _pilihan([
                for (final u in Ukuran.values)
                  Pilihan(
                    u.nama,
                    aktif: u == _ukuran,
                    tap: () => setState(() {
                      if (u != _ukuran) _target = u == Ukuran.durasi ? 30 : 5;
                      _ukuran = u;
                    }),
                  ),
              ]),
            ),
            if (_ukuran == Ukuran.jumlah)
              _bagian(
                'Satuannya',
                Isian(_satuan, petunjuk: 'halaman, ayat, kali', ubah: (_) => setState(() {})),
              ),
            if (_ukuran != Ukuran.centang) ...[_takaran(), const SizedBox(height: 18)],
            _bagian(
              'Hari',
              _pilihan([
                for (final (i, n) in namaHariPendek.indexed)
                  Pilihan(
                    n,
                    aktif: _hari & (1 << i) != 0,
                    tap: () => setState(() => _hari ^= 1 << i),
                  ),
              ]),
            ),
            _bagian(
              'Kapan',
              _pilihan([
                for (final w in Waktu.values)
                  Pilihan(
                    'Habis ${w.nama(DateTime(2026, 1, 1))}',
                    aktif: _menit == null && _habis == w,
                    tap: () => setState(() {
                      _menit = null;
                      _habis = w;
                    }),
                  ),
                Pilihan(
                  _menit == null
                      ? 'Jam tertentu'
                      : 'Jam ${jam(DateTime(2026, 1, 1, _menit! ~/ 60, _menit! % 60))}',
                  aktif: _menit != null,
                  tap: _jam,
                ),
              ]),
            ),
            _bagian(
              'Versi ringan untuk hari sibuk',
              Isian(_ringan, petunjuk: 'Misalnya baca 1 halaman'),
            ),
            if (widget.p.diri.impian.any((i) => i.aktif))
              _bagian(
                'Mendukung impian',
                _pilihan([
                  for (final i in widget.p.diri.impian.where((i) => i.aktif))
                    Pilihan(
                      i.nama,
                      aktif: _impian == i.id,
                      tap: () => setState(() => _impian = _impian == i.id ? null : i.id),
                    ),
                ]),
              ),
            _bagian(
              'Ingatkan',
              _pilihan([
                Pilihan(
                  'Ya, sekali',
                  aktif: _ingatkan,
                  tap: () => setState(() => _ingatkan = true),
                ),
                Pilihan('Tidak', aktif: !_ingatkan, tap: () => setState(() => _ingatkan = false)),
              ]),
            ),
            TombolBesar('Simpan kebiasaan', tap: _bisa ? _simpan : null),
          ],
        ),
      ),
    ),
  );

  Widget _takaran() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    decoration: BoxDecoration(color: Warna.hijauTua, borderRadius: BorderRadius.circular(28)),
    child: Row(
      children: [
        _tombol('Kurangi', Bentuk.kurang, _target > _langkah ? -_langkah : 0),
        Expanded(
          child: Column(
            children: [
              Text('$_target', style: judul(48, tebal: 800, warna: Warna.kuning)),
              Text(
                _ukuran == Ukuran.durasi ? 'menit' : _satuan.text,
                style: isi(15, warna: const Color(0xFFCFE3DA)),
              ),
            ],
          ),
        ),
        _tombol('Tambah', Bentuk.tambah, _target < 600 ? _langkah : 0),
      ],
    ),
  );

  Widget _tombol(String nama, Bentuk ikon, int n) => IconButton.filled(
    tooltip: nama,
    onPressed: n == 0 ? null : () => setState(() => _target += n),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: Warna.teks,
      minimumSize: const Size(56, 56),
    ),
    icon: Ikon(ikon),
  );
}

/// Penghitung waktu. Jam mulainya disimpan, jadi tetap jalan walau aplikasinya ditutup.
class HitungWaktu extends StatefulWidget {
  const HitungWaktu(this.p, this.k, {super.key});
  final Pengendali p;
  final Kebiasaan k;

  @override
  State<HitungWaktu> createState() => _HitungWaktuState();
}

class _HitungWaktuState extends State<HitungWaktu> {
  late final _kunci = 'hitung_${widget.k.id}';

  /// Detik yang sudah terkumpul sebelum jeda terakhir, dan jam mulai yang sedang berjalan.
  int _kumpul = 0;
  DateTime? _mulai;
  Timer? _detak;

  int get _detik =>
      _kumpul + (_mulai == null ? 0 : widget.p.sekarang().difference(_mulai!).inSeconds);

  @override
  void initState() {
    super.initState();
    final s = widget.p.pengaturan[_kunci]?.split('/');
    // Sisa dari hari sebelumnya tidak dilanjutkan.
    if (s != null && s[0] == kunciTanggal(widget.p.hariIni)) {
      _kumpul = int.parse(s[1]);
      final m = int.parse(s[2]);
      if (m > 0) _mulai = DateTime.fromMillisecondsSinceEpoch(m);
    } else {
      _mulai = widget.p.sekarang();
      WidgetsBinding.instance.addPostFrameCallback((_) => _simpan());
    }
    _detak = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _detak?.cancel();
    super.dispose();
  }

  Future<void> _simpan() => widget.p.simpanPengaturan(
    _kunci,
    '${kunciTanggal(widget.p.hariIni)}/$_kumpul/${_mulai?.millisecondsSinceEpoch ?? 0}',
  );

  Future<void> _jeda() async {
    setState(() {
      if (_mulai == null) {
        _mulai = widget.p.sekarang();
      } else {
        _kumpul = _detik;
        _mulai = null;
      }
    });
    await _simpan();
  }

  Future<void> _selesai() async {
    final menit = (_detik / 60).ceil();
    await widget.p.simpanPengaturan(_kunci, null);
    await widget.p.catatKebiasaan(widget.p.hariIni, widget.k, Hasil(menit));
    if (mounted) Navigator.pop(context);
  }

  late final untuk = widget.p.diri.impian.where((i) => i.id == widget.k.impian).firstOrNull;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Warna.hijauTua,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.pop(context),
                icon: const Ikon(Bentuk.kiri, color: Colors.white),
              ),
            ),
            Expanded(
              child: Align(
                alignment: const Alignment(0, -0.6),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Text(
                        widget.k.nama,
                        textAlign: TextAlign.center,
                        style: judul(34, warna: Colors.white),
                      ),
                      if (untuk != null)
                        Text('Untuk ${untuk!.nama}', style: isi(16, warna: KartuHijau.redup)),
                      const SizedBox(height: 28),
                      Cincin(
                        _detik / 60 / widget.k.target,
                        Warna.kuning,
                        Warna.hijau,
                        Column(
                          children: [
                            Text(
                              '${_detik ~/ 60}.${(_detik % 60).toString().padLeft(2, '0')}',
                              style: judul(64, tebal: 800, warna: Colors.white),
                            ),
                            Text(
                              'dari ${widget.k.target} menit',
                              style: isi(16, warna: KartuHijau.redup),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Tetap jalan walau layarnya dikunci.',
                        textAlign: TextAlign.center,
                        style: isi(15, warna: KartuHijau.redup),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            TombolBesar(_mulai == null ? 'Lanjut' : 'Jeda', utama: false, tap: _jeda),
            const SizedBox(height: 10),
            TombolBesar('Selesai', tap: _selesai),
          ],
        ),
      ),
    ),
  );
}
