import 'package:material_ui/material_ui.dart';

import '../data/cadangan.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../data/pengingat.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'atur_alarm.dart';
import 'impian.dart';
import 'izin.dart';
import 'kunci.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'lokasi.dart';
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart';
import 'umum.dart';

class LayarProfil extends StatelessWidget {
  const LayarProfil(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Profil', (context) {
    final u = p.uang, d = p.diri;
    final pin = p.pengaturan.containsKey('pin');
    final cadangan = p.pengaturan['cadangan_terakhir'];
    return [
      Kartu([
        BarisMenu(
          (p.nama ?? '').isEmpty ? 'Belum ada nama' : p.nama!,
          'Nama panggilan',
          () => bukaLembar<void>(
            context,
            'Nama panggilan',
            SatuIsian('Mau dipanggil apa?', p.simpanNama, awal: p.nama ?? ''),
          ),
        ),
        BarisMenu(
          d.utama?.nama ?? 'Belum ada',
          'Impian utama',
          () => buka(context, LayarImpian(p)),
        ),
      ]),
      const SubJudul('Sholat'),
      Kartu([
        BarisMenu(
          'Lokasi',
          p.lokasi?.nama ?? 'Belum dipilih',
          () => bukaLembar<void>(context, 'Lokasi', PilihLokasi(p)),
        ),
        BarisMenu(
          'Alarm dan koreksi menit',
          'Diatur tiap waktu',
          () => bukaLembar<void>(context, 'Atur alarm', LembarAturAlarm(p, mulai: Waktu.subuh)),
        ),
        BarisMenu(
          'Izin alarm',
          p.izin?.lengkap == true ? 'Semua izin utama sudah aktif' : 'Ada yang belum aktif',
          () => bukaLembar<void>(context, 'Izin alarm', LembarIzin(p)),
        ),
        BarisMenu(
          'Sunnah',
          p.sunnah.isEmpty ? 'Belum ada' : p.sunnah.map((s) => s.nama).join(', '),
          () => buka(context, LayarSunnah(p)),
        ),
      ]),
      const SubJudul('Uang'),
      Kartu([
        BarisMenu(
          'Gaji dan pembagian',
          'Tanggal ${u.tanggalGajian}, ${u.pembagian.join(' / ')}',
          () => buka(context, LayarPembagian(p)),
          kanan: rupiahPendek(u.gaji),
        ),
        BarisMenu(
          'Pengeluaran tetap',
          '${u.tetap.length} terdaftar',
          () => buka(context, LayarTetap(p)),
          kanan: rupiahPendek(u.totalTetap),
        ),
      ]),
      const SubJudul('Workout'),
      Kartu([
        BarisMenu(
          d.gerakanAktif.isEmpty
              ? 'Belum ada gerakan'
              : d.gerakanAktif.map((g) => '${g.nama} ${g.target}').join(', '),
          d.hariLatihan == 0
              ? 'Belum ada hari latihan'
              : [
                  for (var i = 0; i < 7; i++)
                    if (d.hariLatihan & (1 << i) != 0) namaHariPendek[i],
                ].join(', '),
          () => buka(context, LayarLatihan(p)),
        ),
      ]),
      const SubJudul('Aplikasi'),
      Kartu([
        BarisMenu(
          'Pengingat',
          '${p.pengingatAktif.length} aktif',
          () => buka(context, LayarPengingat(p)),
        ),
        BarisMenu(
          'Kunci aplikasi',
          pin ? 'PIN aktif' : 'Belum dikunci',
          () => pin
              ? bukaLembar<void>(context, 'Kunci aplikasi', _AturPin(p))
              : buka(context, BuatPin(p)),
        ),
        BarisMenu(
          'Cadangkan dan pulihkan',
          cadangan == null
              ? 'Belum pernah'
              : 'Terakhir ${sebutHari(DateTime.parse(cadangan), p.hariIni).toLowerCase()}',
          () => buka(context, LayarCadangan(p)),
        ),
        BarisMenu(
          'Hapus semua data',
          'Mulai dari awal lagi',
          () => bukaLembar<void>(context, 'Hapus semua data?', _HapusSemua(p)),
        ),
      ]),
    ];
  });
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

  @override
  Widget build(BuildContext context) => Halaman(
    p,
    'Pengingat',
    (context) => [
      Kartu([
        for (final x in Pengingat.values)
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(x.nama, style: isi(16, tebal: 700)),
                      Text(x.ket, style: isi(14, warna: Warna.teksRedup)),
                    ],
                  ),
                ),
              ),
              Semantics(
                label: x.nama,
                child: Switch(
                  value: p.pengingatAktif.contains(x),
                  activeTrackColor: Warna.hijau,
                  onChanged: (v) => p.aturPengingat(x, v),
                ),
              ),
            ],
          ),
      ]),
      const Keterangan('Alarm sholat wajib diatur terpisah di layar Sholat.'),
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
        isinya: TombolBesar(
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
      ),
      const SizedBox(height: 14),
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
