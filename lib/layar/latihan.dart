import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'umum.dart';

/// Gerakan siap pakai beserta satuan dan target awalnya.
const gerakanAwal = {
  'Push-up': ('kali', 5),
  'Squat': ('kali', 5),
  'Sit-up': ('kali', 5),
  'Plank': ('detik', 10),
  'Jalan kaki': ('menit', 10),
  'Lari': ('menit', 5),
};

class LayarLatihan extends StatefulWidget {
  const LayarLatihan(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarLatihan> createState() => _LayarLatihanState();
}

class _LayarLatihanState extends State<LayarLatihan> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);

  @override
  Widget build(BuildContext context) => Halaman(p, 'Workout', (context) {
    final d = p.diri;
    final h = p.hariIni;
    final aktif = d.gerakanAktif;
    final libur = d.libur.contains(kunciTanggal(h));
    final sudah = d.sudahLatihan(h);
    final ujung = DateTime(_bulan.year, _bulan.month + 1, 0);
    final hari = [for (var x = _bulan; !x.isAfter(ujung) && !x.isAfter(h); x = tambahHari(x, 1)) x];
    final jumlah = hari.where(d.sudahLatihan).length;
    final berat = d.berat.entries.lastOrNull;
    return [
      KartuHijau(
        atas: aktif.isEmpty
            ? 'Mulai dari yang terlalu mudah untuk ditolak'
            : libur
            ? 'Sedang libur, tidak dihitung bolong'
            : sudah
            ? 'Hari ini'
            : d.jadwalLatihan(h)
            ? 'Jadwal hari ini'
            : 'Hari ini istirahat, tapi boleh gerak',
        besar: aktif.isEmpty
            ? 'Pilih gerakan'
            : sudah
            ? 'Beres'
            : '${aktif.first.nama} ${aktif.first.target} ${aktif.first.satuan}',
        bawah: aktif.length > 1 && !sudah
            ? 'Lalu ${aktif.skip(1).map((g) => g.nama.toLowerCase()).join(', ')}'
            : null,
        isinya: aktif.isEmpty
            ? null
            : Column(
                children: [
                  TombolBesar(
                    sudah ? 'Latihan lagi' : 'Mulai latihan',
                    tap: () => buka(context, SesiLatihan(p)),
                  ),
                  TextButton(
                    onPressed: () => bukaLembar<void>(context, 'Versi 5 menit saja', LagiCapek(p)),
                    child: Text(
                      'Lagi capek atau sakit?',
                      style: isi(15, tebal: 700, warna: Colors.white),
                    ),
                  ),
                ],
              ),
      ),
      const SubJudul('Hari latihan'),
      Pilihanku(
        List.generate(7, (i) => i),
        (i) => namaHariPendek[i],
        aktif: (i) => d.hariLatihan & (1 << i) != 0,
        tap: (i) => d.simpanHariLatihan(d.hariLatihan ^ (1 << i)),
      ),
      const Keterangan('Hari lain istirahat dan tidak dihitung bolong.'),
      const SubJudul('Gerakan'),
      Kartu([
        for (final g in d.gerakan.where((g) => g.aktif))
          BarisMenu(
            g.nama,
            '${g.babak} set, ${g.target} ${g.satuan}'
            '${d.rekor(g.id) == null ? '' : ', rekor ${d.rekor(g.id)!.terbaik}'}',
            () => bukaLembar<void>(context, g.nama, _IsiGerakan(p, g)),
          ),
        BarisMenu(
          'Tambah gerakan',
          'Push-up, squat, atau buatan sendiri',
          () => bukaLembar<void>(context, 'Tambah gerakan', _TambahGerakan(p)),
        ),
      ]),
      const SubJudul('Perkembangan'),
      NavBulan(_bulan, h, (b) => setState(() => _bulan = b)),
      const SizedBox(height: 10),
      Kalender(
        _bulan,
        h,
        warna: (x) => d.sudahLatihan(x)
            ? (Warna.hijauTua, Colors.white)
            : d.libur.contains(kunciTanggal(x))
            ? (Warna.hijauMuda, Warna.teks)
            : d.jadwalLatihan(x)
            ? (kotakKosong, Warna.teks)
            : (Colors.white, Warna.teks),
      ),
      Keterangan('$jumlah kali latihan di ${namaBulan[_bulan.month - 1]}.'),
      Kartu([
        BarisNilai(
          'Berat badan',
          berat == null
              ? 'Catat'
              : '${(berat.value / 1000).toStringAsFixed(1)} kg'.replaceAll('.', ','),
          ket: berat == null
              ? 'Boleh dilewati'
              : 'Dicatat ${sebutHari(DateTime.parse(berat.key), h).toLowerCase()}',
          tap: () => bukaLembar<void>(context, 'Berat badan', _Berat(p, berat?.value)),
        ),
      ]),
      if (sudah) ...[
        const SizedBox(height: 14),
        TombolBesar(
          'Batalkan catatan latihan hari ini',
          utama: false,
          tap: () => d.hapusLatihan(kunciTanggal(h)),
        ),
      ],
    ];
  });
}

class _Berat extends StatefulWidget {
  const _Berat(this.p, this.gram);
  final Pengendali p;
  final int? gram;

  @override
  State<_Berat> createState() => _BeratState();
}

class _BeratState extends State<_Berat> {
  late int _g = widget.gram ?? 60000;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Kartu([
        BarisAtur(
          'Kilogram',
          '${_g ~/ 1000}',
          kurang: _g > 21000 ? () => setState(() => _g -= 1000) : null,
          tambah: () => setState(() => _g += 1000),
        ),
        BarisAtur(
          'Koma',
          '${_g % 1000 ~/ 100}',
          kurang: () => setState(() => _g -= 100),
          tambah: () => setState(() => _g += 100),
        ),
      ]),
      const SizedBox(height: 18),
      TombolBesar(
        'Simpan ${(_g / 1000).toStringAsFixed(1).replaceAll('.', ',')} kg',
        tap: () async {
          await widget.p.diri.simpanBerat(_g);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}

class _TambahGerakan extends StatefulWidget {
  const _TambahGerakan(this.p);
  final Pengendali p;

  @override
  State<_TambahGerakan> createState() => _TambahGerakanState();
}

class _TambahGerakanState extends State<_TambahGerakan> {
  final _nama = TextEditingController();
  String _satuan = 'kali';

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _tambah(String nama, String satuan, int target) async {
    final d = widget.p.diri;
    final lama = d.gerakan.where((g) => g.nama == nama).firstOrNull;
    await d.simpanGerakan(
      lama != null ? {'aktif': 1} : {'nama': nama, 'satuan': satuan, 'target': target},
      id: lama?.id,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final ada = widget.p.diri.gerakanAktif.map((g) => g.nama).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          'Siap pakai',
          Pilihanku(
            gerakanAwal.keys.where((n) => !ada.contains(n)),
            (n) => n,
            aktif: (_) => false,
            tap: (n) => _tambah(n, gerakanAwal[n]!.$1, gerakanAwal[n]!.$2),
          ),
        ),
        Bagian(
          'Buatan sendiri',
          Isian(_nama, petunjuk: 'Nama gerakan', ubah: (_) => setState(() {})),
        ),
        Bagian(
          'Dihitung per',
          Pilihanku(
            const ['kali', 'detik', 'menit'],
            (x) => x,
            aktif: (x) => x == _satuan,
            tap: (x) => setState(() => _satuan = x),
          ),
        ),
        TombolBesar(
          'Tambahkan',
          tap: _nama.text.trim().isEmpty
              ? null
              : () => _tambah(_nama.text.trim(), _satuan, _satuan == 'kali' ? 5 : 10),
        ),
      ],
    );
  }
}

class _IsiGerakan extends StatefulWidget {
  const _IsiGerakan(this.p, this.g);
  final Pengendali p;
  final Gerakan g;

  @override
  State<_IsiGerakan> createState() => _IsiGerakanState();
}

class _IsiGerakanState extends State<_IsiGerakan> {
  late int _t = widget.g.target, _b = widget.g.babak;

  Future<void> _simpan(Map<String, Object?> b) async {
    await widget.p.diri.simpanGerakan(b, id: widget.g.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.g.waktu ? 5 : 1;
    return Column(
      children: [
        Kartu([
          BarisAtur(
            'Target per set',
            '$_t',
            ket: widget.g.satuan,
            kurang: _t > l ? () => setState(() => _t -= l) : null,
            tambah: () => setState(() => _t += l),
          ),
          BarisAtur(
            'Set',
            '$_b',
            kurang: _b > 1 ? () => setState(() => _b--) : null,
            tambah: _b < 10 ? () => setState(() => _b++) : null,
          ),
        ]),
        const SizedBox(height: 18),
        TombolBesar('Simpan', tap: () => _simpan({'target': _t, 'babak': _b})),
        TextButton(
          onPressed: () => _simpan({'aktif': 0}),
          child: Text('Lepas dari latihan', style: isi(15, tebal: 700)),
        ),
      ],
    );
  }
}

class LagiCapek extends StatefulWidget {
  const LagiCapek(this.p, {super.key});
  final Pengendali p;

  @override
  State<LagiCapek> createState() => _LagiCapekState();
}

class _LagiCapekState extends State<LagiCapek> {
  int _libur = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.p.diri;
    final sedang = d.libur.contains(kunciTanggal(widget.p.hariIni));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tetap dihitung satu tapak penuh.', style: isi(16)),
        const SizedBox(height: 14),
        for (final x in ['Peregangan', 'Jalan di tempat', 'Satu set saja']) ...[
          TombolBesar(
            x,
            utama: false,
            tap: () async {
              await d.catatLatihan(null, 5, 0, ringan: true);
              if (context.mounted) Navigator.pop(context);
            },
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        if (sedang)
          TombolBesar(
            'Sudah sehat, mulai lagi',
            tap: () async {
              await d.batalLibur();
              if (context.mounted) Navigator.pop(context);
            },
          )
        else ...[
          Bagian(
            'Aku sakit, liburkan',
            Pilihanku(
              const [1, 3, 7],
              (n) => n == 1
                  ? 'Hari ini'
                  : n == 7
                  ? '1 minggu'
                  : '$n hari',
              aktif: (n) => n == _libur,
              tap: (n) => setState(() => _libur = n),
            ),
          ),
          TombolBesar(
            'Liburkan',
            tap: _libur == 0
                ? null
                : () async {
                    await d.liburkan(_libur);
                    if (context.mounted) Navigator.pop(context);
                  },
          ),
        ],
      ],
    );
  }
}

class SesiLatihan extends StatefulWidget {
  const SesiLatihan(this.p, {super.key});
  final Pengendali p;

  @override
  State<SesiLatihan> createState() => _SesiLatihanState();
}

class _SesiLatihanState extends State<SesiLatihan> {
  late final _daftar = widget.p.diri.gerakanAktif;
  int _i = 0, _babak = 1, _n = 0;

  /// Hasil tiap set untuk gerakan yang sedang dikerjakan.
  List<int> _hasil = [];
  final _semua = <(Gerakan, List<int>)>[];
  DateTime? _mulai, _istirahat;
  Timer? _detak;

  Gerakan get g => _daftar[_i];
  int get _perDetik => g.satuan == 'menit' ? 60 : 1;

  /// Dihitung dari jam, jadi tetap benar walau layarnya sempat mati.
  int get _berjalan => _mulai == null ? _n : DateTime.now().difference(_mulai!).inSeconds;
  int get _nilai => g.waktu ? _berjalan ~/ _perDetik : _n;
  int get _sisaIstirahat => _istirahat!.difference(DateTime.now()).inSeconds + 1;

  @override
  void initState() {
    super.initState();
    _detak = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_istirahat != null && _sisaIstirahat <= 0) {
        HapticFeedback.vibrate();
        _istirahat = null;
      } else if (_mulai == null && _istirahat == null) {
        return;
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _detak?.cancel();
    super.dispose();
  }

  Future<void> _setBeres() async {
    _hasil.add(_nilai);
    _mulai = null;
    _n = 0;
    final habisGerakan = _babak >= g.babak;
    if (habisGerakan) {
      _semua.add((g, _hasil));
      _hasil = [];
      if (_i + 1 >= _daftar.length) return _selesai();
      _i++;
      _babak = 1;
    } else {
      _babak++;
    }
    setState(() => _istirahat = DateTime.now().add(const Duration(seconds: 45)));
  }

  Future<void> _selesai() async {
    _detak?.cancel();
    final d = widget.p.diri;
    final nav = Navigator.of(context);
    for (final (g, h) in _semua) {
      final jumlah = h.fold(0, (a, b) => a + b);
      if (jumlah > 0) await d.catatLatihan(g.id, jumlah, h.reduce((a, b) => a > b ? a : b));
    }
    nav.pop();
    if (_semua.isEmpty || !nav.mounted) return;
    await bukaLembar<void>(
      nav.context,
      'Latihan beres',
      _Beres(widget.p, [for (final (g, _) in _semua) g], [for (final (_, h) in _semua) h]),
    );
  }

  Future<void> _berhenti() async {
    final ada = _semua.isNotEmpty || _hasil.isNotEmpty;
    if (ada && _hasil.isNotEmpty) _semua.add((g, _hasil));
    ada ? await _selesai() : Navigator.pop(context);
  }

  String _jam(int d) => '${d ~/ 60}.${(d % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _semua.isEmpty && _hasil.isEmpty,
    onPopInvokedWithResult: (sudah, _) {
      if (!sudah) _berhenti();
    },
    child: Scaffold(
      backgroundColor: Warna.hijauTua,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: _berhenti,
                    child: Text('Berhenti', style: isi(16, tebal: 700, warna: Colors.white)),
                  ),
                  const Spacer(),
                  Text(
                    'Set $_babak dari ${g.babak}',
                    style: isi(16, tebal: 600, warna: KartuHijau.redup),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(child: _istirahat != null ? _jeda() : _kerja()),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _jeda() => Column(
    children: [
      Text('Istirahat dulu', style: judul(30, warna: Colors.white)),
      const SizedBox(height: 18),
      Text(_jam(_sisaIstirahat), style: judul(84, tebal: 800, warna: Warna.kuning)),
      const SizedBox(height: 8),
      Text(
        'Berikutnya set $_babak, ${g.nama.toLowerCase()} ${g.target} ${g.satuan}',
        textAlign: TextAlign.center,
        style: isi(16, warna: KartuHijau.redup),
      ),
      const SizedBox(height: 28),
      TombolBesar('Lanjut sekarang', tap: () => setState(() => _istirahat = null)),
      const SizedBox(height: 10),
      TombolBesar(
        'Tambah 15 detik',
        utama: false,
        tap: () => setState(() => _istirahat = _istirahat!.add(const Duration(seconds: 15))),
      ),
    ],
  );

  Widget _kerja() {
    final cukup = _nilai >= g.target;
    return Column(
      children: [
        Text(
          g.nama,
          textAlign: TextAlign.center,
          style: judul(34, warna: Colors.white),
        ),
        const SizedBox(height: 24),
        Semantics(
          button: true,
          label: g.waktu ? 'Mulai atau jeda' : 'Tambah satu hitungan',
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                if (!g.waktu) {
                  _n++;
                } else if (_mulai == null) {
                  _mulai = DateTime.now().subtract(Duration(seconds: _n));
                } else {
                  _n = _berjalan;
                  _mulai = null;
                }
              });
            },
            child: Container(
              width: 220,
              height: 220,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cukup ? Warna.kuning : Warna.hijauMuda,
                shape: BoxShape.circle,
              ),
              child: Text(
                g.waktu ? _jam(_berjalan) : '$_n',
                style: judul(g.waktu ? 60 : 92, tebal: 800, warna: Warna.teks),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('dari ${g.target} ${g.satuan}', style: isi(18, tebal: 700, warna: Colors.white)),
        const SizedBox(height: 6),
        Text(
          cukup
              ? 'Target tercapai. Boleh lanjut kalau masih kuat.'
              : g.waktu
              ? (_mulai == null ? 'Ketuk lingkaran untuk mulai.' : 'Ketuk lagi untuk jeda.')
              : 'Ketuk lingkaran tiap satu kali.',
          textAlign: TextAlign.center,
          style: isi(15, warna: KartuHijau.redup),
        ),
        const SizedBox(height: 28),
        TombolBesar('Set selesai', tap: _berjalan > 0 ? _setBeres : null),
      ],
    );
  }
}

class _Beres extends StatelessWidget {
  const _Beres(this.p, this.gerakan, this.hasil);
  final Pengendali p;
  final List<Gerakan> gerakan;
  final List<List<int>> hasil;

  @override
  Widget build(BuildContext context) {
    final naik = gerakan.where(p.diri.siapNaik).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in gerakan.indexed)
          Text(
            '${g.nama} ${hasil[i].fold(0, (a, b) => a + b)} ${g.satuan}',
            style: isi(18, tebal: 700),
          ),
        const SizedBox(height: 14),
        if (naik != null) ...[
          Text('${naik.nama} lagi lancar. Mau naik sedikit?', style: isi(16)),
          const SizedBox(height: 14),
          TombolBesar(
            'Naik jadi ${naik.naik} ${naik.satuan}',
            tap: () async {
              await p.diri.simpanGerakan({'target': naik.naik}, id: naik.id);
              if (context.mounted) Navigator.pop(context);
            },
          ),
          const SizedBox(height: 8),
        ],
        TombolBesar(
          naik == null ? 'Tutup' : 'Tetap ${naik.target} ${naik.satuan}',
          utama: naik == null,
          tap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
