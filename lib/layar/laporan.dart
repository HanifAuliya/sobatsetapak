import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/cadangan.dart';
import '../data/evaluasi.dart';
import '../data/jadwal.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'uang.dart';
import 'umum.dart';

class LayarLaporan extends StatefulWidget {
  const LayarLaporan(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarLaporan> createState() => _LayarLaporanState();
}

class _LayarLaporanState extends State<LayarLaporan> {
  Pengendali get p => widget.p;
  late DateTime _bulan = DateTime(p.hariIni.year, p.hariIni.month);
  late DateTime _kolom = _bulan;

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
            t.menambah ? t.jumlah : -t.jumlah,
          ],
      ]),
    );
    if (mounted && ok) pesan(context, 'Berkas Excel tersimpan');
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Laporan uang', (context) {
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
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: _angka('Masuk', masuk)),
          const SizedBox(width: 10),
          Expanded(child: _angka('Belum terpakai', masuk - keluar - u.setoran(a, b))),
        ],
      ),
      const SubJudul('Per kategori'),
      if (kat.isEmpty)
        const Keterangan('Belum ada pengeluaran.')
      else
        Kotak(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _tanda(Warna.hijauTua, namaBulan[_bulan.month - 1]),
                  const SizedBox(width: 16),
                  _tanda(Warna.hijauMuda, namaLalu),
                ],
              ),
              for (final k in kat)
                InkWell(
                  onTap: () => buka(context, _Kategori(p, k, _bulan)),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(k, style: isi(15, tebal: 700))),
                            Text(rupiah(kini[k] ?? 0), style: isi(15, tebal: 700)),
                            Text(
                              ' / ${rupiahPendek(dulu[k] ?? 0)}',
                              style: isi(14, warna: Warna.teksRedup),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Batang((kini[k] ?? 0) / terbesar, Warna.hijauTua, dasar: Colors.white),
                        const SizedBox(height: 3),
                        Batang((dulu[k] ?? 0) / terbesar, Warna.hijauMuda, dasar: Colors.white),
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
                            ' dari ${rupiahPendek(u.jatahPos(i))}',
                            style: isi(14, warna: Warna.teksRedup),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Batang(u.terpakaiPos(i) / u.jatahPos(i), warnaPos[i]),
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

  Widget _angka(String n, int v) => Kotak(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(n, style: isi(14, warna: Warna.teksRedup)),
        FittedBox(child: Text(rupiah(v), style: judul(20))),
      ],
    ),
  );

  Widget _tanda(Color w, String n) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: w, borderRadius: BorderRadius.circular(4)),
      ),
      const SizedBox(width: 6),
      Text(n, style: isi(14, warna: Warna.teksRedup)),
    ],
  );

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
        Text(namaBulan[pilih.$1.month - 1], style: isi(14, warna: Warna.teksRedup)),
        Text(rupiah(pilih.$2), style: judul(22)),
        const SizedBox(height: 10),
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
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        children: [
                          Container(
                            height: 4 + 120 * n / puncak,
                            decoration: BoxDecoration(
                              color: x == pilih.$1 ? Warna.hijauTua : const Color(0xFFB5C8BE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(namaBulan[x.month - 1].substring(0, 3), style: isi(13)),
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
      const SubJudul('Paling besar'),
      if (besar.isEmpty)
        const Keterangan('Belum ada.')
      else
        Kartu([for (final t in besar.take(8)) barisTransaksi(context, p, t)]),
      const SizedBox(height: 14),
      TombolBesar(
        batas == 0 ? 'Buat anggaran ${nama.toLowerCase()}' : 'Ubah anggaran',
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
