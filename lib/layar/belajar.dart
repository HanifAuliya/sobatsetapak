import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'kebiasaan.dart';
import 'minggu.dart';
import 'sholat.dart';
import 'umum.dart';

/// Sesi belajar terdekat dalam seminggu, paling banyak [batas].
List<(DateTime, Kebiasaan)> sesiBelajar(Pengendali p, {int batas = 3}) {
  final d = <(DateTime, Kebiasaan)>[];
  for (var i = 0; i < 7 && d.length < batas; i++) {
    final h = tambahHari(p.hariIni, i);
    final j = p.jadwal(h);
    final hari = [
      for (final k in p.kebiasaan)
        if (k.belajar && k.aktif && k.pada(h) && (i > 0 || !p.hasil.containsKey(k.id))) k,
    ]..sort((a, b) => (a.jamnya(h, j) ?? h).compareTo(b.jamnya(h, j) ?? h));
    d.addAll([for (final k in hari) (h, k)]);
  }
  return d.take(batas).toList();
}

class DaftarBelajar extends StatelessWidget {
  const DaftarBelajar(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final sesi = sesiBelajar(p);
    if (sesi.isEmpty) {
      return Kotak(
        Text(
          'Belum ada sesi. Tambah satu, 10 menit juga cukup.',
          style: isi(15, warna: Warna.teksRedup),
        ),
      );
    }
    return Kartu([
      for (final (h, k) in sesi)
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => bukaKebiasaan(context, p, k.id!),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(k.nama, style: isi(16, tebal: 700)),
                        Text(
                          '${h == p.hariIni ? 'Hari ini' : namaHari[h.weekday - 1]}, '
                          '${k.kapan.toLowerCase()}',
                          style: isi(14, warna: Warna.teksRedup),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (h == p.hariIni && k.ukuran == Ukuran.durasi)
                FilledButton(
                  onPressed: () => buka(context, HitungWaktu(p, k)),
                  style: FilledButton.styleFrom(minimumSize: const Size(80, 44)),
                  child: Text('Mulai', style: isi(14, tebal: 700)),
                )
              else
                Text(k.takaran, style: isi(14, tebal: 600, warna: Warna.teksRedup)),
            ],
          ),
        ),
    ]);
  }
}

class TambahBelajar extends StatefulWidget {
  const TambahBelajar(this.p, {super.key});
  final Pengendali p;

  @override
  State<TambahBelajar> createState() => _TambahBelajarState();
}

class _TambahBelajarState extends State<TambahBelajar> {
  Pengendali get p => widget.p;
  final _nama = TextEditingController();
  late int _hari = 1 << (p.hariIni.weekday - 1);
  Waktu _habis = Waktu.isya;
  int? _menit;
  int _lama = 30;
  int? _impian;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    await p.simpanKebiasaan(
      Kebiasaan(
        nama: _nama.text.trim(),
        ukuran: Ukuran.durasi,
        target: _lama,
        satuan: 'menit',
        hari: _hari,
        habis: _habis,
        menit: _menit,
        impian: _impian,
        belajar: true,
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final impian = p.diri.impian.where((i) => i.aktif).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          'Mau belajar apa?',
          Isian(_nama, petunjuk: 'Misalnya latihan reading', ubah: (_) => setState(() {})),
        ),
        Bagian(
          'Hari',
          Pilihanku(
            [for (var i = 0; i < 7; i++) i],
            (i) => namaHariPendek[i],
            aktif: (i) => _hari & (1 << i) != 0,
            tap: (i) => setState(() => _hari ^= 1 << i),
          ),
        ),
        Bagian(
          'Kapan',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in const [Waktu.subuh, Waktu.ashar, Waktu.isya])
                Pilihan(
                  'Habis ${w.nama(DateTime(2026, 1, 1))}',
                  aktif: _menit == null && _habis == w,
                  tap: () => setState(() {
                    _menit = null;
                    _habis = w;
                  }),
                ),
              Pilihan(
                _menit == null ? 'Jam tertentu' : 'Jam ${jamMenit(_menit!)}',
                aktif: _menit != null,
                tap: () async {
                  final m = await pilihJam(context, _menit);
                  if (m != null) setState(() => _menit = m);
                },
              ),
            ],
          ),
        ),
        Bagian(
          'Berapa lama',
          Pilihanku(
            const [10, 15, 30, 60],
            (n) => '$n menit',
            aktif: (n) => n == _lama,
            tap: (n) => setState(() => _lama = n),
          ),
        ),
        if (impian.isNotEmpty)
          Bagian(
            'Untuk impian',
            Pilihanku(
              impian,
              (i) => i.nama,
              aktif: (i) => i.id == _impian,
              tap: (i) => setState(() => _impian = _impian == i.id ? null : i.id),
            ),
          ),
        TombolBesar('Simpan jadwal', tap: _nama.text.trim().isEmpty || _hari == 0 ? null : _simpan),
      ],
    );
  }
}
