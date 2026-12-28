import 'package:material_ui/material_ui.dart';

import '../data/haid.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'izin.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'logo.dart';
import 'lokasi.dart';
import 'pembuka.dart';
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart';
import 'gajian.dart';
import 'umum.dart';

/// Layar pembuka lalu enam langkah. Jawabannya baru disimpan di akhir, kecuali lokasi dan
/// azan yang memang langsung dipakai.
class LayarAwal extends StatefulWidget {
  const LayarAwal(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarAwal> createState() => _LayarAwalState();
}

class _LayarAwalState extends State<LayarAwal> with WidgetsBindingObserver {
  Pengendali get p => widget.p;
  int _langkah = 0;
  bool _sibuk = false;

  late final _nama = TextEditingController(text: p.nama);
  late Kelamin? _kelamin = p.kelamin;
  final _impian = TextEditingController();

  /// Null berarti pengaturan alarm yang sudah ada tidak diubah.
  Suara? _suara;
  late final Set<String> _sunnah = {for (final s in p.sunnah) s.nama};

  late final _gaji = Nominal(p.uang.gaji);
  int _tanggal = 1;
  bool _lain = false;
  final _tetap = <String, Nominal>{};

  String? _gerak;
  int _target = 5;
  int _hari = 42; // Selasa, Kamis, Sabtu

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in [_nama, _impian, _gaji, ..._tetap.values]) {
      c.dispose();
    }
    super.dispose();
  }

  // Kembali dari pengaturan HP, izinnya dibaca lagi.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) p.muat();
  }

  void _lanjut() {
    FocusScope.of(context).unfocus();
    _langkah == 6 ? _selesai() : setState(() => _langkah++);
  }

  /// Melewati satu langkah berarti isiannya dianggap kosong.
  void _lewati() {
    setState(() {
      switch (_langkah) {
        case 2:
          _impian.clear();
        case 4:
          _gaji.clear();
          _tetap.clear();
        case 5:
          _gerak = null;
      }
    });
    _lanjut();
  }

  /// Null kalau suara tiap waktunya berbeda-beda.
  Suara? get _suaraTerpilih => _suara ?? p.atur.values.map((a) => a.suara).toSet().singleOrNull;

  Future<void> _selesai() async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    await p.simpanNama(_nama.text.trim());
    if (_kelamin != null) await p.aturKelamin(_kelamin!);
    if (_impian.text.trim().isNotEmpty) {
      await p.diri.simpanImpian({'nama': _impian.text.trim()});
    }
    if (_suara != null) {
      await p.simpanAtur({for (final e in p.atur.entries) e.key: e.value.ubah(suara: _suara)});
    }
    for (final n in {...ketSunnah.keys, ..._sunnah}) {
      await p.aturSunnah(n, _sunnah.contains(n));
    }
    if (_gaji.nilai > 0) await p.uang.simpanGaji(_gaji.nilai, tanggal: _tanggal);
    for (final e in _tetap.entries.where((e) => e.value.nilai > 0)) {
      await p.uang.simpanTetap(e.key, e.value.nilai, _tanggal == 0 ? 31 : _tanggal, 3);
    }
    if (_gerak != null) {
      await p.diri.simpanGerakan({
        'nama': _gerak,
        'satuan': gerakanAwal[_gerak]!.$1,
        'target': _target,
      });
      await p.diri.simpanHariLatihan(_hari);
    }
    await p.simpanPengaturan('awal_selesai', '1');
  }

  @override
  Widget build(BuildContext context) => _langkah == 0
      ? _Pembuka(_lanjut)
      : PopScope(
          canPop: false,
          onPopInvokedWithResult: (sudah, _) {
            if (!sudah) setState(() => _langkah--);
          },
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Kembali',
                          onPressed: () => setState(() => _langkah--),
                          icon: const Ikon(Bentuk.kiri),
                        ),
                        Expanded(
                          child: Semantics(
                            label: 'Langkah $_langkah dari 6',
                            child: Row(
                              children: [
                                for (var i = 1; i <= 6; i++)
                                  Padding(
                                    padding: EdgeInsets.only(left: 6, top: i.isEven ? 8 : 0),
                                    child: RotatedBox(
                                      quarterTurns: 1,
                                      child: Tapak(
                                        i <= _langkah ? Warna.kuning : const Color(0xFFC3D3C9),
                                        ukuran: 23,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (_langkah > 1 && _langkah < 6)
                          TextButton(
                            onPressed: _lewati,
                            child: Text('Lewati', style: isi(15, tebal: 700)),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(_langkah),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      child: ListenableBuilder(
                        listenable: p,
                        builder: (context, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _isi(),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: TombolBesar(
                      _langkah == 6 ? 'Mulai melangkah' : 'Lanjut',
                      tap: _sibuk || _langkah == 1 && _nama.text.trim().isEmpty ? null : _lanjut,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

  List<Widget> _kepala(String j, String k) => [
    Text(j, style: judul(34, tebal: 800)),
    const SizedBox(height: 10),
    Text(k, style: isi(16, warna: Warna.teksRedup)),
    const SizedBox(height: 22),
  ];

  Widget _pos(int i) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 12,
        height: 12,
        margin: const EdgeInsets.only(top: 5, right: 8),
        decoration: BoxDecoration(color: warnaPos[i], shape: BoxShape.circle),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${namaPos[i]} ${p.uang.pembagian[i]}%', style: isi(15, tebal: 600)),
            Text(
              rupiah(_gaji.nilai * p.uang.pembagian[i] ~/ 100),
              style: isi(15, warna: Warna.teksRedup),
            ),
          ],
        ),
      ),
    ],
  );

  List<Widget> _isi() {
    void ubah([Object? _]) => setState(() {});
    switch (_langkah) {
      case 1:
        final n = _nama.text.trim();
        return [
          ..._kepala('Kenalan dulu, yuk', 'Cuma sekali di awal. Tanpa email dan kata sandi.'),
          Center(
            child: CircleAvatar(
              radius: 64,
              backgroundColor: Warna.hijauTua,
              child: Text(
                n.isEmpty ? '?' : n.characters.first.toUpperCase(),
                style: judul(56, tebal: 800, warna: Warna.kuning),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Bagian('Nama panggilan', Isian(_nama, petunjuk: 'Mau dipanggil apa?', ubah: ubah)),
          Text(
            n.isEmpty
                ? 'Isi nama dulu supaya aku bisa menyapa kamu.'
                : 'Nanti aku sapa kamu “Halo, $n”.',
            style: isi(15, warna: Warna.teksRedup),
          ),
          const SizedBox(height: 18),
          PilihKelamin(_kelamin, (k) => setState(() => _kelamin = k)),
        ];
      case 2:
        return [
          ..._kepala('Mau sampai ke mana?', 'Tulis satu impian utama. Ini jadi puncak bukitmu.'),
          Container(
            height: 210,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            decoration: BoxDecoration(
              color: Warna.hijauTua,
              borderRadius: BorderRadius.circular(28),
            ),
            child: CustomPaint(
              painter: const _Bukit(),
              child: Align(
                alignment: Alignment.topCenter,
                child: Text(
                  _impian.text.trim().isEmpty ? 'Puncakmu' : _impian.text.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: judul(23, warna: Colors.white),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Bagian('Impian utamaku', Isian(_impian, petunjuk: 'Misalnya Umrah', ubah: ubah)),
          Bagian(
            'Atau mulai dari contoh',
            Pilihanku(
              const ['Umrah', 'Lanjut S2', 'Badan lebih fit', 'Rumah sendiri'],
              (x) => x,
              aktif: (x) => _impian.text == x,
              tap: (x) => setState(() => _impian.text = x),
            ),
          ),
          Text(
            'Biaya, target, dan langkahnya bisa diisi nanti di menu Setapak.',
            style: isi(15, warna: Warna.teksRedup),
          ),
        ];
      case 3:
        return [
          ..._kepala('Biar sholatnya terjaga', 'Jadwal dihitung dari lokasimu, langsung di HP.'),
          Kartu([
            BarisMenu(
              'Lokasi',
              p.lokasi?.nama ?? 'Belum dipilih',
              () => bukaLembar<void>(context, 'Lokasi', PilihLokasi(p)),
            ),
          ]),
          const SizedBox(height: 18),
          Bagian(
            'Suara alarm',
            Pilihanku(
              const [Suara.azan, Suara.nada, Suara.getar],
              (s) => s.nama,
              aktif: (s) => s == _suaraTerpilih,
              tap: (s) => setState(() => _suara = s),
            ),
          ),
          if (_suaraTerpilih == Suara.azan) ...[
            Kartu([
              BarisMenu(
                'Rekaman azan',
                p.namaAzan ?? 'Azan bawaan. Ketuk kalau mau pakai file sendiri.',
                p.pilihAzan,
              ),
            ]),
            const SizedBox(height: 18),
          ],
          Bagian(
            'Sunnah yang mau dilacak',
            Pilihanku(
              ketSunnah.keys,
              (x) => x,
              aktif: _sunnah.contains,
              tap: (x) => setState(() => _sunnah.remove(x) || _sunnah.add(x)),
            ),
          ),
          Text('Pilih satu atau dua dulu juga cukup.', style: isi(15, warna: Warna.teksRedup)),
        ];
      case 4:
        return [
          ..._kepala('Uangmu dibagi dulu', 'Baru dibelanjakan. Semua bisa diubah nanti.'),
          Bagian('Gaji per bulan', IsianUang(_gaji, ubah: ubah)),
          PalangPos(p.uang.pembagian),
          const SizedBox(height: 10),
          for (final k in [0, 2])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final i in [k, k + 1]) Expanded(child: _pos(i)),
                ],
              ),
            ),
          Bagian(
            'Tanggal gajian',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pilihanku(
                  const [1, 25, 0, -1],
                  (x) => switch (x) {
                    0 => 'Hari terakhir',
                    -1 => 'Lainnya',
                    _ => '$x',
                  },
                  aktif: (x) => x == -1 ? _lain : !_lain && _tanggal == x,
                  tap: (x) => setState(() {
                    _lain = x == -1;
                    if (!_lain) _tanggal = x;
                  }),
                ),
                if (_lain) ...[
                  const SizedBox(height: 12),
                  KisiTanggal(_tanggal, (x) => setState(() => _tanggal = x)),
                ],
                const SizedBox(height: 8),
                Text(
                  'Nanti kamu tinggal konfirmasi saat gajinya masuk.',
                  style: isi(15, warna: Warna.teksRedup),
                ),
              ],
            ),
          ),
          Bagian(
            'Pasti keluar tiap bulan',
            Pilihanku(
              const ['Listrik', 'Internet', 'Paket data', 'Claude', 'Kos'],
              (x) => x,
              aktif: _tetap.containsKey,
              tap: (x) => setState(() {
                _tetap.containsKey(x) ? _tetap.remove(x) : _tetap[x] = Nominal();
              }),
            ),
          ),
          for (final e in _tetap.entries) Bagian(e.key, IsianUang(e.value, ubah: ubah)),
          if (_tetap.isNotEmpty)
            Text(
              'Tanggal bayarnya disamakan dengan gajian dulu, ubah di Pengeluaran tetap.',
              style: isi(15, warna: Warna.teksRedup),
            ),
        ];
      case 5:
        final sat = _gerak == null ? 'kali' : gerakanAwal[_gerak]!.$1;
        final l = sat == 'kali' ? 1 : 5;
        return [
          ..._kepala('Gerak sedikit dulu', 'Mulai dari yang terlalu mudah untuk ditolak.'),
          Bagian(
            'Gerakan pertama',
            Pilihanku(
              gerakanAwal.keys,
              (x) => x,
              aktif: (x) => x == _gerak,
              tap: (x) => setState(() {
                _gerak = x;
                _target = gerakanAwal[x]!.$2;
              }),
            ),
          ),
          if (_gerak != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: Warna.hijauTua,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Row(
                children: [
                  TombolBulat(
                    Bentuk.kurang,
                    'Kurangi',
                    _target > l ? () => setState(() => _target -= l) : null,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text('$_target', style: judul(48, tebal: 800, warna: Warna.kuning)),
                        Text('$sat per set', style: isi(15, warna: KartuHijau.redup)),
                      ],
                    ),
                  ),
                  TombolBulat(Bentuk.tambah, 'Tambah', () => setState(() => _target += l)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Bagian(
              'Hari latihan',
              Petak(7, [
                for (var i = 0; i < 7; i++)
                  (namaHariPendek[i], _hari & (1 << i) != 0, () => setState(() => _hari ^= 1 << i)),
              ], latar: Colors.white),
            ),
            Text(
              'Hari lain istirahat, tidak dihitung bolong.',
              style: isi(15, warna: Warna.teksRedup),
            ),
          ],
        ];
      default:
        return [..._kepala('Izin terakhir', 'Semua catatanmu disimpan di HP ini.'), LembarIzin(p)];
    }
  }
}

/// Bukit dengan jalan setapak ke benderanya.
class _Bukit extends CustomPainter {
  const _Bukit();

  @override
  void paint(Canvas c, Size s) {
    // Ruang gambarnya termasuk jarak tepi kartu.
    c
      ..translate(-20, 0)
      ..scale((s.width + 40) / 350, 1);
    c
      ..drawPath(
        Path()
          ..moveTo(0, 192)
          ..cubicTo(90, 170, 130, 96, 180, 96)
          ..cubicTo(230, 96, 280, 150, 350, 162)
          ..lineTo(350, 200)
          ..lineTo(0, 200)
          ..close(),
        Paint()..color = Warna.hijau,
      )
      ..drawPath(
        Path()
          ..moveTo(180, 98)
          ..cubicTo(160, 140, 215, 140, 208, 160)
          ..cubicTo(200, 178, 130, 180, 96, 200),
        Paint()
          ..color = const Color(0xFF3A8A70)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 16,
      )
      ..drawRect(const Rect.fromLTWH(178, 56, 4, 42), Paint()..color = Colors.white)
      ..drawPath(
        Path()
          ..moveTo(182, 56)
          ..lineTo(208, 66)
          ..lineTo(182, 76)
          ..close(),
        Paint()..color = Warna.kuning,
      );
  }

  @override
  bool shouldRepaint(_Bukit l) => false;
}

class _Pembuka extends StatelessWidget {
  const _Pembuka(this.mulai);
  final VoidCallback mulai;

  @override
  Widget build(BuildContext context) =>
      Pemandangan(bawah: [TombolBesar('Mulai satu langkah', tap: mulai)]);
}
