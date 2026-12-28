import 'package:material_ui/material_ui.dart';

import '../data/cadangan.dart';
import '../data/haid.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../data/pengingat.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'atur_alarm.dart';
import 'foto_impian.dart';
import 'gajian.dart';
import 'gambar.dart';
import 'haid.dart';
import 'impian.dart';
import 'izin.dart';
import 'kunci.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'lokasi.dart';
import 'panggung.dart';
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart';
import 'minggu.dart' show jamMenit;
import 'umum.dart';

class LayarProfil extends StatelessWidget {
  const LayarProfil(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Profil', (context) {
    final u = p.uang, d = p.diri;
    final pin = p.pengaturan.containsKey('pin');
    final cadangan = p.pengaturan['cadangan_terakhir'];
    final contoh = ModeContoh.dari(context);
    return [
      _KartuNama(p),
      const SubJudul('Sholat'),
      Kartu([
        BarisMenu(
          'Lokasi',
          '',
          lambang: const (Gambar.lokasi, Warna.ubinHijau),
          () => bukaLembar<void>(context, 'Lokasi', PilihLokasi(p)),
          samping: p.lokasi?.nama ?? 'Belum dipilih',
        ),
        BarisMenu(
          'Alarm dan koreksi menit',
          '',
          lambang: const (Gambar.bel, Warna.ubinKuning),
          () => bukaLembar<void>(context, 'Atur alarm', LembarAturAlarm(p, mulai: Waktu.subuh)),
          samping: 'Diatur tiap waktu',
        ),
        BarisMenu(
          'Izin alarm',
          '',
          lambang: const (Gambar.kunci, Warna.ubinAbu),
          () => bukaLembar<void>(context, 'Izin alarm', LembarIzin(p)),
          samping: p.izin?.lengkap == true ? 'Sudah aktif' : 'Ada yang belum aktif',
        ),
        BarisMenu(
          'Sunnah',
          '',
          lambang: const (Gambar.bulan, Warna.ubinHijau),
          () => buka(context, LayarSunnah(p)),
          samping: p.sunnah.isEmpty ? 'Belum ada' : p.sunnah.map((s) => s.nama).join(', '),
        ),
        if (p.kelamin != Kelamin.lakiLaki || p.haid.nyala)
          BarisMenu(
            'Haid',
            '',
            () => bukaHaid(context, p),
            lambang: const (Gambar.tetes, Warna.haidMuda),
            samping: p.haid.nyala ? 'Menyala' : 'Belum dinyalakan',
          ),
      ]),
      const SubJudul('Uang'),
      Kartu([
        BarisMenu(
          'Gajian',
          '',
          () => buka(context, LayarGajian(p)),
          lambang: const (Gambar.koin, Warna.ubinKuning),
          samping: u.gaji == 0
              ? 'Belum diisi'
              : '${rupiah(u.gaji)}, ${kecil(sebutTanggalGajian(u.tanggalGajian))}',
        ),
        BarisMenu(
          'Pembagian',
          '',
          lambang: const (Gambar.bagi, Warna.ubinOranye),
          () => buka(context, LayarPembagian(p)),
          samping: u.pembagian.join(' / '),
        ),
        BarisMenu(
          'Pengeluaran tetap',
          '',
          lambang: const (Gambar.kal, Warna.ubinAbu),
          () => buka(context, LayarTetap(p)),
          samping: rupiah(u.totalTetap),
        ),
      ]),
      const SubJudul('Workout'),
      Kartu([
        BarisMenu(
          d.gerakanAktif.isEmpty
              ? 'Belum ada gerakan'
              : d.gerakanAktif.map((g) => '${g.nama} ${g.target}').join(', '),
          '',
          () => buka(context, LayarLatihan(p)),
          lambang: const (Gambar.barbel, Warna.ubinOranye),
          samping: d.hariLatihan == 0
              ? 'Atur'
              : [
                  for (var i = 0; i < 7; i++)
                    if (d.hariLatihan & (1 << i) != 0) namaHariPendek[i],
                ].join(', '),
        ),
      ]),
      const SubJudul('Aplikasi'),
      Kartu([
        BarisMenu(
          'Pengingat',
          '',
          lambang: const (Gambar.bel, Warna.ubinKuning),
          () => buka(context, LayarPengingat(p)),
          samping: '${p.pengingatAktif.length + (p.alarmSholat ? 1 : 0)} aktif',
        ),
        // Data contoh hilang begitu ditutup, jadi tidak perlu dikunci atau dicadangkan.
        if (!contoh.aktif) ...[
          BarisMenu(
            'Kunci aplikasi',
            '',
            lambang: const (Gambar.kunci, Warna.ubinAbu),
            () => pin
                ? bukaLembar<void>(context, 'Kunci aplikasi', _AturPin(p))
                : buka(context, BuatPin(p)),
            samping: pin ? 'PIN aktif' : 'Belum dikunci',
          ),
          BarisMenu(
            'Cadangkan dan pulihkan',
            '',
            lambang: const (Gambar.unduh, Warna.ubinHijau),
            () => buka(context, LayarCadangan(p)),
            samping: cadangan == null
                ? 'Belum pernah'
                : sebutHari(DateTime.parse(cadangan), p.hariIni),
          ),
        ],
      ]),
      const SubJudul('Coba dan ulangi'),
      if (contoh.aktif) ...[
        TombolBesar('Kembali ke dataku', tap: contoh.tutup),
        const SizedBox(height: 8),
        TombolBesar(
          'Coba dari layar awal masuk',
          utama: false,
          tap: () async {
            Navigator.of(context).popUntil((r) => r.isFirst);
            await p.hapusSemua();
          },
        ),
        const Keterangan('Yang kamu ubah di sini tidak masuk ke catatan aslimu.'),
      ] else ...[
        _BukaContoh(contoh.buka),
        const Keterangan('Semua layar terisi data contoh. Catatan aslimu tidak berubah.'),
        TombolBesar(
          'Reset, mulai dari awal',
          utama: false,
          tap: () => bukaLembar<void>(context, 'Mulai dari awal?', _HapusSemua(p)),
        ),
        const Keterangan('Menghapus semua catatanmu di HP ini, lalu kembali ke layar awal masuk.'),
      ],
    ];
  });
}

/// Nama dan impian utama dengan bukitnya.
class _KartuNama extends StatelessWidget {
  const _KartuNama(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final nama = (p.nama ?? '').trim();
    return Material(
      color: Warna.hijauTua,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: Puncak())),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Warna.kuning,
                      child: Text(
                        nama.isEmpty ? '?' : nama.characters.first.toUpperCase(),
                        style: judul(26, tebal: 800),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        nama.isEmpty ? 'Belum ada nama' : nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: judul(26, warna: Colors.white),
                      ),
                    ),
                    TextButton(
                      onPressed: () => bukaLembar<void>(context, 'Tentang kamu', _TentangKamu(p)),
                      child: Text('Ubah', style: isi(15, tebal: 700, warna: Warna.kuning)),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                InkWell(
                  onTap: () => buka(context, LayarImpian(p)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Impian utama', style: isi(14, warna: KartuHijau.redup)),
                        Text(
                          p.diri.utama?.nama ?? 'Belum ada',
                          style: isi(18, tebal: 700, warna: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BukaContoh extends StatefulWidget {
  const _BukaContoh(this.buka);
  final Future<void> Function() buka;

  @override
  State<_BukaContoh> createState() => _BukaContohState();
}

class _BukaContohState extends State<_BukaContoh> {
  bool _sibuk = false;

  Future<void> _tekan() async {
    setState(() => _sibuk = true);
    try {
      await widget.buka();
    } catch (e, j) {
      debugPrint('Data contoh gagal dibuka: $e\n$j');
      if (mounted) pesan(context, 'Data contohnya belum bisa dibuka. Coba lagi.');
    }
    if (mounted) setState(() => _sibuk = false);
  }

  @override
  Widget build(BuildContext context) => TombolBesar(
    _sibuk ? 'Menyiapkan contoh...' : 'Lihat aplikasi penuh',
    tap: _sibuk ? null : _tekan,
  );
}

class _AturPin extends StatelessWidget {
  const _AturPin(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TombolBesar(
        'Ganti PIN',
        tap: () {
          final nav = Navigator.of(context)..pop();
          nav.push(MaterialPageRoute<void>(builder: (_) => BuatPin(p)));
        },
      ),
      const SizedBox(height: 8),
      TombolBesar(
        'Matikan PIN',
        utama: false,
        tap: () async {
          await p.simpanPengaturan('pin', null);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}

class LayarPengingat extends StatelessWidget {
  const LayarPengingat(this.p, {super.key});
  final Pengendali p;

  Future<void> _wajib(BuildContext context, bool nyala) async {
    if (!nyala) {
      final ok = await yakin(
        context,
        'Matikan alarm sholat?',
        'Lima waktu tidak akan bunyi lagi sampai kamu nyalakan. Kalau cuma mau satu waktu, '
            'pakai Atur alarm di layar Sholat.',
        'Matikan',
      );
      if (!ok) return;
    }
    await p.aturAlarmSholat(nyala);
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Pengingat', (context) {
    final b = p.batasPengingat;
    final diam = [
      for (final k in p.kebiasaanHariIni)
        if (k.ingatkan && (b.tenangPada(k.jamnya(p.hariIni, p.jadwal(p.hariIni))))) k.nama,
    ];
    return [
      Kartu([
        BarisSakelar(
          'Sholat wajib',
          'Saat masuk waktu dan sebelum habis',
          p.alarmSholat,
          (v) => _wajib(context, v),
        ),
        for (final x in Pengingat.values)
          BarisSakelar(x.nama, x.ket, p.pengingatAktif.contains(x), (v) => p.aturPengingat(x, v)),
      ]),
      const SubJudul('Batas'),
      Kartu([
        BarisMenu(
          'Jam tenang',
          'Kecuali alarm sholat',
          () => bukaLembar<void>(context, 'Jam tenang', _JamTenang(p)),
          samping: b.adaTenang ? '${jamMenit(b.dari)}\u2013${jamMenit(b.sampai)}' : 'Mati',
        ),
        BarisMenu(
          'Paling banyak sehari',
          'Di luar sholat',
          () => bukaLembar<void>(context, 'Paling banyak sehari', _BatasSehari(p)),
          samping: b.sehari == 0 ? 'Tanpa batas' : '${b.sehari} kali',
        ),
      ]),
      if (diam.isNotEmpty)
        Keterangan('Hari ini tidak diingatkan karena masuk jam tenang: ${diam.join(', ')}.'),
      if (b.sehari > 0)
        const Keterangan(
          'Kalau lebih dari batas, yang didahulukan pengeluaran tetap, kebiasaan, lalu workout.',
        ),
    ];
  });
}

class _JamTenang extends StatefulWidget {
  const _JamTenang(this.p);
  final Pengendali p;

  @override
  State<_JamTenang> createState() => _JamTenangState();
}

class _JamTenangState extends State<_JamTenang> {
  late final _b = widget.p.batasPengingat;
  late bool _nyala = _b.adaTenang;
  late int _dari = _b.adaTenang ? _b.dari : 22 * 60, _sampai = _b.adaTenang ? _b.sampai : 4 * 60;

  static int _geser(int m, int n) => (m + n) % (24 * 60);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Kartu([
        BarisSakelar(
          'Pakai jam tenang',
          'Pengingat selain sholat tidak muncul',
          _nyala,
          (v) => setState(() => _nyala = v),
        ),
        if (_nyala) ...[
          BarisAtur(
            'Mulai',
            jamMenit(_dari),
            kurang: () => setState(() => _dari = _geser(_dari, -30)),
            tambah: () => setState(() => _dari = _geser(_dari, 30)),
          ),
          BarisAtur(
            'Sampai',
            jamMenit(_sampai),
            kurang: () => setState(() => _sampai = _geser(_sampai, -30)),
            tambah: () => setState(() => _sampai = _geser(_sampai, 30)),
          ),
        ],
      ]),
      const SizedBox(height: 18),
      TombolBesar(
        'Simpan',
        tap: () async {
          await widget.p.aturBatas(
            BatasPengingat(
              dari: _nyala ? _dari : 0,
              sampai: _nyala ? _sampai : 0,
              sehari: _b.sehari,
            ),
          );
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}

class _BatasSehari extends StatefulWidget {
  const _BatasSehari(this.p);
  final Pengendali p;

  @override
  State<_BatasSehari> createState() => _BatasSehariState();
}

class _BatasSehariState extends State<_BatasSehari> {
  late final _b = widget.p.batasPengingat;
  late bool _pakai = _b.sehari > 0;
  late int _n = _b.sehari > 0 ? _b.sehari : 4;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Kartu([
        BarisSakelar(
          'Pakai batas',
          'Alarm sholat tidak ikut dihitung',
          _pakai,
          (v) => setState(() => _pakai = v),
        ),
        if (_pakai)
          BarisAtur(
            'Paling banyak',
            '$_n',
            ket: 'kali sehari',
            kurang: _n > 1 ? () => setState(() => _n--) : null,
            tambah: _n < 15 ? () => setState(() => _n++) : null,
          ),
      ]),
      const SizedBox(height: 18),
      TombolBesar(
        'Simpan',
        tap: () async {
          await widget.p.aturBatas(
            BatasPengingat(dari: _b.dari, sampai: _b.sampai, sehari: _pakai ? _n : 0),
          );
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}

class LayarCadangan extends StatelessWidget {
  const LayarCadangan(this.p, {super.key});
  final Pengendali p;

  Future<void> _pulihkan(BuildContext context) async {
    final berkas = await p.android.bukaBerkas();
    if (berkas == null || !context.mounted) return;
    await bukaLembar<void>(
      context,
      'Pulihkan data',
      _Sandi('Kata sandi cadangannya', 'Pulihkan', (sandi) async {
        final Map<String, Object?> data;
        try {
          data = await bukaCadangan(berkas, sandi);
        } on SandiSalah {
          return 'Kata sandinya belum pas.';
        } catch (_) {
          return 'File ini bukan cadangan Sobat Setapak, atau filenya rusak.';
        }
        if (!context.mounted) return null;
        final ok = await yakin(
          context,
          'Ganti data di HP ini?',
          'Semua catatan yang ada sekarang diganti dengan isi cadangan.',
          'Ganti',
        );
        if (!ok) return null;
        try {
          await p.pulihkan(data);
        } catch (_) {
          return 'Isi cadangannya tidak cocok. Data di HP tidak berubah.';
        }
        if (context.mounted) pesan(context, 'Data sudah dipulihkan');
        return null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Cadangan data', (context) {
    final t = p.pengaturan['cadangan_terakhir'];
    return [
      KartuHijau(
        atas: 'Cadangan terakhir',
        besar: t == null ? 'Belum pernah' : sebutHari(DateTime.parse(t), p.hariIni),
        bawah: 'Kalau HP hilang, catatan yang belum dicadangkan ikut hilang',
      ),
      const SizedBox(height: 14),
      TombolBesar(
        'Cadangkan sekarang',
        tap: () => bukaLembar<void>(
          context,
          'Kunci filenya',
          _Sandi('Buat kata sandi', 'Simpan file', (sandi) async {
            final ok = await p.cadangkan(sandi);
            if (ok && context.mounted) pesan(context, 'Cadangan tersimpan');
            return null;
          }, baru: true),
        ),
      ),
      const SubJudul('Pulihkan'),
      Kartu([
        BarisMenu(
          'Ambil dari file',
          'Untuk HP baru atau setelah pasang ulang',
          () => _pulihkan(context),
        ),
      ]),
      const Keterangan(
        'Filenya bisa kamu simpan di Google Drive. Tanpa kata sandinya, file ini tidak bisa '
        'dibuka lagi, jadi pakai yang pasti kamu ingat.',
      ),
    ];
  });
}

class _Sandi extends StatefulWidget {
  const _Sandi(this.petunjuk, this.label, this.jalan, {this.baru = false});
  final String petunjuk, label;
  final bool baru;

  /// Mengembalikan pesan galat, atau null kalau sudah selesai.
  final Future<String?> Function(String) jalan;

  @override
  State<_Sandi> createState() => _SandiState();
}

class _SandiState extends State<_Sandi> {
  final _t = TextEditingController();
  bool _sibuk = false;
  String? _galat;

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _kerja() async {
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    String? g;
    try {
      g = await widget.jalan(_t.text);
    } catch (_) {
      g = 'Belum berhasil. Coba lagi, atau simpan di tempat lain.';
    }
    if (!mounted) return;
    if (g == null) return Navigator.pop(context);
    setState(() {
      _sibuk = false;
      _galat = g;
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Isian(_t, petunjuk: widget.petunjuk, fokus: true, ubah: (_) => setState(() {})),
      if (widget.baru)
        const Keterangan('Minimal 6 huruf atau angka. Perhatikan huruf besar dan kecilnya.'),
      if (_galat != null) ...[
        const SizedBox(height: 10),
        Text(_galat!, style: isi(15, tebal: 600)),
      ],
      const SizedBox(height: 14),
      TombolBesar(
        _sibuk ? 'Sebentar...' : widget.label,
        tap: _sibuk || _t.text.length < (widget.baru ? 6 : 1) ? null : _kerja,
      ),
    ],
  );
}

class _HapusSemua extends StatefulWidget {
  const _HapusSemua(this.p);
  final Pengendali p;

  @override
  State<_HapusSemua> createState() => _HapusSemuaState();
}

class _HapusSemuaState extends State<_HapusSemua> {
  final _t = TextEditingController();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Sholat, uang, impian, dan tulisanmu hilang dari HP ini dan tidak bisa dikembalikan.',
        style: isi(16),
      ),
      const SizedBox(height: 14),
      Bagian('Ketik HAPUS untuk lanjut', Isian(_t, ubah: (_) => setState(() {}))),
      TombolBesar(
        'Hapus semua',
        tap: _t.text.trim() != 'HAPUS'
            ? null
            : () async {
                Navigator.of(context).popUntil((r) => r.isFirst);
                await widget.p.hapusSemua();
              },
      ),
      const SizedBox(height: 8),
      TombolBesar('Batal', utama: false, tap: () => Navigator.pop(context)),
    ],
  );
}

class _TentangKamu extends StatefulWidget {
  const _TentangKamu(this.p);
  final Pengendali p;

  @override
  State<_TentangKamu> createState() => _TentangKamuState();
}

class _TentangKamuState extends State<_TentangKamu> {
  late final _nama = TextEditingController(text: widget.p.nama);
  late Kelamin? _kelamin = widget.p.kelamin;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    await widget.p.simpanNama(_nama.text.trim());
    if (_kelamin != null) await widget.p.aturKelamin(_kelamin!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian(
        'Nama panggilan',
        Isian(_nama, petunjuk: 'Mau dipanggil apa?', ubah: (_) => setState(() {})),
      ),
      PilihKelamin(_kelamin, (k) => setState(() => _kelamin = k)),
      const SizedBox(height: 18),
      TombolBesar('Simpan', tap: _nama.text.trim().isEmpty ? null : _simpan),
    ],
  );
}
