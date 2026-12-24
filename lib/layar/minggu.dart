import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'kebiasaan.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'umum.dart';

class LayarMinggu extends StatefulWidget {
  const LayarMinggu(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarMinggu> createState() => _LayarMingguState();
}

class _LayarMingguState extends State<LayarMinggu> {
  Pengendali get p => widget.p;
  late DateTime _h = p.hariIni;

  List<(String, String, VoidCallback?)> _isi(DateTime h) {
    final j = p.jadwal(h);
    final d = <(int, String, String, VoidCallback?)>[
      if (j != null)
        for (final w in Waktu.values) (_menit(j.masuk[w]!), w.nama(h), jam(j.masuk[w]!), null),
      for (final k in p.kebiasaan.where((k) => k.aktif && k.pada(h)))
        (
          k.jamnya(h, j) == null ? 1440 : _menit(k.jamnya(h, j)!),
          k.judul,
          k.kapan,
          () => bukaKebiasaan(context, p, k.id!),
        ),
      for (final k in p.diri.kegiatanPada(h))
        (
          k.menit ?? 1440,
          k.nama,
          k.menit == null ? 'Kapan saja' : jamMenit(k.menit!),
          () => bukaLembar<void>(context, 'Ubah kegiatan', IsiKegiatan(p, h, k: k)),
        ),
      if (p.diri.jadwalLatihan(h)) (16 * 60 + 30, 'Workout', 'Sore', null),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final x in d) (x.$2, x.$3, x.$4)];
  }

  static int _menit(DateTime t) => t.hour * 60 + t.minute;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Minggu ini', (context) {
    final hari = [for (var i = 0; i < 7; i++) tambahHari(p.hariIni, i)];
    final banyak = {for (final h in hari) h: _isi(h).length};
    final padat = hari.reduce((a, b) => banyak[b]! > banyak[a]! ? b : a);
    final lengang = hari.reduce((a, b) => banyak[b]! < banyak[a]! ? b : a);
    final isinya = _isi(_h);
    return [
      Row(
        children: [
          for (final (i, h) in hari.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Semantics(
                button: true,
                selected: h == _h,
                child: Material(
                  color: h == _h ? Warna.hijauTua : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() => _h = h),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Column(
                        children: [
                          for (final (t, u) in [
                            (namaHariPendek[h.weekday - 1], 13.0),
                            ('${h.day}', 17.0),
                          ])
                            Text(
                              t,
                              style: isi(u, tebal: 700, warna: h == _h ? Colors.white : Warna.teks),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      if (banyak[padat]! >= banyak[lengang]! + 3)
        Keterangan(
          '${namaHari[padat.weekday - 1]} paling padat, ada ${banyak[padat]} kegiatan. '
          'Coba pindahkan satu ke ${namaHari[lengang.weekday - 1]}.',
        ),
      SubJudul(sebutHari(_h, p.hariIni)),
      Kartu([
        for (final (nama, ket, tap) in isinya) BarisNilai(nama, ket, tap: tap),
        BarisMenu(
          'Tambah kegiatan',
          'Janji, tugas, atau jadwal belajar',
          () => bukaLembar<void>(context, 'Tambah ke jadwal', TambahJadwal(p, _h)),
        ),
      ]),
    ];
  });
}

String jamMenit(int m) => jam(DateTime(2026, 1, 1, m ~/ 60, m % 60));

Future<int?> pilihJam(BuildContext c, int? kini) async {
  final m = kini ?? 9 * 60;
  final t = await showTimePicker(
    context: c,
    initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
    helpText: 'Pilih jam',
    cancelText: 'Batal',
    confirmText: 'Pilih',
    builder: (c, anak) =>
        MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: anak!),
  );
  return t == null ? null : t.hour * 60 + t.minute;
}

/// Sekali saja, atau kebiasaan yang berulang.
class TambahJadwal extends StatelessWidget {
  const TambahJadwal(this.p, this.hari, {super.key});
  final Pengendali p;
  final DateTime hari;

  @override
  Widget build(BuildContext context) {
    void ganti(void Function(NavigatorState) f) {
      final nav = Navigator.of(context)..pop();
      f(nav);
    }

    return Kartu([
      BarisMenu(
        'Jadwal belajar',
        'Diulang di hari yang kamu pilih, dengan penghitung waktu',
        () => ganti(
          (n) => bukaFormKebiasaan(
            n.context,
            p,
            contoh: const Kebiasaan(
              nama: 'Belajar',
              ukuran: Ukuran.durasi,
              target: 30,
              satuan: 'menit',
              ringan: 'Baca 1 halaman',
            ),
          ),
        ),
      ),
      BarisMenu(
        'Kegiatan sekali',
        'Janji, tugas, atau titipan',
        () => ganti((n) => bukaLembar<void>(n.context, 'Kegiatan sekali', IsiKegiatan(p, hari))),
      ),
      BarisMenu(
        'Kebiasaan lain',
        'Mengaji, membaca, tidur awal',
        () => ganti((n) => bukaFormKebiasaan(n.context, p)),
      ),
    ]);
  }
}

class IsiKegiatan extends StatefulWidget {
  const IsiKegiatan(this.p, this.hari, {super.key, this.k});
  final Pengendali p;
  final DateTime hari;
  final Kegiatan? k;

  @override
  State<IsiKegiatan> createState() => _IsiKegiatanState();
}

class _IsiKegiatanState extends State<IsiKegiatan> {
  late final _nama = TextEditingController(text: widget.k?.nama);
  late DateTime _h = widget.hari;
  late int? _menit = widget.k?.menit;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.p.diri;
    final kini = widget.p.hariIni;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          'Nama',
          Isian(_nama, petunjuk: 'Misalnya kumpul tugas', ubah: (_) => setState(() {})),
        ),
        Bagian(
          'Hari',
          Pilihanku(
            [for (var i = 0; i < 7; i++) tambahHari(kini, i)],
            (h) => switch (sebutHari(h, kini)) {
              final s when s == 'Hari ini' || s == 'Besok' => s,
              _ => '${namaHariPendek[h.weekday - 1]} ${h.day}',
            },
            aktif: (h) => h == _h,
            tap: (h) => setState(() => _h = h),
          ),
        ),
        Bagian(
          'Jam',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pilihan(
                'Kapan saja',
                aktif: _menit == null,
                tap: () => setState(() => _menit = null),
              ),
              Pilihan(
                _menit == null ? 'Pilih jam' : jamMenit(_menit!),
                aktif: _menit != null,
                tap: () async {
                  final m = await pilihJam(context, _menit);
                  if (m != null) setState(() => _menit = m);
                },
              ),
            ],
          ),
        ),
        TombolBesar(
          'Simpan',
          tap: _nama.text.trim().isEmpty
              ? null
              : () async {
                  final k = widget.k;
                  final n = _nama.text.trim();
                  k == null
                      ? await d.tambahKegiatan(n, _h, _menit)
                      : await d.ubahKegiatan(k, {
                          'nama': n,
                          'tanggal': kunciTanggal(_h),
                          'menit': _menit,
                        });
                  if (context.mounted) Navigator.pop(context);
                },
        ),
        if (widget.k != null)
          TextButton(
            onPressed: () async {
              await d.hapusKegiatan(widget.k!);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text('Hapus', style: isi(15, tebal: 700)),
          ),
      ],
    );
  }
}
