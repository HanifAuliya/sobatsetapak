import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'hari_ini.dart';
import 'lembar.dart';

void bukaKebiasaan(BuildContext c, Pengendali p, int id) =>
    Navigator.push(c, MaterialPageRoute<void>(builder: (_) => LayarKebiasaan(p, id)));

void bukaFormKebiasaan(BuildContext c, Pengendali p, [Kebiasaan? k]) =>
    Navigator.push(c, MaterialPageRoute<void>(builder: (_) => FormKebiasaan(p, k)));

class _Kepala extends StatelessWidget {
  const _Kepala(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filled(
        tooltip: 'Kembali',
        onPressed: () => Navigator.pop(context),
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Warna.teks,
          minimumSize: const Size(44, 44),
        ),
        icon: const Icon(Icons.chevron_left),
      ),
      const SizedBox(width: 12),
      Expanded(child: Text(teks, style: judul(26))),
    ],
  );
}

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

  void _geser(int n) {
    setState(() {
      _bulan = DateTime(_bulan.year, _bulan.month + n);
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
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            _Kepala(k.nama),
            const SizedBox(height: 18),
            if (k.aktif)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Warna.hijauTua,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      k.pada(p.hariIni)
                          ? 'Hari ini, ${k.kapan.toLowerCase()}'
                          : 'Hari ini libur, tapi boleh dicatat',
                      style: isi(15, warna: const Color(0xFFCFE3DA)),
                    ),
                    Text(
                      h == null
                          ? 'Belum dicatat'
                          : h.ringan
                          ? 'Versi ringan'
                          : k.ukuran == Ukuran.centang
                          ? 'Beres'
                          : '${h.nilai} dari ${k.target} ${k.satuan}',
                      style: judul(32, tebal: 800, warna: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    TombolBesar(
                      h == null ? 'Catat hari ini' : 'Ubah catatan',
                      tap: () => _isi(k, p.hariIni),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            _navigasiBulan(),
            const SizedBox(height: 10),
            _kalender(k),
            const SizedBox(height: 12),
            Text(_ringkasan(k), style: isi(15)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TombolBesar(
                    'Ubah',
                    utama: false,
                    tap: () => bukaFormKebiasaan(context, p, k),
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
    final total = k.ukuran == Ukuran.centang || jumlah == 0 ? '' : ', total $jumlah ${k.satuan}';
    final ringan = _hasil.values.where((h) => h.ringan).length;
    return '${_hasil.length} hari di bulan ini$total.'
        '${ringan > 0 ? ' $ringan di antaranya versi ringan.' : ''}';
  }

  Widget _navigasiBulan() {
    final terakhir = _bulan.year == p.hariIni.year && _bulan.month == p.hariIni.month;
    return Row(
      children: [
        IconButton(
          tooltip: 'Bulan sebelumnya',
          onPressed: () => _geser(-1),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            '${namaBulan[_bulan.month - 1]} ${_bulan.year}',
            textAlign: TextAlign.center,
            style: judul(20),
          ),
        ),
        IconButton(
          tooltip: 'Bulan berikutnya',
          onPressed: terakhir ? null : () => _geser(1),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  Widget _kalender(Kebiasaan k) {
    final jumlah = DateTime(_bulan.year, _bulan.month + 1, 0).day;
    return Container(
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
          for (var i = 1; i < _bulan.weekday; i++) const SizedBox(),
          for (var d = 1; d <= jumlah; d++) _kotak(k, DateTime(_bulan.year, _bulan.month, d)),
        ],
      ),
    );
  }

  Widget _kotak(Kebiasaan k, DateTime h) {
    final x = _hasil[kunciTanggal(h)];
    final nanti = h.isAfter(p.hariIni);
    final (latar, teks) = x == null
        ? (nanti || !k.pada(h) ? Colors.white : const Color(0xFFE6EEE8), Warna.teks)
        : x.ringan
        ? (Warna.hijauMuda, Warna.teks)
        : (Warna.hijauTua, Colors.white);
    return Material(
      color: latar,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: h == p.hariIni ? const BorderSide(color: Warna.kuning, width: 3) : BorderSide.none,
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        onTap: nanti ? null : () => _isi(k, h),
        child: Center(
          child: Text(
            '${h.day}',
            style: isi(15, tebal: nanti ? 400 : 700, warna: nanti ? Warna.teksRedup : teks),
          ),
        ),
      ),
    );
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
  const FormKebiasaan(this.p, this.k, {super.key});
  final Pengendali p;
  final Kebiasaan? k;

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
    final m = _menit ?? 20 * 60;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
      helpText: 'Pilih jam',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (c, anak) =>
          MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: anak!),
    );
    if (t != null) setState(() => _menit = t.hour * 60 + t.minute);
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
            _Kepala(_k == null ? 'Kebiasaan baru' : 'Ubah kebiasaan'),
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
        _tombol('Kurangi', Icons.remove, _target > _langkah ? -_langkah : 0),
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
        _tombol('Tambah', Icons.add, _target < 600 ? _langkah : 0),
      ],
    ),
  );

  Widget _tombol(String nama, IconData ikon, int n) => IconButton.filled(
    tooltip: nama,
    onPressed: n == 0 ? null : () => setState(() => _target += n),
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: Warna.teks,
      minimumSize: const Size(56, 56),
    ),
    icon: Icon(ikon),
  );
}
