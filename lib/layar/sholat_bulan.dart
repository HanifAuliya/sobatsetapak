import 'package:material_ui/material_ui.dart';

import '../data/basis_data.dart';
import '../data/evaluasi.dart';
import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'impian.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'umum.dart';

final _biasa = DateTime(2026, 1, 1);

class LayarTracker extends StatefulWidget {
  const LayarTracker(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarTracker> createState() => _LayarTrackerState();
}

class _LayarTrackerState extends State<LayarTracker> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);

  int _awal(DateTime h) =>
      Waktu.values.where((w) => p.catatan['${kunciTanggal(h)}/${w.index}'] == Status.awal).length;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Tracker sholat', (context) {
    final c = p.catatanSemua;
    final (a, b, la, lb) = rentang(_bulan, p.hariIni);
    final n = c.tercatat(a, b), nl = c.tercatat(la, lb), awal = c.awalWaktu(a, b);
    final hari = hariDi(a, b).toList();
    int hitung(Waktu w, Status s) =>
        hari.where((h) => p.catatan['${kunciTanggal(h)}/${w.index}'] == s).length;
    int semua(Status s) => Waktu.values.fold(0, (x, w) => x + hitung(w, s));
    return [
      NavBulan(_bulan, p.hariIni, (x) => setState(() => _bulan = x)),
      const SizedBox(height: 10),
      KartuHijau(
        atas: 'Sholat di awal waktu',
        besar: n == 0 ? 'Belum ada' : '${(awal * 100 / n).round()}%',
        bawah: n == 0
            ? 'Belum ada sholat yang dicatat di bulan ini'
            : '$awal dari $n sholat yang dicatat'
                  '${nl == 0 ? '' : '. ${namaBulan[la.month - 1]} ${(c.awalWaktu(la, lb) * 100 / nl).round()}%'}',
      ),
      const SizedBox(height: 14),
      Kalender(
        _bulan,
        p.hariIni,
        warna: (h) => warnaTingkat(_awal(h), 5),
        tap: (h) => bukaLembar<void>(context, tanggalPanjang(h), IsiHari(p, h)),
      ),
      const Keterangan('Makin tua warnanya, makin banyak yang di awal waktu. Ketuk untuk mengisi.'),
      const SubJudul('Awal waktu per waktu'),
      Kotak(
        Column(
          children: [
            for (final w in Waktu.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(width: 78, child: Text(w.nama(_biasa), style: isi(15, tebal: 700))),
                    Expanded(child: Batang(hitung(w, Status.awal) / hari.length, Warna.kuning)),
                    SizedBox(
                      width: 66,
                      child: Text(
                        '${hitung(w, Status.awal)} hari',
                        textAlign: TextAlign.end,
                        style: isi(14),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SubJudul('Status bulan ini'),
      Kartu([for (final s in Status.values) BarisNilai(s.nama, '${semua(s)}')]),
    ];
  });
}

/// Mengisi kelima waktu untuk satu hari.
class IsiHari extends StatelessWidget {
  const IsiHari(this.p, this.hari, {super.key});
  final Pengendali p;
  final DateTime hari;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: p,
    builder: (context, _) {
      final j = p.jadwal(hari);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final w in Waktu.values)
            if (j == null || !j.masuk[w]!.isAfter(p.sekarang())) ...[
              Text(w.nama(hari), style: isi(16, tebal: 700)),
              const SizedBox(height: 6),
              PilihStatus(
                p.catatan['${kunciTanggal(hari)}/${w.index}'],
                (s) => p.catat(w, s, hari: hari),
                latar: Colors.white,
              ),
            ],
          TombolBesar('Selesai', tap: () => Navigator.pop(context)),
        ],
      );
    },
  );
}

const _rawatib = [
  ('Sebelum Subuh', 2),
  ('Sebelum Dzuhur', 4),
  ('Habis Dzuhur', 2),
  ('Habis Maghrib', 2),
  ('Habis Isya', 2),
];

class LayarRawatib extends StatefulWidget {
  const LayarRawatib(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarRawatib> createState() => _LayarRawatibState();
}

class _LayarRawatibState extends State<LayarRawatib> {
  Pengendali get p => widget.p;
  late DateTime _h = p.dipilih;
  late DateTime _bulan = DateTime(_h.year, _h.month);

  int _n(DateTime h) {
    final t = kunciTanggal(h);
    final rinci = p.rawatib[t]?.length ?? 0;
    if (rinci > 0) return rinci;
    // Centang dari versi 0.1.0 belum punya rincian, dihitung satu.
    final id = p.sunnah.where((s) => s.nama == 'Rawatib').firstOrNull?.id;
    return p.semuaSunnah[t]?.contains(id) ?? false ? 1 : 0;
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Sholat rawatib', (context) {
    final kini = p.rawatib[kunciTanggal(_h)] ?? const <int>{};
    final (a, b, _, _) = rentang(_bulan, p.hariIni);
    final hari = hariDi(a, b);
    return [
      NavBulan(_bulan, p.hariIni, (x) => setState(() => _bulan = x)),
      const SizedBox(height: 10),
      Kalender(
        _bulan,
        p.hariIni,
        dipilih: _h,
        warna: (h) => warnaTingkat(_n(h), 5),
        tap: (h) => setState(() => _h = h),
      ),
      SubJudul(
        '${sebutHari(_h, p.hariIni)}, ${kini.fold(0, (a, i) => a + _rawatib[i].$2)} dari 12 rakaat',
      ),
      Kartu([
        for (final (i, (nama, rk)) in _rawatib.indexed)
          BarisCentang(nama, kini.contains(i), () => p.catatRawatib(_h, i), kanan: '$rk rakaat'),
      ]),
      const SubJudul('Bulan ini'),
      Kartu([
        for (final (i, (nama, _)) in _rawatib.indexed)
          BarisNilai(
            nama,
            '${hari.where((h) => p.rawatib[kunciTanggal(h)]?.contains(i) ?? false).length} hari',
          ),
      ]),
    ];
  });
}

/// Keterangan waktu untuk sunnah yang umum.
const ketSunnah = {
  'Rawatib': 'Mengiringi sholat wajib',
  'Dhuha': 'Pagi, setelah matahari naik sampai sebelum Dzuhur',
  'Tahajud': 'Malam, setelah tidur sampai sebelum Subuh',
  'Witir': 'Setelah Isya sampai sebelum Subuh',
};

class LayarSunnah extends StatefulWidget {
  const LayarSunnah(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarSunnah> createState() => _LayarSunnahState();
}

class _LayarSunnahState extends State<LayarSunnah> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);
  int? _id;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Sholat sunnah', (context) {
    final d = p.sunnah.where((s) => s.nama != 'Rawatib').toList();
    final s = d.where((s) => s.id == _id).firstOrNull ?? d.firstOrNull;
    final (a, b, _, _) = rentang(_bulan, p.hariIni);
    final hari = hariDi(a, b).toList();
    bool ada(DateTime h) => p.semuaSunnah[kunciTanggal(h)]?.contains(s?.id) ?? false;
    return [
      if (s != null) ...[
        Pilihanku(
          d,
          (x) => x.nama,
          aktif: (x) => x.id == s.id,
          tap: (x) => setState(() => _id = x.id),
        ),
        const SizedBox(height: 14),
        KartuHijau(
          atas: s.nama,
          besar: '${hari.where(ada).length} dari ${hari.length} hari',
          bawah: ketSunnah[s.nama],
        ),
        const SizedBox(height: 10),
        NavBulan(_bulan, p.hariIni, (x) => setState(() => _bulan = x)),
        const SizedBox(height: 10),
        Kalender(
          _bulan,
          p.hariIni,
          warna: (h) => ada(h) ? (Warna.hijauTua, Colors.white) : (kotakKosong, Warna.teks),
          tap: (h) => p.catatSunnah(s.id, hari: h),
        ),
        const Keterangan('Ketuk tanggal untuk menandai atau membatalkan.'),
      ],
      const SubJudul('Yang dilacak'),
      Kartu([
        for (final n in {...ketSunnah.keys, ...p.sunnah.map((x) => x.nama)})
          BarisCentang(
            n,
            p.sunnah.any((x) => x.nama == n),
            () => p.aturSunnah(n, !p.sunnah.any((x) => x.nama == n)),
            ket: ketSunnah[n] ?? '',
          ),
        BarisMenu(
          'Tambah sunnah lain',
          'Misalnya Tahiyatul masjid',
          () => bukaLembar<void>(
            context,
            'Tambah sunnah lain',
            SatuIsian('Nama sholatnya', (s) => p.aturSunnah(s, true)),
          ),
        ),
      ]),
    ];
  });
}

class LayarQadha extends StatelessWidget {
  const LayarQadha(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Qadha', (context) {
    final n = p.qadha.values.fold(0, (a, b) => a + b);
    return [
      KartuHijau(
        atas: 'Belum diganti',
        besar: '$n sholat',
        bawah: n == 0 ? 'Tidak ada yang tertinggal.' : 'Cicil satu tiap habis sholat wajib.',
      ),
      const SizedBox(height: 14),
      Kartu([
        for (final w in Waktu.values)
          BarisAtur(
            w.nama(_biasa),
            '${p.qadha[w.index] ?? 0}',
            kurang: (p.qadha[w.index] ?? 0) > 0
                ? () => p.ubahQadha(w, p.qadha[w.index]! - 1)
                : null,
            tambah: () => p.ubahQadha(w, (p.qadha[w.index] ?? 0) + 1),
          ),
      ]),
      const Keterangan(
        'Setiap selesai mengganti satu sholat, ketuk tanda kurang. Sholat yang ditandai Qadha '
        'di catatan harian dianggap sudah dikerjakan, jadi tidak otomatis masuk ke sini.',
      ),
    ];
  });
}
