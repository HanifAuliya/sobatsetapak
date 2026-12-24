import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/cadangan.dart';
import '../data/evaluasi.dart';
import '../data/jadwal.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'laporan_harian.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'uang.dart';
import 'umum.dart';

class LayarLaporan extends StatefulWidget {
  const LayarLaporan(this.p, {super.key, this.harian = false});
  final Pengendali p;
  final bool harian;

  @override
  State<LayarLaporan> createState() => _LayarLaporanState();
}

class _LayarLaporanState extends State<LayarLaporan> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);
  late DateTime _kolom = _bulan;
  late bool _harian = widget.harian;

  Future<void> _ekspor() async {
    final u = p.uang;
    final (a, b, _, _) = rentang(_bulan, p.hariIni);
    final d = u.antara(a, b).toList().reversed;
    final ok = await p.android.simpanBerkas(
      'transaksi-${kunciTanggal(_bulan).substring(0, 7)}.xlsx',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      buatXlsx([
        ['Tanggal', 'Jam', 'Jenis', 'Kategori', 'Catatan', 'Pos', 'Dompet', 'Jumlah'],
        for (final t in d)
          [
            kunciTanggal(t.pada),
            jam(t.pada),
            t.jenis.name,
            t.kategori,
            t.catatan,
            t.pos == null ? '' : namaPos[t.pos!],
            u.dompet.where((x) => x.id == t.dompet).firstOrNull?.nama ?? '',
            t.jenis == Jenis.geser
                ? 0
                : t.menambah
                ? t.jumlah
                : -t.jumlah,
          ],
      ]),
    );
    if (mounted && ok) pesan(context, 'Berkas Excel tersimpan');
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Laporan uang', (context) {
    final pilihan = [
      Segmen(const ['Harian', 'Bulanan'], _harian ? 0 : 1, (i) => setState(() => _harian = i == 0)),
      const SizedBox(height: 14),
    ];
    if (_harian) return [...pilihan, LaporanHarian(p)];
    final u = p.uang;
    final (a, b, la, lb) = rentang(_bulan, p.hariIni);
    final keluar = u.keluar(a, b), lalu = u.keluar(la, lb);
    final masuk = u.masuk(a, b);
    final berjalan = p.hariIni.isBefore(DateTime(_bulan.year, _bulan.month + 1, 0));
    final namaLalu = namaBulan[la.month - 1];
    final kini = u.perKategori(a, b), dulu = u.perKategori(la, lb);
    final kat = {...kini.keys, ...dulu.keys}.toList()
      ..sort((x, y) => (kini[y] ?? 0).compareTo(kini[x] ?? 0));
    final terbesar = [...kini.values, ...dulu.values].fold(1, max);
    final beda = keluar - lalu;
    return [
      ...pilihan,
      NavBulan(_bulan, p.hariIni, (x) => setState(() => _kolom = _bulan = x)),
      const SizedBox(height: 10),
      KartuHijau(
        atas: berjalan ? 'Keluar sampai tanggal ${b.day}' : 'Keluar sebulan',
        besar: rupiah(keluar),
        bawah: lalu == 0
            ? 'Belum ada catatan $namaLalu untuk dibandingkan'
            : beda == 0
            ? 'Sama dengan $namaLalu'
            : '${beda < 0 ? 'Turun' : 'Naik'} ${rupiah(beda.abs())} dari $namaLalu'
                  '${berjalan ? ' di tanggal yang sama' : ''}',
        baris: [
          ('Masuk', rupiah(masuk)),
          ('Belum terpakai', rupiah(masuk - keluar - u.setoran(a, b))),
        ],
      ),
      const SubJudul('Per kategori'),
      Wrap(
        spacing: 16,
        children: [Tanda(Warna.hijauTua, namaBulan[_bulan.month - 1]), Tanda(hijauLalu, namaLalu)],
      ),
      const SizedBox(height: 10),
      if (kat.isEmpty)
        const Keterangan('Belum ada pengeluaran.')
      else
        Kotak(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, k) in kat.indexed)
                InkWell(
                  onTap: () => buka(context, _Kategori(p, k, _bulan)),
                  child: Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 0 : 16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(k, style: isi(15, tebal: 700))),
                            Text(rupiah(kini[k] ?? 0), style: isi(15, tebal: 700)),
                            Text(
                              ' / ${rupiah(dulu[k] ?? 0)}',
                              style: isi(14, warna: Warna.teksRedup),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Palang((kini[k] ?? 0) / terbesar, Warna.hijauTua),
                        const SizedBox(height: 2),
                        Palang((dulu[k] ?? 0) / terbesar, hijauLalu, tinggi: 9),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      const SubJudul('Enam bulan terakhir'),
      Kotak(_tren()),
      if (u.adaJatah && berjalan) ...[
        const SubJudul('Rencana dan kenyataan sejak gajian'),
        Kotak(
          Column(
            children: [
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(namaPos[i], style: isi(15, tebal: 700))),
                          Text(rupiah(u.terpakaiPos(i)), style: isi(15, tebal: 700)),
                          Text(
                            ' dari ${rupiah(u.jatahPos(i))}',
                            style: isi(14, warna: Warna.teksRedup),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Batang(u.terpakaiPos(i) / u.jatahPos(i), Warna.hijauTua),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      const SubJudul('Hari paling boros'),
      _boros(a, b),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: TombolBesar(
              'Transaksi',
              utama: false,
              tap: () => buka(context, LayarTransaksi(p)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: TombolBesar('Ekspor Excel', utama: false, tap: _ekspor)),
        ],
      ),
    ];
  });

  Widget _tren() {
    final u = p.uang;
    final d = [
      for (var i = 5; i >= 0; i--)
        () {
          final x = DateTime(_bulan.year, _bulan.month - i);
          return (x, u.keluar(x, DateTime(x.year, x.month + 1, 0)));
        }(),
    ];
    final puncak = d.map((e) => e.$2).fold(1, max);
    final pilih = d.firstWhere((e) => e.$1 == _kolom, orElse: () => d.last);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${namaBulan[pilih.$1.month - 1]}'
                '${pilih.$1.year == p.hariIni.year && pilih.$1.month == p.hariIni.month ? ', masih berjalan' : ''}',
                style: isi(15, warna: Warna.teksRedup),
              ),
            ),
            Text(rupiah(pilih.$2), style: isi(17, tebal: 700)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (x, n) in d)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: x == pilih.$1,
                  label: '${namaBulan[x.month - 1]} ${rupiah(n)}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _kolom = x),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      child: Column(
                        children: [
                          Container(
                            height: 4 + 120 * n / puncak,
                            decoration: BoxDecoration(
                              color: x == pilih.$1 ? Warna.hijauTua : hijauLalu,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              namaBulan[x.month - 1].substring(0, 3),
                              style: isi(13, tebal: 600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _boros(DateTime a, DateTime b) {
    final n = List.filled(7, 0);
    for (final t in p.uang.antara(a, b).where((t) => t.pengeluaran && t.tetap == null)) {
      n[t.pada.weekday - 1] += t.jumlah;
    }
    final m = n.reduce(max);
    if (m == 0) return const Keterangan('Belum ada pengeluaran.');
    return Kotak(
      Text(
        '${namaHari[n.indexOf(m)]}, total ${rupiah(m)} bulan ini. Tagihan tetap tidak dihitung.',
        style: isi(16),
      ),
    );
  }
}

class _Kategori extends StatelessWidget {
  const _Kategori(this.p, this.nama, this.bulan);
  final Pengendali p;
  final String nama;
  final DateTime bulan;

  @override
  Widget build(BuildContext context) => Halaman(p, nama, (context) {
    final u = p.uang;
    final (a, b, la, lb) = rentang(bulan, p.hariIni);
    final total = u.keluar(a, b, kategori: nama), lalu = u.keluar(la, lb, kategori: nama);
    final d = u.antara(a, b).where((t) => t.pengeluaran && Uang.kelompok(t) == nama).toList();
    final besar = [...d]..sort((x, y) => y.jumlah.compareTo(x.jumlah));
    final batas = u.anggaran[nama] ?? 0;
    final beda = total - lalu;
    final perMinggu = <(DateTime, DateTime, int)>[];
    if (total > 0) {
      for (var x = a; !x.isAfter(b);) {
        final ujung = tambahHari(x, 7 - x.weekday);
        final y = ujung.isAfter(b) ? b : ujung;
        perMinggu.add((x, y, u.keluar(x, y, kategori: nama)));
        x = tambahHari(y, 1);
      }
    }
    final puncak = perMinggu.fold(1, (a, m) => max(a, m.$3));
    bool jalan(DateTime x, DateTime y) => !p.hariIni.isBefore(x) && !p.hariIni.isAfter(y);
    return [
      KartuHijau(
        atas: '${namaBulan[bulan.month - 1]}, sampai tanggal ${b.day}',
        besar: rupiah(total),
        bawah: lalu == 0
            ? null
            : '${beda <= 0 ? 'Turun' : 'Naik'} ${rupiah(beda.abs())} dari ${namaBulan[la.month - 1]}',
        isinya: batas == 0
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Batang(
                    total / batas,
                    total > batas ? Warna.oranye : Warna.kuning,
                    dasar: Warna.hijau,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    total > batas
                        ? 'Lewat ${rupiah(total - batas)} dari anggaran'
                        : 'Sisa ${rupiah(batas - total)} dari anggaran ${rupiah(batas)}',
                    style: isi(15, warna: KartuHijau.redup),
                  ),
                ],
              ),
      ),
      if (perMinggu.isNotEmpty) ...[
        const SubJudul('Per minggu'),
        Kotak(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (x, y, n) in perMinggu)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 62,
                        child: Text(x == y ? '${x.day}' : '${x.day}–${y.day}', style: isi(15)),
                      ),
                      Expanded(
                        child: Palang(
                          n / puncak,
                          jalan(x, y) ? Warna.kuning : Warna.hijauTua,
                          tinggi: 16,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(rupiah(n), style: isi(15, tebal: 700)),
                    ],
                  ),
                ),
              if (perMinggu.any((m) => jalan(m.$1, m.$2)))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Minggu ini masih berjalan.', style: isi(14, warna: Warna.teksRedup)),
                ),
            ],
          ),
        ),
      ],
      const SubJudul('Paling besar'),
      if (besar.isEmpty)
        const Keterangan('Belum ada.')
      else
        Kartu([for (final t in besar.take(8)) barisTransaksi(context, p, t)]),
      const SizedBox(height: 14),
      TombolBesar(
        batas == 0 ? 'Buat anggaran ${nama.toLowerCase()}' : 'Ubah anggaran',
        utama: false,
        tap: () => bukaLembar<void>(context, 'Anggaran sebulan', _Anggaran(p, nama, batas)),
      ),
    ];
  });
}

class _Anggaran extends StatefulWidget {
  const _Anggaran(this.p, this.nama, this.batas);
  final Pengendali p;
  final String nama;
  final int batas;

  @override
  State<_Anggaran> createState() => _AnggaranState();
}

class _AnggaranState extends State<_Anggaran> {
  late final _n = Nominal(widget.batas);

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Batas ${widget.nama.toLowerCase()}', IsianUang(_n, fokus: true)),
      const Keterangan('Kosongkan untuk menghapus batasnya.'),
      TombolBesar(
        'Simpan',
        tap: () async {
          await widget.p.uang.simpanAnggaran(widget.nama, _n.nilai);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}
