import 'package:material_ui/material_ui.dart';

import '../data/basis_data.dart';
import '../data/evaluasi.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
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

/// Berapa dari lima waktu yang rawatibnya dikerjakan.
int jumlahRawatib(Pengendali p, DateTime h) {
  final t = kunciTanggal(h);
  final rinci = p.rawatib[t]?.length ?? 0;
  if (rinci > 0) return rinci;
  // Centang dari versi 0.1.0 belum punya rincian, dihitung satu.
  final id = p.sunnah.where((s) => s.nama == 'Rawatib').firstOrNull?.id;
  return p.semuaSunnah[t]?.contains(id) ?? false ? 1 : 0;
}

class LayarRawatib extends StatefulWidget {
  const LayarRawatib(this.p, {super.key, this.hari});
  final Pengendali p;
  final DateTime? hari;

  @override
  State<LayarRawatib> createState() => _LayarRawatibState();
}

class _LayarRawatibState extends State<LayarRawatib> {
  Pengendali get p => widget.p;
  late DateTime _h = widget.hari ?? p.dipilih;
  late DateTime _bulan = DateTime(_h.year, _h.month);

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
        warna: (h) => warnaTingkat(jumlahRawatib(p, h), 5),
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
  late DateTime _h = p.hariIni;

  /// Senin di minggu yang sedang dilihat.
  late DateTime _senin = _awalMinggu(p.hariIni);

  static DateTime _awalMinggu(DateTime h) => tambahHari(h, 1 - h.weekday);

  void _geser(int minggu) => setState(() {
    _senin = tambahHari(_senin, 7 * minggu);
    final minggunya = _senin == _awalMinggu(p.hariIni);
    _h = minggunya ? p.hariIni : tambahHari(_senin, 6);
  });

  List<Widget> _mingguan(List<Sunnah> d) {
    final adaRawatib = p.sunnah.any((s) => s.nama == 'Rawatib');
    final ujung = tambahHari(_senin, 6);
    final kini = p.semuaSunnah[kunciTanggal(_h)] ?? const <int>{};
    final raw = jumlahRawatib(p, _h);
    final n = d.where((s) => kini.contains(s.id)).length + (adaRawatib && raw > 0 ? 1 : 0);
    final sebut = sebutHari(_h, p.hariIni);
    final tanggal = tanggalPendek(_h);
    return [
      Row(
        children: [
          IconButton(
            tooltip: 'Minggu sebelumnya',
            onPressed: () => _geser(-1),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              _senin.month == ujung.month
                  ? '${_senin.day} sampai ${tanggalPendek(ujung)}'
                  : '${tanggalPendek(_senin)} sampai ${tanggalPendek(ujung)}',
              textAlign: TextAlign.center,
              style: judul(20),
            ),
          ),
          IconButton(
            tooltip: 'Minggu berikutnya',
            onPressed: ujung.isBefore(p.hariIni) ? () => _geser(1) : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final nama in [...d.map((s) => s.nama), if (adaRawatib) 'Rawatib'])
                  Container(
                    height: 30,
                    margin: const EdgeInsets.only(bottom: 4),
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(nama, style: isi(14, tebal: 600)),
                    ),
                  ),
              ],
            ),
          ),
          for (var i = 0; i < 7; i++) ...[
            const SizedBox(width: 5),
            Expanded(child: _kolom(tambahHari(_senin, i), d, adaRawatib)),
          ],
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          for (final (w, t) in const [
            (Warna.hijauTua, 'Dikerjakan'),
            (_kosong, 'Kosong'),
            (Colors.white, 'Belum harinya'),
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 18,
                  height: 12,
                  decoration: BoxDecoration(color: w, borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 6),
                Text(t, style: isi(13, warna: Warna.teksRedup)),
              ],
            ),
        ],
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: Text(
              sebut == 'Hari ini' || sebut == 'Kemarin' ? '$sebut, $tanggal' : sebut,
              style: isi(17, tebal: 700),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            n == 0 ? 'Belum ada' : '$n dari ${d.length + (adaRawatib ? 1 : 0)} sunnah',
            style: isi(15, tebal: 700),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Kartu([
        for (final s in d)
          BarisCentang(
            s.nama,
            kini.contains(s.id),
            () => p.catatSunnah(s.id, hari: _h),
            ket: ketSunnah[s.nama] ?? '',
          ),
        if (adaRawatib)
          BarisMenu('Rawatib', '$raw dari 5 waktu', () => buka(context, LayarRawatib(p, hari: _h))),
      ]),
    ];
  }

  static const _kosong = Color(0xFFC3D3C9);

  Widget _kolom(DateTime h, List<Sunnah> d, bool adaRawatib) {
    final nanti = h.isAfter(p.hariIni);
    final ada = p.semuaSunnah[kunciTanggal(h)] ?? const <int>{};
    final raw = adaRawatib && !nanti ? jumlahRawatib(p, h) : 0;
    final n = d.where((s) => ada.contains(s.id)).length + (raw > 0 ? 1 : 0);
    Widget blok(bool sudah, [String teks = '']) => Container(
      height: 30,
      margin: const EdgeInsets.only(bottom: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: nanti
            ? Colors.white
            : sudah
            ? Warna.hijauTua
            : _kosong,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(teks, style: isi(13, tebal: 700, warna: Colors.white)),
    );
    return Semantics(
      button: !nanti,
      selected: h == _h,
      label: '${tanggalPanjang(h)}, ${nanti ? 'belum harinya' : '$n sunnah'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: nanti ? null : () => setState(() => _h = h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final s in d) blok(ada.contains(s.id)),
            if (adaRawatib) blok(raw > 0, raw > 0 ? '$raw' : ''),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 5),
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

  @override
  Widget build(BuildContext context) => Halaman(p, 'Kalender sunnah', (context) {
    final d = p.sunnah.where((s) => s.nama != 'Rawatib').toList();
    final s = d.where((s) => s.id == _id).firstOrNull ?? d.firstOrNull;
    final (a, b, _, _) = rentang(_bulan, p.hariIni);
    final hari = hariDi(a, b).toList();
    bool ada(DateTime h) => p.semuaSunnah[kunciTanggal(h)]?.contains(s?.id) ?? false;
    return [
      if (p.sunnah.isNotEmpty) ..._mingguan(d),
      if (s != null) ...[
        const SubJudul('Sebulan'),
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
