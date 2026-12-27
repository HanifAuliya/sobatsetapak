import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'belajar.dart';
import 'kebiasaan.dart';
import 'lembar.dart';
import 'logo.dart';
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
  late DateTime _senin = _awalMinggu(p.hariIni);

  static DateTime _awalMinggu(DateTime h) => tambahHari(h, 1 - h.weekday);

  void _geser(int n) => setState(() {
    _senin = tambahHari(_senin, 7 * n);
    _h = _senin == _awalMinggu(p.hariIni) ? p.hariIni : _senin;
  });

  /// Nama, waktu, sudah dikerjakan, dan yang terjadi kalau diketuk.
  List<(String, String, bool, VoidCallback?)> _isi(DateTime h) {
    final t = kunciTanggal(h);
    final j = p.jadwal(h);
    final d = <(int, String, String, bool, VoidCallback?)>[
      if (j != null)
        for (final w in Waktu.values)
          if (!p.haid.pada(h) || p.catatan.containsKey('$t/${w.index}'))
            (
              _menit(j.masuk[w]!),
              w.nama(h),
              jam(j.masuk[w]!),
              p.catatan.containsKey('$t/${w.index}'),
              null,
            ),
      for (final k in p.kebiasaan.where((k) => k.aktif && k.pada(h)))
        (
          k.jamnya(h, j) == null ? 1440 : _menit(k.jamnya(h, j)!),
          k.judul,
          k.kapan,
          p.semuaHasil[t]?.containsKey(k.id) ?? false,
          () => bukaKebiasaan(context, p, k.id!),
        ),
      for (final k in p.diri.kegiatanPada(h))
        (
          k.menit ?? 1440,
          k.nama,
          k.menit == null ? 'Kapan saja' : jamMenit(k.menit!),
          k.selesai,
          () => bukaLembar<void>(context, 'Ubah kegiatan', IsiKegiatan(p, h, k: k)),
        ),
      if (p.diri.jadwalLatihan(h)) (16 * 60 + 30, 'Workout', 'Sore', p.diri.sudahLatihan(h), null),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final x in d) (x.$2, x.$3, x.$4, x.$5)];
  }

  static int _menit(DateTime t) => t.hour * 60 + t.minute;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Minggu ini', (context) {
    final hari = [for (var i = 0; i < 7; i++) tambahHari(_senin, i)];
    final isi7 = {for (final h in hari) h: _isi(h)};
    // Yang sudah lewat tidak bisa dipindah lagi.
    final sisa = hari.where((h) => !h.isBefore(p.hariIni)).toList();
    final ini = _senin == _awalMinggu(p.hariIni);
    return [
      Row(
        children: [
          TombolBulat(Bentuk.kiri, 'Minggu sebelumnya', () => _geser(-1)),
          Expanded(
            child: Text(
              _senin.month == hari.last.month
                  ? '${_senin.day} sampai ${tanggalPendek(hari.last)}'
                  : '${tanggalPendek(_senin)} sampai ${tanggalPendek(hari.last)}',
              textAlign: TextAlign.center,
              style: judul(20),
            ),
          ),
          TombolBulat(Bentuk.kanan, 'Minggu berikutnya', () => _geser(1)),
        ],
      ),
      const SizedBox(height: 14),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, h) in hari.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: _kolom(h, isi7[h]!)),
          ],
        ],
      ),
      if (sisa.length > 1) ?_saran(sisa, isi7),
      SubJudul(
        ini && _h == p.hariIni ? 'Hari ini, ${tanggalPendek(_h)}' : sebutHari(_h, p.hariIni),
      ),
      if (isi7[_h]!.isEmpty)
        const Keterangan('Belum ada kegiatan.')
      else
        Kartu([
          for (final (nama, ket, sudah, tap) in isi7[_h]!)
            InkWell(
              onTap: tap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Row(
                  children: [
                    Tapak(sudah ? Warna.kuning : const Color(0xFFC3D3C9)),
                    const SizedBox(width: 14),
                    Expanded(child: BarisNilai(nama, '', ket: ket)),
                  ],
                ),
              ),
            ),
        ]),
      const SizedBox(height: 18),
      TombolBesar(
        'Tambah kegiatan',
        tambah: true,
        utama: false,
        tap: () => bukaLembar<void>(
          context,
          'Tambah ke jadwal',
          TambahJadwal(p, _h.isBefore(p.hariIni) ? p.hariIni : _h),
        ),
      ),
    ];
  });

  Widget? _saran(List<DateTime> sisa, Map<DateTime, List<Object>> isi7) {
    final padat = sisa.reduce((a, b) => isi7[b]!.length > isi7[a]!.length ? b : a);
    final lengang = sisa.reduce((a, b) => isi7[b]!.length < isi7[a]!.length ? b : a);
    return isi7[padat]!.length < isi7[lengang]!.length + 3
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              '${namaHari[padat.weekday - 1]} paling padat, ada ${isi7[padat]!.length} kegiatan. '
              'Coba pindahkan satu ke ${namaHari[lengang.weekday - 1]}.',
              style: isi(15),
            ),
          );
  }

  Widget _kolom(DateTime h, List<(String, String, bool, VoidCallback?)> d) {
    final nanti = h.isAfter(p.hariIni);
    final sudah = d.where((x) => x.$3).length;
    return Semantics(
      button: true,
      selected: h == _h,
      label: '${tanggalPanjang(h)}, $sudah dari ${d.length} dikerjakan',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _h = h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Yang sudah dikerjakan ditumpuk dari bawah.
            for (var i = d.length; i > 0; i--)
              Container(
                height: 13,
                margin: const EdgeInsets.only(bottom: 3),
                decoration: BoxDecoration(
                  color: i <= sudah
                      ? Warna.hijauTua
                      : nanti
                      ? Colors.white
                      : const Color(0xFFC3D3C9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: h == _h ? Warna.kuning : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(namaHariPendek[h.weekday - 1], style: isi(13)),
                  ),
                  Text('${h.day}', style: isi(16, tebal: 700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
        () => ganti((n) => bukaLembar<void>(n.context, 'Tambah jadwal belajar', TambahBelajar(p))),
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
