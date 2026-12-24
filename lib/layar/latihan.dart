import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/evaluasi.dart';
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

/// Latihan hari ini dengan tombol mulainya.
class KartuLatihan extends StatelessWidget {
  const KartuLatihan(this.p, {super.key, this.pilih});
  final Pengendali p;

  /// Dipakai kalau belum ada gerakan.
  final VoidCallback? pilih;

  @override
  Widget build(BuildContext context) {
    final d = p.diri;
    final h = p.hariIni;
    final aktif = d.gerakanAktif;
    final sudah = d.sudahLatihan(h);
    return KartuHijau(
      atas: aktif.isEmpty
          ? 'Mulai dari yang terlalu mudah untuk ditolak'
          : d.libur.contains(kunciTanggal(h))
          ? 'Sedang libur, tidak dihitung bolong'
          : sudah || d.jadwalLatihan(h)
          ? 'Workout hari ini'
          : 'Hari ini istirahat, tapi boleh gerak',
      besar: aktif.isEmpty
          ? 'Pilih gerakan'
          : sudah
          ? 'Beres'
          : '${aktif.first.nama} ${aktif.first.target} ${aktif.first.satuan}',
      bawah: aktif.isEmpty || sudah
          ? null
          : [
              '${aktif.first.babak} set',
              if (aktif.length > 1)
                'lalu ${aktif.skip(1).map((g) => g.nama.toLowerCase()).join(', ')}',
            ].join(', '),
      isinya: aktif.isEmpty
          ? pilih == null
                ? null
                : TombolBesar('Pilih gerakan pertama', tap: pilih)
          : Column(
              children: [
                TombolBesar(
                  sudah ? 'Latihan lagi' : 'Mulai latihan',
                  tap: () => buka(context, SesiLatihan(p)),
                ),
                TextButton(
                  onPressed: () => bukaLembar<void>(context, 'Versi 5 menit saja', LagiCapek(p)),
                  child: Text(
                    'Lagi capek',
                    style: isi(
                      15,
                      tebal: 600,
                      warna: Colors.white,
                    ).copyWith(decoration: TextDecoration.underline, decorationColor: Colors.white),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Pengaturan hari dan gerakan.
class LayarLatihan extends StatelessWidget {
  const LayarLatihan(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Workout', (context) {
    final d = p.diri;
    return [
      KartuLatihan(p),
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
        for (final g in d.gerakanAktif)
          BarisMenu(
            g.nama,
            '${g.babak} set, ${g.target} ${g.satuan}',
            () => bukaLembar<void>(context, g.nama, _IsiGerakan(p, g)),
          ),
        BarisMenu(
          'Tambah gerakan',
          'Push-up, squat, atau buatan sendiri',
          () => bukaLembar<void>(context, 'Tambah gerakan', _TambahGerakan(p)),
        ),
      ]),
      const SizedBox(height: 14),
      Kartu([
        BarisMenu(
          'Perkembangan badan',
          'Rekor dan kalender latihan',
          () => buka(context, LayarBadan(p)),
        ),
      ]),
    ];
  });
}

class LayarBadan extends StatefulWidget {
  const LayarBadan(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarBadan> createState() => _LayarBadanState();
}

class _LayarBadanState extends State<LayarBadan> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);

  /// Jumlah latihan dan jadwalnya di satu bulan, sampai hari ini.
  (int, int) _hitung(DateTime b) {
    final akhir = DateTime(b.year, b.month + 1, 0);
    final hari = hariDi(b, akhir.isAfter(p.hariIni) ? p.hariIni : akhir).toList();
    return (
      hari.where(p.diri.sudahLatihan).length,
      hari.where((x) => p.diri.jadwalLatihan(x)).length,
    );
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Perkembangan badan', (context) {
    final d = p.diri;
    final h = p.hariIni;
    final (jumlah, jadwal) = _hitung(_bulan);
    final bulanLalu = DateTime(_bulan.year, _bulan.month - 1);
    final (lalu, _) = _hitung(bulanLalu);
    final berat = d.berat.entries.lastOrNull;
    final rekor = [
      for (final g in d.gerakanAktif)
        if (d.rekor(g.id) != null) (g, d.rekor(g.id)!),
    ];
    final utama = rekor.firstOrNull?.$1;
    final tiap = <(DateTime, double)>[];
    if (utama != null) {
      for (var i = 2; i >= 0; i--) {
        final b = DateTime(_bulan.year, _bulan.month - i);
        final l = d.latihan
            .where((x) => x.gerakan == utama.id && x.tanggal.startsWith(kunciBulan(b)))
            .toList();
        if (l.isNotEmpty) tiap.add((b, l.fold(0, (a, x) => a + x.terbaik) / l.length));
      }
    }
    final puncak = tiap.fold(1.0, (a, x) => x.$2 > a ? x.$2 : a);
    return [
      NavBulan(_bulan, h, (b) => setState(() => _bulan = b)),
      const SizedBox(height: 10),
      Kalender(
        _bulan,
        h,
        warna: (x) => d.sudahLatihan(x)
            ? (Warna.hijauTua, Colors.white)
            : d.libur.contains(kunciTanggal(x))
            ? (Warna.hijauMuda, Warna.teks)
            : x == h && d.jadwalLatihan(x)
            ? (Warna.kuning, Warna.teks)
            : (Colors.white, Warna.teksRedup),
        putus: (x) => x != h && d.jadwalLatihan(x) && !d.sudahLatihan(x),
        kaki: jadwal == 0
            ? '$jumlah kali latihan di ${namaBulan[_bulan.month - 1]}.'
            : '$jumlah dari $jadwal jadwal sudah dikerjakan.'
                  '${lalu > 0 ? ' ${namaBulan[bulanLalu.month - 1]} $lalu kali.' : ''}',
      ),
      if (rekor.isNotEmpty) ...[
        const SubJudul('Rekor'),
        Kartu([
          for (final (g, r) in rekor)
            BarisNilai(
              g.nama,
              '${r.terbaik} ${g.satuan}',
              ket: tanggalPendek(DateTime.parse(r.tanggal)),
            ),
        ]),
      ],
      if (tiap.isNotEmpty) ...[
        SubJudul('${utama!.nama} per latihan'),
        Kotak(
          Column(
            children: [
              for (final (i, (b, n)) in tiap.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 88,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(namaBulan[b.month - 1], style: isi(15, tebal: 600)),
                        ),
                      ),
                      Expanded(
                        child: Palang(
                          n / puncak,
                          i == tiap.length - 1 ? Warna.hijauTua : const Color(0xFFB5C8BE),
                          tinggi: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${n.round()} ${utama.satuan}', style: isi(15, tebal: 700)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 14),
      Kartu([
        BarisNilai(
          'Berat badan',
          berat == null ? '' : '${(berat.value / 1000).toStringAsFixed(1)} kg'.replaceAll('.', ','),
          ket: berat == null
              ? 'Belum dicatat'
              : 'Dicatat ${kecil(sebutHari(DateTime.parse(berat.key), h))}',
          kanan: TextButton(
            onPressed: () => bukaLembar<void>(context, 'Berat badan', _Berat(p, berat?.value)),
            style: TextButton.styleFrom(
              backgroundColor: Warna.dasar,
              minimumSize: const Size(72, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: Text('Catat', style: isi(14, tebal: 700)),
          ),
        ),
        BarisMenu('Atur latihan', 'Hari dan gerakannya', () => buka(context, LayarLatihan(p))),
      ]),
      if (d.sudahLatihan(h)) ...[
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
  late final d = widget.p.diri;
  late final _pilihan = [
    if (d.gerakanAktif.firstOrNull case final g?) '${g.nama} ${(g.target / 2).ceil()} ${g.satuan}',
    'Peregangan',
    'Jalan di tempat',
  ];
  String _x = 'Peregangan';
  bool _sakit = false;
  int _libur = 1;

  Future<void> _beres(Future<void> Function() f) async {
    await f();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Tetap dihitung satu tapak penuh.', style: isi(16, warna: Warna.teksRedup)),
      const SizedBox(height: 14),
      Pilihanku(_pilihan, (x) => x, aktif: (x) => x == _x, tap: (x) => setState(() => _x = x)),
      const SizedBox(height: 18),
      TombolBesar(
        'Kerjakan yang ini',
        tap: () => _beres(() => d.catatLatihan(null, 5, 0, ringan: true)),
      ),
      const SizedBox(height: 14),
      if (d.libur.contains(kunciTanggal(widget.p.hariIni)))
        TombolBesar('Sudah sehat, mulai lagi', utama: false, tap: () => _beres(d.batalLibur))
      else if (_sakit) ...[
        Bagian(
          'Libur berapa lama?',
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
        TombolBesar('Liburkan', utama: false, tap: () => _beres(() => d.liburkan(_libur))),
      ] else
        Row(
          children: [
            Expanded(
              child: TombolBesar(
                'Aku sakit',
                utama: false,
                tap: () => setState(() => _sakit = true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TombolBesar(
                'Lewati hari ini',
                utama: false,
                tap: () => _beres(() => d.liburkan(1)),
              ),
            ),
          ],
        ),
    ],
  );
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

  /// Panjang istirahat dalam detik.
  int _lama = 45;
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
    setState(() {
      _lama = 45;
      _istirahat = DateTime.now().add(Duration(seconds: _lama));
    });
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
      backgroundColor: _istirahat == null ? Warna.hijauTua : Warna.hijauMuda,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: _berhenti,
                    child: Text(
                      'Berhenti',
                      style: isi(
                        16,
                        tebal: 700,
                        warna: _istirahat == null ? Colors.white : Warna.teks,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Set $_babak dari ${g.babak}',
                    style: isi(
                      16,
                      tebal: 600,
                      warna: _istirahat == null ? KartuHijau.redup : Warna.teks,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Align(
                  alignment: const Alignment(0, -0.6),
                  child: SingleChildScrollView(child: _istirahat != null ? _jeda() : _kerja()),
                ),
              ),
              if (_istirahat != null) ...[
                TombolBesar(
                  'Tambah 15 detik',
                  utama: false,
                  tap: () => setState(() {
                    _istirahat = _istirahat!.add(const Duration(seconds: 15));
                    _lama += 15;
                  }),
                ),
                const SizedBox(height: 10),
                TombolBesar('Lanjut sekarang', tap: () => setState(() => _istirahat = null)),
              ] else
                TombolBesar('Set selesai', tap: _berjalan > 0 ? _setBeres : null),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _jeda() => Column(
    children: [
      Text('Istirahat dulu', style: judul(34)),
      const SizedBox(height: 28),
      Cincin(
        _sisaIstirahat / _lama,
        Warna.hijauTua,
        const Color(0x66FFFFFF),
        Text(_jam(_sisaIstirahat), style: judul(72, tebal: 800)),
      ),
      const SizedBox(height: 24),
      Text(
        'Berikutnya set $_babak, ${g.nama.toLowerCase()} ${g.target} ${g.satuan}',
        textAlign: TextAlign.center,
        style: isi(16),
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
              width: 280,
              height: 280,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cukup ? Warna.kuning : Warna.hijauMuda,
                shape: BoxShape.circle,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    g.waktu ? _jam(_berjalan) : '$_n',
                    style: judul(g.waktu ? 72 : 112, tebal: 800, warna: Warna.teks),
                  ),
                  Text('dari ${g.target} ${g.satuan}', style: isi(18, tebal: 600)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          cukup
              ? 'Target tercapai. Boleh lanjut kalau masih kuat.'
              : g.waktu
              ? (_mulai == null ? 'Ketuk lingkaran untuk mulai.' : 'Ketuk lagi untuk jeda.')
              : 'Ketuk lingkaran tiap satu kali.',
          textAlign: TextAlign.center,
          style: isi(15, warna: KartuHijau.redup),
        ),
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
