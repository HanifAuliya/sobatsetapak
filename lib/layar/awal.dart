import 'package:material_ui/material_ui.dart';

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
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart';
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
  final _impian = TextEditingController();

  /// Null berarti pengaturan alarm yang sudah ada tidak diubah.
  Suara? _suara;
  late final Set<String> _sunnah = {for (final s in p.sunnah) s.nama};

  late final _gaji = Nominal(p.uang.gaji);
  int _tanggal = 1;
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

  Future<void> _selesai() async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    await p.simpanNama(_nama.text.trim());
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
      await p.uang.simpanTetap(e.key, e.value.nilai, _tanggal, 3);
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
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Semantics(
                            label: 'Langkah $_langkah dari 6',
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 1; i <= 6; i++)
                                  Container(
                                    width: i == _langkah ? 28 : 12,
                                    height: 12,
                                    margin: const EdgeInsets.symmetric(horizontal: 3),
                                    decoration: BoxDecoration(
                                      color: i <= _langkah ? Warna.kuning : const Color(0xFFC3D3C9),
                                      borderRadius: BorderRadius.circular(6),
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
    Text(j, style: judul(30)),
    const SizedBox(height: 6),
    Text(k, style: isi(16, warna: Warna.teksRedup)),
    const SizedBox(height: 22),
  ];

  List<Widget> _isi() {
    void ubah([Object? _]) => setState(() {});
    switch (_langkah) {
      case 1:
        final n = _nama.text.trim();
        return [
          ..._kepala('Kenalan dulu, yuk', 'Cuma sekali di awal. Tanpa email dan kata sandi.'),
          Center(
            child: CircleAvatar(
              radius: 52,
              backgroundColor: Warna.hijauTua,
              child: Text(
                n.isEmpty ? '?' : n.characters.first.toUpperCase(),
                style: judul(46, tebal: 800, warna: Warna.kuning),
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
        ];
      case 2:
        return [
          ..._kepala('Mau sampai ke mana?', 'Tulis satu impian utama. Ini jadi puncak bukitmu.'),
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
              const [Suara.nada, Suara.azan, Suara.getar],
              (s) => s.nama,
              aktif: (s) =>
                  s == (_suara ?? (p.atur.values.map((a) => a.suara).toSet().singleOrNull)),
              tap: (s) => setState(() => _suara = s),
            ),
          ),
          if (_suara == Suara.azan) ...[
            Kartu([
              BarisMenu(
                'File azan',
                p.namaAzan ?? 'Pilih dari HP. Sebelum dipilih, yang bunyi nada biasa.',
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
          Kartu([
            for (final (i, n) in namaPos.indexed)
              BarisNilai(
                '$n ${p.uang.pembagian[i]}%',
                rupiah(_gaji.nilai * p.uang.pembagian[i] ~/ 100),
                kanan: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: warnaPos[i], shape: BoxShape.circle),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          Kartu([
            BarisAtur(
              'Tanggal gajian',
              '$_tanggal',
              kurang: _tanggal > 1 ? () => setState(() => _tanggal--) : null,
              tambah: _tanggal < 31 ? () => setState(() => _tanggal++) : null,
            ),
          ]),
          const SizedBox(height: 18),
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
            Kartu([
              BarisAtur(
                _gerak!,
                '$_target',
                ket: '$sat per set',
                kurang: _target > l ? () => setState(() => _target -= l) : null,
                tambah: () => setState(() => _target += l),
              ),
            ]),
            const SizedBox(height: 18),
            Bagian(
              'Hari latihan',
              Pilihanku(
                List.generate(7, (i) => i),
                (i) => namaHariPendek[i],
                aktif: (i) => _hari & (1 << i) != 0,
                tap: (i) => setState(() => _hari ^= 1 << i),
              ),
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

class _Pembuka extends StatelessWidget {
  const _Pembuka(this.mulai);
  final VoidCallback mulai;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Warna.hijauTua,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(child: Center(child: LogoJejak(180))),
            Text(
              'Sobat\nSetapak',
              style: judul(54, tebal: 800, warna: Colors.white).copyWith(height: 1),
            ),
            const SizedBox(height: 14),
            Text('Langkah kecil, hidup terarah.', style: isi(19, warna: KartuHijau.redup)),
            const SizedBox(height: 32),
            TombolBesar('Mulai satu langkah', tap: mulai),
          ],
        ),
      ),
    ),
  );
}
