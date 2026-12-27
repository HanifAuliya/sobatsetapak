import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/evaluasi.dart';
import '../data/jadwal.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'tabungan.dart';
import 'gajian.dart';
import 'gambar.dart';
import 'laporan.dart';
import 'lembar.dart';
import 'scan.dart';
import 'sholat.dart';
import 'umum.dart';

const warnaPos = [Warna.kuning, Warna.oranye, Color(0xFF3A8A70), Warna.hijauMuda];

/// Batang pembanding untuk bulan atau hari yang lalu.
const hijauLalu = Color(0xFFB5C8BE);

class LayarUang extends StatelessWidget {
  const LayarUang(this.p, {super.key});
  final Pengendali p;

  String _ketPos(int i) {
    final u = p.uang;
    final belum = u.belumBayar.fold(0, (a, t) => a + t.jumlah);
    final setoran = p.diri.impian.where((x) => x.aktif && x.setoran > 0);
    return i == 0 && belum > 0
        ? 'Termasuk ${rupiah(belum)} untuk pengeluaran tetap'
        : i == 2 && setoran.isNotEmpty
        ? setoran.map((x) => '${x.nama} ${rupiah(x.setoran)}').join(', ')
        : 'Dari jatah ${rupiah(u.jatahPos(i))}';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final u = p.uang;
        final h = u.hariIni;
        final awal = DateTime(h.year, h.month);
        final infaq = u.sedekah(awal, h);
        final terakhir = u.transaksi.take(4).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                Expanded(child: Text('Uang', style: judul(28))),
                if (u.gaji > 0)
                  TextButton.icon(
                    onPressed: () => buka(context, LayarGajian(p)),
                    icon: const Garisan(Gambar.kal, ukuran: 18),
                    label: Text(
                      u.adaJatah ? 'Gajian ${u.hariKeGajian} hari lagi' : 'Atur gajian',
                      style: isi(15, tebal: 700),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (u.waktunyaGajian) ...[_Gajian(p), const SizedBox(height: 12)],
            _SisaAman(p),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Tombol(
                    'Pengeluaran',
                    Bentuk.kurang,
                    () => buka(context, CatatKeluar(p)),
                    utama: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Tombol('Scan nota', Bentuk.scan, () => buka(context, ScanNota(p))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Tombol(
                    'Uang masuk',
                    Bentuk.tambah,
                    () => bukaLembar<void>(context, 'Uang masuk', UangMasuk(p)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _LaporanHari(p),
            const SizedBox(height: 14),
            _LaporanBulan(p),
            if (u.adaJatah) ...[
              SubJudul('Sisa tiap pos', aksi: 'Atur', tap: () => buka(context, LayarPembagian(p))),
              Kotak(
                Column(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(child: Text(namaPos[i], style: isi(16, tebal: 700))),
                          Text(rupiah(u.sisaPos(i)), style: isi(16, tebal: 700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Batang(u.sisaPos(i) / u.jatahPos(i), warnaPos[i]),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(_ketPos(i), style: isi(14, warna: Warna.teksRedup)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SubJudul('Kelola'),
            _Kisi([
              _Ubin(
                'Infaq dan sedekah',
                rupiah(infaq),
                u.infaqMingguIni ? 'Minggu ini sudah ada' : 'Minggu ini belum ada',
                const (Gambar.hati, Warna.ubinOranye),
                () => buka(context, LayarInfaq(p)),
              ),
              _Ubin(
                'Pengeluaran tetap',
                rupiah(u.totalTetap),
                u.tetap.isEmpty
                    ? 'Listrik, internet'
                    : u.belumBayar.isEmpty
                    ? 'Semua sudah lunas'
                    : '${u.belumBayar.length} belum dibayar',
                const (Gambar.kal, Warna.ubinAbu),
                () => buka(context, LayarTetap(p)),
              ),
              _Ubin(
                'Talangan',
                rupiah(u.totalTalangan),
                u.belumDiganti.isEmpty
                    ? 'Tidak ada yang ditunggu'
                    : '${u.belumDiganti.length} belum diganti',
                const (Gambar.dua, Warna.ubinHijau),
                () => buka(context, LayarTalangan(p)),
              ),
              _Ubin(
                'Anggaran belanja',
                rupiah(u.totalRencana),
                u.belanja.isEmpty
                    ? 'Rencanakan dulu'
                    : '${u.rencana.where((b) => b.jadi).length} barang direncanakan',
                const (Gambar.tas, Warna.ubinKuning),
                () => buka(context, LayarBelanja(p)),
              ),
              _Ubin(
                'Tabungan impian',
                rupiah(u.tabunganTotal),
                p.diri.impian.where((i) => i.aktif).isEmpty
                    ? 'Isi dan pilih untuk apa'
                    : p.diri.impian.where((i) => i.aktif).map((i) => i.nama).join(', '),
                const (Gambar.bendera, Warna.ubinKuning),
                () => buka(context, LayarTabungan(p)),
              ),
              _Ubin(
                'Dompet',
                '${u.dompet.length} dompet',
                u.dompet.map((d) => d.nama).join(', '),
                const (Gambar.dompet, Warna.ubinHijau),
                () => buka(context, LayarDompet(p)),
              ),
            ]),
            const SizedBox(height: 8),
            Kartu([
              BarisMenu(
                'Zakat',
                'Dicatat terpisah dari sedekah',
                () => buka(context, LayarZakat(p)),
                lambang: const (Gambar.koin, Warna.ubinKuning),
              ),
            ]),
            SubJudul(
              'Terakhir dicatat',
              aksi: terakhir.isEmpty ? null : 'Lihat semua',
              tap: () => buka(context, LayarTransaksi(p)),
            ),
            if (terakhir.isEmpty)
              const Keterangan('Belum ada catatan uang.')
            else
              Kartu([for (final t in terakhir) barisTransaksi(context, p, t)]),
          ],
        );
      },
    ),
  );
}

/// Ubin dua kolom yang sama tinggi di tiap barisnya.
class _Kisi extends StatelessWidget {
  const _Kisi(this.ubin);
  final List<Widget> ubin;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < ubin.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: ubin[i]),
              const SizedBox(width: 8),
              Expanded(child: ubin[i + 1]),
            ],
          ),
        ),
      ],
    ],
  );
}

class _Ubin extends StatelessWidget {
  const _Ubin(this.nama, this.nilai, this.ket, this.lambang, this.tap);
  final Lambang lambang;
  final String nama, nilai, ket;
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => Bayang(_isi());

  Widget _isi() => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: tap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 92),
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(nama, style: isi(15, tebal: 700))),
                const SizedBox(width: 8),
                UbinGambar(lambang.$1, lambang.$2, ukuran: 32),
              ],
            ),
            const SizedBox(height: 6),
            Text(nilai, maxLines: 1, overflow: TextOverflow.ellipsis, style: isi(17, tebal: 700)),
            Text(
              ket,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: isi(13, warna: Warna.teksRedup),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LaporanHari extends StatelessWidget {
  const _LaporanHari(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final u = p.uang;
    return _Ketuk(
      () => buka(context, LayarLaporan(p, harian: true)),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Laporan hari ini', style: isi(17, tebal: 700)),
                Text(
                  'Keluar ${rupiah(u.keluar(u.hariIni, u.hariIni))}'
                  '${u.adaJatah ? ' dari jatah ${rupiah(u.jatahHarian)}' : ''}',
                  style: isi(15, warna: Warna.teksRedup),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text('Buka', style: isi(15, tebal: 700)),
        ],
      ),
    );
  }
}

class _LaporanBulan extends StatelessWidget {
  const _LaporanBulan(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final u = p.uang;
    final h = u.hariIni;
    final (a, b, la, lb) = rentang(DateTime(h.year, h.month), h);
    final kini = u.keluar(a, b), lalu = u.keluar(la, lb);
    final puncak = max(1, max(kini, lalu));
    Widget baris(DateTime bulan, int n, Color warna, {required bool tebal}) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                namaBulan[bulan.month - 1],
                style: isi(14, tebal: tebal ? 600 : 400, warna: tebal ? null : Warna.teksRedup),
              ),
            ),
          ),
          Expanded(child: Palang(n / puncak, warna, tinggi: 16)),
          SizedBox(
            width: 98,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                rupiah(n),
                style: isi(14, tebal: tebal ? 700 : 400, warna: tebal ? null : Warna.teksRedup),
              ),
            ),
          ),
        ],
      ),
    );
    return _Ketuk(
      () => buka(context, LayarLaporan(p)),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Laporan ${namaBulan[h.month - 1]}', style: isi(17, tebal: 700)),
              ),
              Text('Buka', style: isi(15, tebal: 700)),
            ],
          ),
          const SizedBox(height: 4),
          baris(a, kini, Warna.hijauTua, tebal: true),
          baris(la, lalu, hijauLalu, tebal: false),
          const SizedBox(height: 10),
          Text(
            'Keluar sampai tanggal ${b.day}'
            '${lalu == 0 || kini == lalu ? '' : ', ${kini < lalu ? 'turun' : 'naik'} ${rupiah((kini - lalu).abs())}'}',
            style: isi(14, warna: Warna.teksRedup),
          ),
        ],
      ),
    );
  }
}

class _Ketuk extends StatelessWidget {
  const _Ketuk(this.tap, this.anak);
  final VoidCallback tap;
  final Widget anak;

  @override
  Widget build(BuildContext context) => Bayang(_isi());

  Widget _isi() => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: tap,
      child: Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 14), child: anak),
    ),
  );
}

class _Tombol extends StatelessWidget {
  const _Tombol(this.nama, this.ikon, this.tap, {this.utama = false});
  final String nama;
  final Bentuk ikon;
  final VoidCallback tap;
  final bool utama;

  @override
  Widget build(BuildContext context) => Bayang(_isi());

  Widget _isi() => Material(
    color: utama ? Warna.kuning : Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        child: Column(
          children: [
            Ikon(ikon, color: Warna.teks),
            const SizedBox(height: 6),
            FittedBox(child: Text(nama, style: isi(14, tebal: 700))),
          ],
        ),
      ),
    ),
  );
}

class _SisaAman extends StatelessWidget {
  const _SisaAman(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final u = p.uang;
    if (!u.adaJatah) {
      return KartuHijau(
        atas: 'Sisa aman hari ini',
        besar: 'Belum bisa dihitung',
        bawah: 'Catat gaji atau uang yang kamu punya sekarang, nanti dibagi per hari.',
        isinya: TombolBesar(
          u.gaji > 0 ? 'Catat gaji' : 'Isi gaji dulu',
          tap: () => u.gaji > 0
              ? bukaLembar<void>(context, 'Catat gaji', _CatatGaji(p))
              : buka(context, LayarGajian(p)),
        ),
      );
    }
    final lewat = u.sisaAman < 0;
    return KartuHijau(
      atas: lewat ? 'Lewat dari jatah hari ini' : 'Sisa aman hari ini',
      besar: rupiah(u.sisaAman.abs()),
      sorot: true,
      isinya: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Batang(
            u.jatahHarian == 0 || lewat ? 0 : u.sisaAman / u.jatahHarian,
            Warna.kuning,
            dasar: lewat ? Warna.oranye : Warna.hijau,
          ),
          const SizedBox(height: 10),
          Text(
            'Terpakai ${rupiah(u.terpakaiHariIni)} dari jatah ${rupiah(u.jatahHarian)}',
            style: isi(15, warna: KartuHijau.redup),
          ),
        ],
      ),
      baris: [('Saldo semua dompet', rupiah(u.saldoTotal))],
    );
  }
}

class _Gajian extends StatelessWidget {
  const _Gajian(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.kuning,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => bukaLembar<void>(context, 'Catat gaji', _CatatGaji(p)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gajinya sudah masuk?', style: isi(16, tebal: 700)),
                  Text('Konfirmasi supaya langsung dibagi ke empat pos', style: isi(14)),
                ],
              ),
            ),
            const Ikon(Bentuk.kanan),
          ],
        ),
      ),
    ),
  );
}

class _CatatGaji extends StatefulWidget {
  const _CatatGaji(this.p);
  final Pengendali p;

  @override
  State<_CatatGaji> createState() => _CatatGajiState();
}

class _CatatGajiState extends State<_CatatGaji> {
  late final u = widget.p.uang;
  late final _n = Nominal(u.gaji);
  late int _ke = u.dompet.any((d) => d.id == u.dompetGaji) ? u.dompetGaji! : dompetAwal(u, 'Bank');

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nav = Navigator.of(context);
    await u.catatGaji(_n.nilai, _ke);
    nav.pop();
    if (nav.mounted) {
      await bukaLembar<void>(nav.context, 'Sisihkan dulu, baru belanja', Sisihkan(widget.p));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Yang diterima', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian('Masuk ke', PilihDompet(u, _ke, (d) => setState(() => _ke = d))),
      const Keterangan(
        'Kalau ini pertama kali dan gajinya sudah terpakai sebagian, isi sisa uangmu saja.',
      ),
      TombolBesar('Simpan dan bagi', tap: _n.nilai > 0 ? _simpan : null),
    ],
  );
}

/// Ajakan setelah gajian: setoran impian dan tagihan didahulukan.
class Sisihkan extends StatelessWidget {
  const Sisihkan(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: p,
    builder: (context, _) {
      final u = p.uang;
      final mulai = u.periode.$1;
      final d = p.diri.impian.where((i) => i.aktif && i.setoran > 0).toList();
      bool sudah(int id) => u.transaksi.any(
        (t) => t.jenis == Jenis.setor && t.impian == id && !t.pada.isBefore(mulai),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Kartu([
            for (final i in d)
              BarisCentang(
                'Tabungan ${i.nama}',
                sudah(i.id),
                sudah(i.id)
                    ? null
                    : () => bukaLembar<void>(
                        context,
                        'Setor ke ${i.nama}',
                        PindahUang.setor(p, i.id, jumlah: i.setoran),
                      ),
                kanan: rupiah(i.setoran),
              ),
            if (d.isEmpty && u.jatahPos(2) > 0)
              BarisCentang(
                'Tabungan',
                u.sisaPos(2) <= 0,
                u.sisaPos(2) <= 0
                    ? null
                    : () => bukaLembar<void>(
                        context,
                        'Isi tabungan',
                        PindahUang(
                          p,
                          ke: (tabungan: true, id: p.diri.utama?.id ?? tabunganUmum),
                          jumlah: u.sisaPos(2),
                        ),
                      ),
                ket: 'Pilih mau untuk apa',
                kanan: rupiah(u.sisaPos(2)),
              ),
            BarisCentang(
              'Pengeluaran tetap',
              true,
              null,
              ket: 'Otomatis dipisahkan dari sisa aman',
              kanan: rupiah(u.belumBayar.fold(0, (a, t) => a + t.jumlah)),
            ),
            BarisCentang(
              'Sedekah',
              u.sisaPos(3) <= 0,
              () => buka(context, LayarInfaq(p)),
              ket: 'Jatah sampai gajian berikutnya',
              kanan: rupiah(u.sisaPos(3)),
            ),
          ]),
          const SizedBox(height: 14),
          Text(
            'Aman dipakai ${rupiah(u.jatahHarian)} per hari sampai gajian.',
            style: isi(16, tebal: 600),
          ),
          const SizedBox(height: 14),
          TombolBesar('Selesai', tap: () => Navigator.pop(context)),
        ],
      );
    },
  );
}

class LayarPembagian extends StatefulWidget {
  const LayarPembagian(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarPembagian> createState() => _LayarPembagianState();
}

class _LayarPembagianState extends State<LayarPembagian> {
  late final u = widget.p.uang;
  late List<int> _v = [...u.pembagian];

  Future<void> _simpan() async {
    await u.simpanPembagian(_v);
    if (!mounted) return;
    pesan(context, 'Pembagiannya berlaku mulai uang masuk berikutnya');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sisa = 100 - _v.reduce((a, b) => a + b);
    void ubah(int i, int d) => setState(() => _v = [..._v]..[i] += d);
    return Halaman(widget.p, 'Pembagian gaji', (_) {
      final gaji = u.gaji;
      final aman = max(0, gaji * (_v[0] + _v[1]) / 100 - u.totalTetap) / 30 ~/ 100 * 100;
      return [
        KartuHijau(
          atas: 'Gaji per bulan',
          besar: rupiah(gaji),
          isinya: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (gaji > 0) ...[
                TextButton(
                  onPressed: () => buka(context, LayarGajian(widget.p)),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 36),
                    foregroundColor: Warna.kuning,
                  ),
                  child: Text(
                    u.tanggalGajian == 0
                        ? 'Tiap hari terakhir bulan. Ubah'
                        : 'Tiap tanggal ${u.tanggalGajian}. Ubah',
                    style: isi(15, tebal: 700, warna: Warna.kuning),
                  ),
                ),
                const SizedBox(height: 6),
              ] else ...[
                TombolBesar(
                  'Isi gaji dan tanggalnya',
                  tap: () => buka(context, LayarGajian(widget.p)),
                ),
                const SizedBox(height: 14),
              ],
              PalangPos(_v),
              if (gaji > 0) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text('Aman dipakai', style: isi(15, warna: KartuHijau.redup)),
                    ),
                    Text(
                      'sekitar ${rupiah(aman)} per hari',
                      style: isi(16, tebal: 700, warna: Warna.kuning),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Kartu([
          for (var i = 0; i < 4; i++)
            BarisAtur(
              namaPos[i],
              '${_v[i]}%',
              titik: warnaPos[i],
              ket: rupiah(gaji * _v[i] ~/ 100),
              kurang: _v[i] >= 5 ? () => ubah(i, -5) : null,
              tambah: sisa >= 5 ? () => ubah(i, 5) : null,
            ),
        ]),
        const SizedBox(height: 18),
        Keterangan(
          sisa > 0
              ? 'Masih ada $sisa% yang belum dibagi.'
              : 'Semua sudah terbagi. Kurangi satu pos untuk menambah pos lain.',
        ),
        TombolBesar('Simpan pembagian', tap: sisa == 0 ? _simpan : null),
      ];
    });
  }
}

class LayarInfaq extends StatefulWidget {
  const LayarInfaq(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarInfaq> createState() => _LayarInfaqState();
}

class _LayarInfaqState extends State<LayarInfaq> {
  late final u = widget.p.uang;
  late final _n = Nominal(u.targetInfaq);
  late int _dompet = dompetAwal(u, 'Tunai');
  String _jenis = jenisInfaq.first;
  bool _rinci = false;

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  Future<void> _catat() async {
    await u.catat(
      Transaksi(
        pada: u.sekarang(),
        jenis: Jenis.keluar,
        jumlah: _n.nilai,
        kategori: _jenis,
        pos: 3,
        dompet: _dompet,
      ),
    );
    if (mounted) pesan(context, '${rupiah(_n.nilai)} tercatat. Semoga berkah.');
  }

  @override
  Widget build(BuildContext context) => Halaman(widget.p, 'Infaq dan sedekah', (context) {
    final h = u.hariIni;
    final awal = DateTime(h.year, h.month), ujung = DateTime(h.year, h.month + 1, 0);
    final total = u.sedekah(awal, h);
    final riwayat = u.antara(awal, h).where((t) => t.pos == 3).toList();
    final minggu = <(DateTime, DateTime)>[];
    for (var a = awal; !a.isAfter(ujung);) {
      final b = tambahHari(a, 7 - a.weekday);
      minggu.add((a, b.isAfter(ujung) ? ujung : b));
      a = tambahHari(b, 1);
    }
    return [
      KartuHijau(
        muda: true,
        atas: u.adaJatah ? 'Sisa jatah sampai gajian' : 'Disalurkan bulan ini',
        besar: rupiah(u.adaJatah ? u.sisaPos(3) : total),
        bawah: u.adaJatah
            ? '${rupiah(total)} sudah disalurkan di ${namaBulan[h.month - 1]}'
            : '${rupiah(u.sedekah(DateTime(h.year), h))} tahun ini',
        isinya: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (final (i, (a, b)) in minggu.indexed) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: u.sedekah(a, b) > 0
                                ? Warna.hijauTua
                                : a.isAfter(h)
                                ? const Color(0x40FFFFFF)
                                : null,
                            borderRadius: BorderRadius.circular(14),
                            border: u.sedekah(a, b) > 0 || a.isAfter(h)
                                ? null
                                : Border.all(color: Warna.hijauTua, width: 2),
                          ),
                          child: u.sedekah(a, b) > 0
                              ? const Ikon(Bentuk.centang, size: 18, color: Warna.kuning)
                              : null,
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            a == b ? '${a.day}' : '${a.day}–${b.day}',
                            style: isi(13, tebal: 600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(
              u.infaqMingguIni
                  ? 'Minggu ini sudah ada infaq.'
                  : 'Minggu ini belum ada. Targetmu ${rupiah(u.targetInfaq)}.',
              style: isi(15, tebal: 700),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Kotak(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Catat cepat', style: isi(17, tebal: 700)),
            const SizedBox(height: 12),
            Petak(4, [
              for (final n in const [5000, 10000, 20000, 50000])
                ('${n ~/ 1000} ribu', _n.nilai == n, () => setState(() => _n.nilai = n)),
            ]),
            const SizedBox(height: 6),
            Petak(2, [
              for (final x in jenisInfaq) (x, x == _jenis, () => setState(() => _jenis = x)),
            ]),
            if (_rinci) ...[
              const SizedBox(height: 16),
              Bagian('Nominal lain', IsianUang(_n, ubah: () => setState(() {}))),
              Text('Diambil dari', style: isi(15, tebal: 700)),
              const SizedBox(height: 8),
              Petak(3, [
                for (final d in u.dompet)
                  (d.nama, d.id == _dompet, () => setState(() => _dompet = d.id)),
              ]),
            ] else
              TextButton(
                onPressed: () => setState(() => _rinci = true),
                child: Text(
                  'Nominal lain atau ganti dompet, sekarang '
                  '${u.dompet.firstWhere((d) => d.id == _dompet).nama.toLowerCase()}',
                  textAlign: TextAlign.center,
                  style: isi(14, tebal: 600, warna: Warna.teksRedup),
                ),
              ),
            const SizedBox(height: 8),
            TombolBesar('Catat ${rupiah(_n.nilai)}', tap: _n.nilai > 0 ? _catat : null),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Kartu([
        BarisAtur(
          'Target tiap minggu',
          rupiahPendek(u.targetInfaq),
          ket: u.targetInfaq == 0 ? 'Tidak diingatkan' : 'Diingatkan hari Jumat',
          kurang: u.targetInfaq >= 5000 ? () => u.simpanTargetInfaq(u.targetInfaq - 5000) : null,
          tambah: () => u.simpanTargetInfaq(u.targetInfaq + 5000),
        ),
      ]),
      const SubJudul('Riwayat bulan ini'),
      if (riwayat.isEmpty)
        const Keterangan('Belum ada.')
      else
        Kartu([for (final t in riwayat) barisTransaksi(context, widget.p, t)]),
    ];
  });
}

class LayarTetap extends StatelessWidget {
  const LayarTetap(this.p, {super.key});
  final Pengendali p;

  void _isi(BuildContext c, [Tetap? t]) => bukaLembar<void>(
    c,
    t == null ? 'Tambah pengeluaran tetap' : 'Ubah pengeluaran tetap',
    _IsiTetap(p, t),
  );

  @override
  Widget build(BuildContext context) => Halaman(p, 'Pengeluaran tetap', (context) {
    final u = p.uang;
    String ket(Tetap t) {
      final d = u.jatuhTempo(t);
      if (d == null) return 'Tiap tanggal ${t.tanggal}, mulai bulan depan';
      final n = (d.difference(u.hariIni).inHours / 24).round();
      return u.lunas(t) || n > 7
          ? 'Tiap tanggal ${t.tanggal}'
          : n == 0
          ? 'Jatuh tempo hari ini'
          : n > 0
          ? '$n hari lagi'
          : 'Lewat ${-n} hari';
    }

    final belum = u.belumBayar.fold(0, (a, t) => a + t.jumlah);
    return [
      KartuHijau(
        atas: 'Total tiap bulan',
        besar: rupiah(u.totalTetap),
        bawah: u.gaji > 0 && u.totalTetap > 0
            ? '${(u.totalTetap * 100 / u.gaji).round()}% dari gaji, disisihkan sejak gajian'
            : 'Disisihkan sejak gajian, jadi tidak ikut terbelanja',
        isinya: u.tetap.isEmpty
            ? null
            : SizedBox(
                height: 52,
                child: CustomPaint(
                  painter: _GarisBulan(u.hariIni.day, {
                    for (final t in u.tetap) t.tanggal: u.lunas(t),
                  }),
                ),
              ),
      ),
      const SizedBox(height: 14),
      if (u.tetap.isNotEmpty) ...[
        Kartu([
          for (final t in u.tetap)
            BarisNilai(
              t.nama,
              rupiah(t.jumlah),
              ket: ket(t),
              tap: () => _isi(context, t),
              kanan: u.jatuhTempo(t) == null
                  ? null
                  : TombolKecil(
                      u.lunas(t) ? 'Lunas' : 'Sudah bayar',
                      u.lunas(t)
                          ? null
                          : () => bukaLembar<void>(
                              context,
                              'Bayar ${t.nama}',
                              _PilihLalu(
                                p,
                                'Dibayar dari',
                                'Sudah bayar ${rupiah(t.jumlah)}',
                                (d) => u.bayarTetap(t, d),
                              ),
                            ),
                    ),
            ),
        ]),
        Keterangan(
          belum == 0
              ? 'Semua sudah lunas sampai gajian berikutnya.'
              : '${rupiah(belum)} belum dibayar dan sudah dipisahkan dari sisa aman.',
        ),
      ],
      TombolBesar('Tambah pengeluaran tetap', tambah: true, tap: () => _isi(context)),
    ];
  });
}

/// Persentase tiap pos dalam satu batang.
class PalangPos extends StatelessWidget {
  const PalangPos(this.v, {super.key});
  final List<int> v;

  @override
  Widget build(BuildContext context) {
    final sisa = 100 - v.fold<int>(0, (a, b) => a + b);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 18,
        child: Row(
          children: [
            for (var i = 0; i < 4; i++)
              if (v[i] > 0)
                Expanded(
                  flex: v[i],
                  child: Container(margin: const EdgeInsets.only(right: 2), color: warnaPos[i]),
                ),
            if (sisa > 0)
              Expanded(
                flex: sisa,
                child: Container(color: Warna.hijau),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tanggal bayar di garis sebulan. Yang belum lunas berupa lingkaran kosong.
class _GarisBulan extends CustomPainter {
  const _GarisBulan(this.kini, this.tanggal);
  final int kini;
  final Map<int, bool> tanggal;

  @override
  void paint(Canvas c, Size s) {
    double x(int t) => 4 + (s.width - 8) * (t - 1) / 30;
    const y = 12.0;
    final garis = Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    c
      ..drawLine(const Offset(2, y), Offset(s.width - 2, y), garis..color = Warna.hijau)
      ..drawLine(const Offset(2, y), Offset(x(kini), y), garis..color = const Color(0xFF3A8A70));
    var akhir = -99.0;
    void tulis(String t, double di, {bool wajib = false}) {
      final p = TextPainter(
        text: TextSpan(
          text: t,
          style: isi(13, warna: KartuHijau.redup),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final kiri = (di - p.width / 2).clamp(0.0, s.width - p.width);
      if (!wajib && kiri < akhir + 4) return;
      p.paint(c, Offset(kiri, y + 18));
      akhir = kiri + p.width;
    }

    final semua = {...tanggal.keys, kini}.toList()..sort();
    for (final t in semua) {
      final lunas = tanggal[t];
      if (t == kini) {
        c.drawLine(
          Offset(x(t), y - 9),
          Offset(x(t), y + 9),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
      if (lunas != null) {
        c.drawCircle(Offset(x(t), y), 8, Paint()..color = Warna.kuning);
        if (!lunas) c.drawCircle(Offset(x(t), y), 4.5, Paint()..color = Warna.hijauTua);
      }
      tulis(t == kini ? 'Hari ini' : '$t', x(t));
    }
  }

  @override
  bool shouldRepaint(_GarisBulan l) => l.kini != kini || l.tanggal != tanggal;
}

/// Memilih dompet lalu menjalankan satu hal.
class _PilihLalu extends StatefulWidget {
  const _PilihLalu(this.p, this.tanya, this.label, this.jalan);
  final Pengendali p;
  final String tanya, label;
  final Future<void> Function(int) jalan;

  @override
  State<_PilihLalu> createState() => _PilihLaluState();
}

class _PilihLaluState extends State<_PilihLalu> {
  late int _d = dompetAwal(widget.p.uang, 'Bank');

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian(widget.tanya, PilihDompet(widget.p.uang, _d, (d) => setState(() => _d = d))),
      TombolBesar(
        widget.label,
        tap: () async {
          await widget.jalan(_d);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    ],
  );
}

class _IsiTetap extends StatefulWidget {
  const _IsiTetap(this.p, this.t);
  final Pengendali p;
  final Tetap? t;

  @override
  State<_IsiTetap> createState() => _IsiTetapState();
}

class _IsiTetapState extends State<_IsiTetap> {
  late final _nama = TextEditingController(text: widget.t?.nama);
  late final _n = Nominal(widget.t?.jumlah ?? 0);
  late int _tgl = widget.t?.tanggal ?? 1;
  late int _ingat = widget.t?.ingat ?? 3;

  @override
  void dispose() {
    _nama.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.p.uang;
    final bisa = _nama.text.trim().isNotEmpty && _n.nilai > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian('Nama', Isian(_nama, petunjuk: 'Misalnya Listrik', ubah: (_) => setState(() {}))),
        Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
        Kartu([
          BarisAtur(
            'Tanggal bayar',
            '$_tgl',
            kurang: _tgl > 1 ? () => setState(() => _tgl--) : null,
            tambah: _tgl < 31 ? () => setState(() => _tgl++) : null,
          ),
        ]),
        const SizedBox(height: 18),
        Bagian(
          'Ingatkan',
          Pilihanku(
            const [0, 1, 3],
            (n) => n == 0 ? 'Hari itu' : '$n hari sebelum',
            aktif: (n) => n == _ingat,
            tap: (n) => setState(() => _ingat = n),
          ),
        ),
        TombolBesar(
          'Simpan',
          tap: !bisa
              ? null
              : () async {
                  await u.simpanTetap(_nama.text.trim(), _n.nilai, _tgl, _ingat, id: widget.t?.id);
                  if (context.mounted) Navigator.pop(context);
                },
        ),
        if (widget.t != null)
          TextButton(
            onPressed: () async {
              await u.hapusTetap(widget.t!.id);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text('Hapus', style: isi(15, tebal: 700)),
          ),
      ],
    );
  }
}

class LayarTalangan extends StatelessWidget {
  const LayarTalangan(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Talangan', (context) {
    final u = p.uang;
    final belum = u.belumDiganti;
    final lunas = u.talangan.where((t) => t.lunas != null).take(10).toList();
    return [
      KartuHijau(
        atas: 'Uangmu yang masih di teman',
        besar: rupiah(u.totalTalangan),
        baris: [('Saldo semua dompet', rupiah(u.saldoTotal))],
      ),
      const SubJudul('Belum diganti'),
      if (belum.isEmpty)
        const Keterangan('Semua sudah diganti.')
      else
        for (final t in belum)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Kotak(
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(t.nama, style: isi(17, tebal: 700))),
                      Text(rupiah(t.jumlah), style: isi(17, tebal: 700)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            if (t.untuk.isNotEmpty) t.untuk,
                            kecil(sebutHari(t.tanggal, u.hariIni)),
                          ].join(', '),
                          style: isi(15, warna: Warna.teksRedup),
                        ),
                      ),
                      const SizedBox(width: 10),
                      TombolKecil(
                        'Sudah diganti',
                        () => bukaLembar<void>(
                          context,
                          '${t.nama} mengganti',
                          _PilihLalu(
                            p,
                            'Uangnya masuk ke',
                            'Terima ${rupiah(t.jumlah)}',
                            (d) => u.terimaGanti(t, d),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      if (lunas.isNotEmpty) ...[
        const SubJudul('Sudah lunas'),
        Kartu([
          for (final t in lunas)
            BarisNilai(
              t.nama,
              rupiah(t.jumlah),
              ket: 'Diganti ${kecil(sebutHari(t.lunas!, u.hariIni))}',
            ),
        ]),
      ],
      const Keterangan(
        'Uang yang diganti menambah saldo, tapi tidak dihitung sebagai penghasilan baru.',
      ),
      TombolBesar(
        'Catat talangan',
        tambah: true,
        utama: false,
        tap: () => bukaLembar<void>(context, 'Catat talangan', _IsiTalangan(p)),
      ),
    ];
  });
}

class _IsiTalangan extends StatefulWidget {
  const _IsiTalangan(this.p);
  final Pengendali p;

  @override
  State<_IsiTalangan> createState() => _IsiTalanganState();
}

class _IsiTalanganState extends State<_IsiTalangan> {
  final _nama = TextEditingController(), _untuk = TextEditingController();
  final _n = Nominal();
  late int _d = dompetAwal(widget.p.uang, 'Tunai');

  @override
  void dispose() {
    _nama.dispose();
    _untuk.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Siapa', Isian(_nama, petunjuk: 'Nama teman', ubah: (_) => setState(() {}))),
      Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian('Untuk apa, boleh kosong', Isian(_untuk, petunjuk: 'Misalnya bensin')),
      Bagian('Dibayar dari', PilihDompet(widget.p.uang, _d, (d) => setState(() => _d = d))),
      TombolBesar(
        'Simpan',
        tap: _nama.text.trim().isEmpty || _n.nilai == 0
            ? null
            : () async {
                await widget.p.uang.catatKeluar(
                  null,
                  talanganJumlah: _n.nilai,
                  teman: _nama.text.trim(),
                  untuk: _untuk.text.trim(),
                  dompetnya: _d,
                );
                if (context.mounted) Navigator.pop(context);
              },
      ),
    ],
  );
}

class LayarDompet extends StatelessWidget {
  const LayarDompet(this.p, {super.key});
  final Pengendali p;

  String _terakhir(Uang u, Dompet d) {
    final t = u.transaksi
        .where((t) => t.jenis != Jenis.geser && (t.dompet == d.id || t.keDompet == d.id))
        .firstOrNull;
    return t == null ? 'Belum dipakai' : 'Terakhir dipakai ${kecil(sebutHari(t.pada, u.hariIni))}';
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Dompet', (context) {
    final u = p.uang;
    return [
      KartuHijau(atas: 'Saldo semua dompet', besar: rupiah(u.saldoTotal)),
      const SizedBox(height: 14),
      Kartu([
        for (final d in u.dompet)
          BarisMenu(
            d.nama,
            _terakhir(u, d),
            () => bukaLembar<void>(context, d.nama, _IsiDompet(p, d)),
            kanan: rupiah(u.saldo(d)),
          ),
      ]),
      const Keterangan('Ketuk dompet untuk mencocokkan saldonya.'),
      Kartu([
        BarisMenu(
          'Tabungan impian',
          'Tidak dihitung di saldo',
          () => buka(context, LayarTabungan(p)),
          kanan: rupiah(u.tabunganTotal),
        ),
      ]),
      const SizedBox(height: 14),
      TombolBesar(
        'Pindah uang',
        tap: () => bukaLembar<void>(
          context,
          'Pindah uang',
          PindahUang(p, ke: (tabungan: false, id: dompetAwal(u, 'Tunai'))),
        ),
      ),
      const SizedBox(height: 10),
      TombolBesar(
        'Tambah dompet',
        utama: false,
        tambah: true,
        tap: () => bukaLembar<void>(context, 'Tambah dompet', _IsiDompet(p, null)),
      ),
    ];
  });
}

class _IsiDompet extends StatefulWidget {
  const _IsiDompet(this.p, this.d);
  final Pengendali p;
  final Dompet? d;

  @override
  State<_IsiDompet> createState() => _IsiDompetState();
}

class _IsiDompetState extends State<_IsiDompet> {
  late final _nama = TextEditingController(text: widget.d?.nama);
  late final _n = Nominal(widget.d == null ? 0 : widget.p.uang.saldo(widget.d!).clamp(0, 1 << 40));

  @override
  void dispose() {
    _nama.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Nama', Isian(_nama, petunjuk: 'Misalnya GoPay', ubah: (_) => setState(() {}))),
      Bagian('Isinya sekarang', IsianUang(_n)),
      const Keterangan('Mencocokkan saldo tidak dihitung sebagai uang masuk atau keluar.'),
      TombolBesar(
        'Simpan',
        tap: _nama.text.trim().isEmpty
            ? null
            : () async {
                await widget.p.uang.simpanDompet(_nama.text.trim(), _n.nilai, d: widget.d);
                if (context.mounted) Navigator.pop(context);
              },
      ),
    ],
  );
}

class LayarBelanja extends StatelessWidget {
  const LayarBelanja(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Anggaran belanja', (context) {
    final u = p.uang;
    final total = u.totalRencana;

    Future<void> hapus(Belanja b) async {
      await u.hapusBelanja(b.id);
      if (context.mounted) {
        pesan(context, '${b.nama} dihapus', urungkan: () => u.pulihkanBelanja(b));
      }
    }

    Future<void> masukkan(Belanja b) async {
      await u.ubahBelanja(b.id, {'tunda': null, 'jadi': 1});
      if (context.mounted) {
        pesan(context, '${b.nama} masuk daftar', urungkan: () => u.pulihkanBelanja(b));
      }
    }

    return [
      KartuHijau(
        atas: u.adaJatah ? 'Kalau semua dibeli, sisa aman mulai besok' : 'Rencana belanja',
        besar: rupiah(u.adaJatah ? u.jatahBesok(total) : total),
        sorot: true,
        bawah: u.adaJatah ? 'per hari, dari sebelumnya ${rupiah(u.jatahBesok(0))}' : null,
      ),
      SubJudul('Rencana belanja', ket: rupiah(total)),
      if (u.rencana.isEmpty)
        const Keterangan('Tulis dulu yang mau dibeli, supaya kelihatan pengaruhnya.')
      else
        Kartu([
          for (final b in u.rencana)
            BarisCentang(
              b.nama,
              b.jadi,
              () => u.ubahBelanja(b.id, {'jadi': b.jadi ? 0 : 1}),
              ket: b.jadi ? 'Jadi dibeli' : 'Tidak dulu',
              kanan: rupiah(b.perkiraan),
              kotak: true,
              ujung: IconButton(
                tooltip: 'Hapus ${b.nama}',
                onPressed: () => hapus(b),
                icon: const Ikon(Bentuk.silang, size: 16, color: Warna.teksRedup),
              ),
            ),
        ]),
      if (u.ditunda.isNotEmpty) ...[
        const SubJudul('Putuskan besok'),
        for (final b in u.ditunda)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Ditunda(b, hapus: () => hapus(b), tambah: () => masukkan(b)),
          ),
      ],
      const SizedBox(height: 14),
      TombolBesar(
        'Tambah barang',
        tambah: true,
        utama: u.rencana.isEmpty,
        tap: () => bukaLembar<void>(context, 'Mau beli apa?', _IsiBarang(p)),
      ),
      if (u.rencana.any((b) => b.jadi)) ...[
        const SizedBox(height: 8),
        TombolBesar('Mulai belanja', tap: () => buka(context, _DiToko(p))),
      ],
    ];
  });
}

class _Ditunda extends StatelessWidget {
  const _Ditunda(this.b, {required this.hapus, required this.tambah});
  final Belanja b;
  final VoidCallback hapus, tambah;

  @override
  Widget build(BuildContext context) {
    FilledButton tombol(String label, Color dasar, Color teks, VoidCallback tap) => FilledButton(
      onPressed: tap,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        backgroundColor: dasar,
        foregroundColor: teks,
        textStyle: isi(15, tebal: 700),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    return Kartu([
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.nama, style: isi(16, tebal: 700)),
                      Text('Belum dihitung di rencana', style: isi(14, warna: Warna.teksRedup)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(rupiah(b.perkiraan), style: isi(16, tebal: 700)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: tombol('Hapus', Warna.dasar, const Color(0xFFA63A17), hapus),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: tombol('Tambah ke daftar', Warna.hijauTua, Colors.white, tambah),
                ),
              ],
            ),
          ],
        ),
      ),
    ]);
  }
}

class _IsiBarang extends StatefulWidget {
  const _IsiBarang(this.p);
  final Pengendali p;

  @override
  State<_IsiBarang> createState() => _IsiBarangState();
}

class _IsiBarangState extends State<_IsiBarang> {
  final _nama = TextEditingController();
  final _n = Nominal();

  @override
  void dispose() {
    _nama.dispose();
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.p.uang;
    Future<void> simpan({required bool tunda}) async {
      await u.tambahBelanja(_nama.text.trim(), _n.nilai, tunda: tunda);
      if (context.mounted) Navigator.pop(context);
    }

    final lengkap = _nama.text.trim().isNotEmpty && _n.nilai > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          'Barang',
          Isian(_nama, petunjuk: 'Misalnya beras 5 kg', fokus: true, ubah: (_) => setState(() {})),
        ),
        Bagian('Perkiraan harga', IsianUang(_n, ubah: () => setState(() {}))),
        if (u.adaJatah) ...[
          Kartu([
            BarisNilai(
              'Sisa aman mulai besok',
              rupiah(u.jatahBesok(u.totalRencana + _n.nilai)),
              ket: 'Dari ${rupiah(u.jatahBesok(u.totalRencana))} per hari',
            ),
          ]),
          const SizedBox(height: 18),
        ],
        TombolBesar('Tambah ke daftar', tap: lengkap ? () => simpan(tunda: false) : null),
        const SizedBox(height: 8),
        TombolBesar(
          'Masih ragu, putuskan besok',
          utama: false,
          tap: lengkap ? () => simpan(tunda: true) : null,
        ),
      ],
    );
  }
}

class _DiToko extends StatelessWidget {
  const _DiToko(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Di toko', (context) {
    final u = p.uang;
    final d = u.rencana.where((b) => b.jadi).toList();
    final masuk = d.where((b) => b.harga != null);
    final total = masuk.fold<int>(0, (a, b) => a + b.harga!);
    final beda = total - masuk.fold<int>(0, (a, b) => a + b.perkiraan);
    return [
      KartuHijau(
        atas: 'Sudah di keranjang',
        besar: rupiah(total),
        bawah: beda == 0
            ? 'Sesuai perkiraan'
            : '${rupiah(beda.abs())} lebih ${beda > 0 ? 'mahal' : 'murah'} dari perkiraan',
      ),
      const SizedBox(height: 14),
      Kartu([
        for (final b in d)
          BarisNilai(
            b.nama,
            b.harga == null ? '' : rupiah(b.harga!),
            ket: 'Perkiraan ${rupiah(b.perkiraan)}',
            tap: () => bukaLembar<void>(context, b.nama, _Harga(p, b)),
            kanan: b.harga != null
                ? null
                : TombolKecil('Isi harga', () => bukaLembar<void>(context, b.nama, _Harga(p, b))),
          ),
      ]),
      const SizedBox(height: 14),
      TombolBesar(
        'Selesai dan catat',
        tap: masuk.isEmpty
            ? null
            : () async {
                await bukaLembar<void>(
                  context,
                  'Bayar ${rupiah(total)}',
                  _PilihLalu(p, 'Dibayar dari', 'Catat pengeluaran', u.selesaiBelanja),
                );
                if (context.mounted && u.belanja.every((b) => b.harga == null)) {
                  Navigator.pop(context);
                }
              },
      ),
    ];
  });
}

class _Harga extends StatefulWidget {
  const _Harga(this.p, this.b);
  final Pengendali p;
  final Belanja b;

  @override
  State<_Harga> createState() => _HargaState();
}

class _HargaState extends State<_Harga> {
  late final _n = Nominal(widget.b.harga ?? widget.b.perkiraan);

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  Future<void> _simpan(int? n) async {
    await widget.p.uang.ubahBelanja(widget.b.id, {'harga': n});
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Harga aslinya', IsianUang(_n, fokus: true, ubah: () => setState(() {}))),
      TombolBesar('Masuk keranjang', tap: _n.nilai > 0 ? () => _simpan(_n.nilai) : null),
      if (widget.b.harga != null)
        TextButton(
          onPressed: () => _simpan(null),
          child: Text('Keluarkan dari keranjang', style: isi(15, tebal: 700)),
        ),
    ],
  );
}

class LayarZakat extends StatelessWidget {
  const LayarZakat(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Zakat', (context) {
    final u = p.uang;
    final semua = u.transaksi.where((t) => t.jenis == Jenis.zakat).toList();
    final tahun = semua.where((t) => t.pada.year == u.hariIni.year).toList();
    void catat([String? jenis]) =>
        bukaLembar<void>(context, jenis ?? 'Catat zakat', _IsiZakat(p, jenis));
    return [
      KartuHijau(
        muda: true,
        atas: 'Dicatat tahun ini',
        besar: rupiah(tahun.fold<int>(0, (a, t) => a + t.jumlah)),
        bawah: 'Terpisah dari jatah sedekah',
      ),
      const SubJudul('Jenis zakat'),
      Kartu([
        for (final j in _jenisZakat)
          () {
            final d = tahun.where((t) => t.kategori == j).toList();
            return BarisMenu(
              j,
              d.isEmpty ? 'Belum ada catatan' : 'Dibayar ${tanggalPendek(d.first.pada)}',
              () => catat(j),
              kanan: d.isEmpty ? '' : rupiah(d.fold(0, (a, t) => a + t.jumlah)),
            );
          }(),
      ]),
      if (tahun.isNotEmpty) ...[
        const SubJudul('Catatan tahun ini'),
        Kartu([for (final t in tahun) barisTransaksi(context, p, t)]),
      ],
      const Keterangan(
        'Aplikasi hanya mencatat. Untuk wajib atau tidaknya dan besarnya, ikuti hitungan '
        'lembaga zakat yang kamu pakai.',
      ),
      TombolBesar('Catat zakat', tambah: true, tap: catat),
    ];
  });
}

const _jenisZakat = ['Zakat fitrah', 'Zakat penghasilan', 'Zakat maal'];

class _IsiZakat extends StatefulWidget {
  const _IsiZakat(this.p, this.jenis);
  final Pengendali p;
  final String? jenis;

  @override
  State<_IsiZakat> createState() => _IsiZakatState();
}

class _IsiZakatState extends State<_IsiZakat> {
  final _n = Nominal();
  late String _j = widget.jenis ?? _jenisZakat.first;
  late int _d = dompetAwal(widget.p.uang, 'Bank');

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian(
        'Jenis',
        Pilihanku(_jenisZakat, (x) => x, aktif: (x) => x == _j, tap: (x) => setState(() => _j = x)),
      ),
      Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian('Dibayar dari', PilihDompet(widget.p.uang, _d, (d) => setState(() => _d = d))),
      TombolBesar(
        'Simpan',
        tap: _n.nilai == 0
            ? null
            : () async {
                final u = widget.p.uang;
                await u.catat(
                  Transaksi(
                    pada: u.sekarang(),
                    jenis: Jenis.zakat,
                    jumlah: _n.nilai,
                    kategori: _j,
                    dompet: _d,
                  ),
                );
                if (context.mounted) Navigator.pop(context);
              },
      ),
    ],
  );
}
