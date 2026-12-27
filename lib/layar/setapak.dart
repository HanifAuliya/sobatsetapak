import 'package:material_ui/material_ui.dart';

import '../data/evaluasi.dart';
import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'curah.dart';
import 'foto_impian.dart';
import 'impian.dart';
import 'kebiasaan.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart';
import 'gambar.dart';
import 'umum.dart';

class LayarSetapak extends StatelessWidget {
  const LayarSetapak(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final h = p.hariIni;
        final u = p.diri.utama;
        final kurang = _termudah(cekMinggu(p));
        final aktif = p.diri.impian.where((i) => i.aktif).toList();
        final fokus = p.diri.fokus[kunciBulan(h)];
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text('Setapak', style: judul(28)),
            const SizedBox(height: 14),
            if (u == null)
              KartuHijau(
                atas: 'Puncak bukitmu',
                besar: 'Belum ada',
                bawah: 'Tulis satu impian utama, supaya langkahnya punya arah.',
                isinya: TombolBesar('Tulis impian', tap: () => buka(context, FormImpian(p))),
              )
            else
              KartuImpian(p, u),
            const SizedBox(height: 14),
            Kartu([
              BarisMenu(
                'Semua impian',
                aktif.isEmpty ? 'Belum ada' : aktif.map((i) => i.nama).join(', '),
                () => buka(context, LayarImpian(p)),
                kanan: aktif.isEmpty ? '' : '${aktif.length}',
                lambang: const (Gambar.bendera, Warna.ubinKuning),
              ),
            ]),
            const SizedBox(height: 14),
            Material(
              color: Warna.kuning,
              borderRadius: BorderRadius.circular(28),
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () => buka(context, LayarCekMinggu(p)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cek minggu ini', style: isi(15, tebal: 600)),
                      const SizedBox(height: 4),
                      Text(
                        kurang == null
                            ? 'Semua aman, pertahankan'
                            : kurang.nama == 'Infaq'
                            ? 'Belum ada infaq, masih sempat sampai Minggu'
                            : '${kurang.nama} masih bisa dikejar sampai Minggu',
                        style: judul(25),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SubJudul('Evaluasi bulanan'),
            Kartu([
              for (var i = 0; i < 3; i++)
                () {
                  final b = DateTime(h.year, h.month - i);
                  final f = p.diri.fokus[kunciBulan(b)];
                  return BarisMenu(
                    namaBulan[b.month - 1],
                    f != null
                        ? 'Fokusnya: ${f.toLowerCase()}'
                        : i == 0
                        ? 'Masih berjalan, ${h.day} dari ${DateTime(h.year, h.month + 1, 0).day} hari'
                        : 'Lihat rekapnya',
                    () => buka(context, LayarEvaluasi(p, b)),
                    lambang: (Gambar.grafik, i == 0 ? Warna.ubinHijau : Warna.ubinAbu),
                  );
                }(),
            ]),
            if (fokus != null) ...[
              const SubJudul('Fokus bulan ini'),
              Kartu([_fokus(fokus)]),
            ],
          ],
        );
      },
    ),
  );

  /// Kalau fokusnya sama dengan salah satu kebiasaan, hitungannya ikut tampil.
  Widget _fokus(String f) {
    final h = p.hariIni;
    final k = p.kebiasaan
        .where((k) => f.toLowerCase().startsWith(k.nama.toLowerCase()))
        .firstOrNull;
    final hari = k == null
        ? <DateTime>[]
        : hariDi(DateTime(h.year, h.month), h).where(k.pada).toList();
    final n = hari.where((x) => p.semuaHasil[kunciTanggal(x)]?.containsKey(k!.id) ?? false).length;
    return hari.isEmpty
        ? BarisNilai(f, '')
        : BarisNilai(f, '${n * 100 ~/ hari.length}%', ket: '$n dari ${hari.length} hari');
  }
}

/// Infaq paling cepat dibereskan, jadi didahulukan.
Cek? _termudah(List<Cek> d) =>
    d.where((c) => !c.aman && c.nama == 'Infaq').firstOrNull ?? d.where((c) => !c.aman).firstOrNull;

class Cek {
  const Cek(this.nama, this.ket, this.aman, this.aksi, this.buka);

  /// Tulisan tombolnya kalau belum aman.
  final String nama, ket, aksi;
  final bool aman;
  final Widget Function() buka;
}

/// Minggu ini dari Senin sampai hari ini.
List<Cek> cekMinggu(Pengendali p) {
  final h = p.hariIni;
  final senin = tambahHari(h, 1 - h.weekday);
  final hari = hariDi(senin, h).toList();
  final d = <Cek>[];

  if (p.lokasi != null) {
    var lewat = 0, isi = 0;
    for (final x in hari) {
      final j = p.jadwal(x)!;
      for (final w in Waktu.values) {
        if (j.masuk[w]!.isAfter(p.sekarang()) || !p.dihitung(x, w)) continue;
        lewat++;
        if (p.catatan.containsKey('${kunciTanggal(x)}/${w.index}')) isi++;
      }
    }
    d.add(
      Cek(
        'Sholat wajib',
        '$isi dari $lewat sudah dicatat',
        isi == lewat,
        'Catat',
        () => LayarTracker(p),
      ),
    );
  }
  if (p.uang.targetInfaq > 0) {
    final ada = p.uang.infaqMingguIni;
    d.add(
      Cek('Infaq', ada ? 'Sudah ada' : 'Belum ada minggu ini', ada, 'Infaq', () => LayarInfaq(p)),
    );
  }
  if (p.uang.adaJatah) {
    final ok = p.uang.sisaAman >= 0;
    d.add(
      Cek(
        'Uang',
        ok ? 'Belanja di bawah jatah harian' : 'Hari ini lewat ${rupiah(-p.uang.sisaAman)}',
        ok,
        'Lihat',
        () => LayarTransaksi(p),
      ),
    );
  }
  for (final k in p.kebiasaan.where((k) => k.aktif)) {
    final jadwal = hari.where(k.pada).toList();
    if (jadwal.isEmpty) continue;
    final n = jadwal.where((x) => p.semuaHasil[kunciTanggal(x)]?.containsKey(k.id) ?? false).length;
    // Hari ini belum lewat, jadi belum dihitung bolong.
    final wajib = jadwal.where((x) => x.isBefore(h)).length;
    d.add(
      Cek(
        k.nama,
        '$n dari ${jadwal.length} hari',
        n >= wajib,
        'Catat',
        () => LayarKebiasaan(p, k.id!),
      ),
    );
  }
  final latihan = hari.where(p.diri.jadwalLatihan).toList();
  if (latihan.isNotEmpty) {
    final n = hari.where(p.diri.sudahLatihan).length;
    d.add(
      Cek(
        'Workout',
        '$n dari ${latihan.length} jadwal',
        n >= latihan.where((x) => x.isBefore(h)).length,
        'Latihan',
        () => LayarBadan(p),
      ),
    );
  }
  final malam = hari.where((x) => p.diri.curah.containsKey(kunciTanggal(x))).length;
  d.add(Cek('Curah pikiran', '$malam malam menulis', malam > 0, 'Tulis', () => TulisCurah(p)));
  return d;
}

class LayarCekMinggu extends StatelessWidget {
  const LayarCekMinggu(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Cek minggu ini', (context) {
    final d = cekMinggu(p);
    final aman = d.where((c) => c.aman).length;
    final h = p.hariIni;
    final sisa = 7 - h.weekday;
    final kurang = _termudah(d);
    final a = tambahHari(h, 1 - h.weekday), b = tambahHari(h, sisa);
    return [
      KartuHijau(
        atas: '${a.month == b.month ? a.day : tanggalPendek(a)} sampai ${tanggalPendek(b)}',
        besar: '$aman dari ${d.length} aman',
        bawah: aman == d.length
            ? 'Minggu yang rapi. Pertahankan pelan-pelan.'
            : sisa == 0
            ? 'Hari terakhir, masih sempat satu lagi'
            : 'Masih ada $sisa hari untuk mengejar sisanya',
      ),
      const SizedBox(height: 14),
      Kartu([
        for (final c in d)
          _BarisCek(c.nama, c.ket, aman: c.aman, tap: () => buka(context, c.buka()), aksi: c.aksi),
      ]),
      if (kurang != null) ...[
        const SizedBox(height: 18),
        Text(
          kurang.nama == 'Infaq'
              ? 'Satu yang paling gampang sekarang: infaq ${rupiah(p.uang.targetInfaq)}'
                    '${p.uang.sisaPos(3) >= p.uang.targetInfaq ? ', uangnya sudah ada di pos Sedekah' : ''}.'
              : 'Satu yang bisa dikerjakan sekarang: ${kecil(kurang.nama)}.',
          style: isi(16),
        ),
        const SizedBox(height: 18),
        TombolBesar('${kurang.aksi} sekarang', tap: () => buka(context, kurang.buka())),
      ],
    ];
  });
}

class _BarisCek extends StatelessWidget {
  const _BarisCek(this.nama, this.ket, {required this.aman, required this.tap, required this.aksi});
  final String nama, ket, aksi;
  final bool aman;
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: tap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aman ? Warna.kuning : null,
              shape: BoxShape.circle,
              border: aman ? null : Border.all(color: const Color(0xFF6E8A80), width: 2),
            ),
            child: aman ? const Ikon(Bentuk.centang, size: 18, color: Warna.teks) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: isi(16, tebal: 700)),
                Text(ket, style: isi(14, warna: Warna.teksRedup)),
              ],
            ),
          ),
          if (!aman) ...[const SizedBox(width: 10), TombolKecil(aksi, tap, gelap: true)],
        ],
      ),
    ),
  );
}

const _warnaArah = {
  Arah.membaik: Warna.hijauMuda,
  Arah.tetap: Warna.garis,
  Arah.menurun: Color(0xFFF7B49C),
  Arah.belum: Warna.dasar,
};
const _namaArah = {
  Arah.membaik: 'Membaik',
  Arah.tetap: 'Tetap',
  Arah.menurun: 'Perlu dijaga',
  Arah.belum: 'Baru',
};

class LayarEvaluasi extends StatefulWidget {
  const LayarEvaluasi(this.p, this.bulan, {super.key});
  final Pengendali p;
  final DateTime bulan;

  @override
  State<LayarEvaluasi> createState() => _LayarEvaluasiState();
}

class _LayarEvaluasiState extends State<LayarEvaluasi> {
  Pengendali get p => widget.p;
  late DateTime _bulan = widget.bulan;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Evaluasi bulanan', (context) {
    final h = p.hariIni;
    final c = p.catatanSemua;
    final e = evaluasi(c, _bulan, h);
    final banding = e.where((n) => n.arah != Arah.belum).toList();
    final baik = banding.where((n) => n.arah == Arah.membaik).length;
    final ujung = DateTime(_bulan.year, _bulan.month + 1, 0);
    final berjalan = h.isBefore(ujung);
    final lalu = namaBulan[DateTime(_bulan.year, _bulan.month - 1).month - 1];
    final depan = DateTime(_bulan.year, _bulan.month + 1);
    final terbanyak = hariDi(
      _bulan,
      berjalan ? h : ujung,
    ).map(c.tapak).fold(5, (a, b) => a > b ? a : b);
    final membaik = e.where((n) => n.arah == Arah.membaik).map((n) => n.nama).toList();
    final menurun = e.where((n) => n.arah == Arah.menurun).map((n) => n.nama).toList();
    final lihat = pola(c, _bulan, h);
    final usul = saran(c, _bulan, h);
    final fokus = p.diri.fokus[kunciBulan(depan)];
    return [
      NavBulan(_bulan, h, (b) => setState(() => _bulan = b)),
      const SizedBox(height: 10),
      KartuHijau(
        atas: berjalan ? 'Dibanding $lalu di tanggal yang sama' : 'Dibanding $lalu',
        sorot: true,
        besar: banding.isEmpty ? 'Belum ada pembanding' : '$baik dari ${banding.length} membaik',
        bawah: berjalan ? 'Masih berjalan, ${h.day} dari ${ujung.day} hari' : null,
      ),
      const SubJudul('Tapak tiap hari'),
      Kalender(
        _bulan,
        h,
        warna: (x) => warnaTingkat(c.tapak(x), terbanyak),
        arti: ('Sedikit', 'Banyak'),
      ),
      const SubJudul('Semua fitur'),
      if (e.isEmpty)
        const Keterangan('Belum ada catatan di bulan ini.')
      else
        Kartu([
          for (final n in e)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.nama, style: isi(16, tebal: 700)),
                        Text(n.ket, style: isi(14, warna: Warna.teksRedup)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(n.kini, style: isi(16, tebal: 700)),
                      if (n.lalu.isNotEmpty)
                        Text(
                          '${lalu.substring(0, 3)} ${n.lalu}',
                          style: isi(13, warna: Warna.teksRedup),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 84,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: _warnaArah[n.arah],
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _namaArah[n.arah]!,
                      textAlign: TextAlign.center,
                      style: isi(13, tebal: 700),
                    ),
                  ),
                ],
              ),
            ),
        ]),
      if (membaik.isNotEmpty || menurun.isNotEmpty || lihat.isNotEmpty) ...[
        const SubJudul('Yang kelihatan'),
        Kartu([
          for (final (j, t) in [
            ('Yang membaik', membaik.join(', ')),
            ('Yang perlu dijaga', menurun.join(', ')),
            ('Polanya', lihat.join(' ')),
          ])
            if (t.isNotEmpty) BarisNilai(j, '', ket: t),
        ]),
      ],
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: Warna.kuning, borderRadius: BorderRadius.circular(28)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${fokus == null ? 'Saran' : 'Fokus'} untuk ${namaBulan[depan.month - 1]}',
              style: isi(15, tebal: 600),
            ),
            const SizedBox(height: 4),
            Text(fokus ?? usul.first, style: judul(26)),
            const SizedBox(height: 16),
            TombolBesar(
              fokus == null ? 'Pilih fokus' : 'Ganti fokus',
              gelap: true,
              tap: () => bukaLembar<void>(
                context,
                'Fokus bulan ${namaBulan[depan.month - 1]}',
                _Fokus(p, depan, usul),
              ),
            ),
          ],
        ),
      ),
    ];
  });
}

class _Fokus extends StatefulWidget {
  const _Fokus(this.p, this.bulan, this.usul);
  final Pengendali p;
  final DateTime bulan;
  final List<String> usul;

  @override
  State<_Fokus> createState() => _FokusState();
}

class _FokusState extends State<_Fokus> {
  late String _f = widget.usul.first;

  @override
  Widget build(BuildContext context) {
    Future<void> simpan({required bool jadwalkan}) async {
      await widget.p.diri.simpanFokus(kunciBulan(widget.bulan), _f);
      if (jadwalkan) {
        await widget.p.simpanKebiasaan(Kebiasaan(nama: _f));
      }
      if (context.mounted) Navigator.pop(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          'Pilih satu saja',
          Pilihanku(
            widget.usul,
            (x) => x,
            aktif: (x) => x == _f,
            tap: (x) => setState(() => _f = x),
          ),
        ),
        TombolBesar('Jadikan fokus', tap: () => simpan(jadwalkan: false)),
        const SizedBox(height: 8),
        TombolBesar(
          'Fokus dan masukkan ke jadwal harian',
          utama: false,
          tap: () => simpan(jadwalkan: true),
        ),
      ],
    );
  }
}
