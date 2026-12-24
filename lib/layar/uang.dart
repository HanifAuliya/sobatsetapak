import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'impian.dart';
import 'laporan.dart';
import 'lembar.dart';
import 'scan.dart';
import 'sholat.dart';
import 'umum.dart';

const warnaPos = [Warna.kuning, Warna.oranye, Color(0xFF3A8A70), Warna.hijauMuda];

class LayarUang extends StatelessWidget {
  const LayarUang(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final u = p.uang;
        final h = u.hariIni;
        final awal = DateTime(h.year, h.month);
        final keluar = u.keluar(awal, h);
        final infaq = u.sedekah(awal, h);
        final terakhir = u.transaksi.take(4).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                Expanded(child: Text('Uang', style: judul(28))),
                if (u.adaJatah)
                  Text(
                    'Gajian ${u.hariKeGajian} hari lagi',
                    style: isi(15, warna: Warna.teksRedup),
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
                    Icons.remove,
                    () => buka(context, CatatKeluar(p)),
                    utama: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Tombol('Scan nota', Icons.receipt_long, () => buka(context, ScanNota(p))),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Tombol(
                    'Uang masuk',
                    Icons.add,
                    () => bukaLembar<void>(context, 'Uang masuk', UangMasuk(p)),
                  ),
                ),
              ],
            ),
            if (u.adaJatah) ...[
              SubJudul('Sisa tiap pos', aksi: 'Atur', tap: () => buka(context, LayarPembagian(p))),
              Kotak(
                Column(
                  children: [
                    for (var i = 0; i < 4; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: Text(namaPos[i], style: isi(16, tebal: 700))),
                          Text(rupiah(u.sisaPos(i)), style: isi(16, tebal: 700)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Batang(u.sisaPos(i) / u.jatahPos(i), warnaPos[i]),
                    ],
                  ],
                ),
              ),
            ],
            const SubJudul('Kelola'),
            Kartu([
              BarisMenu(
                'Laporan ${namaBulan[h.month - 1]}',
                'Grafik dan perbandingan',
                () => buka(context, LayarLaporan(p)),
                kanan: rupiahPendek(keluar),
              ),
              BarisMenu(
                'Infaq dan sedekah',
                u.infaqMingguIni ? 'Minggu ini sudah ada' : 'Minggu ini belum ada',
                () => buka(context, LayarInfaq(p)),
                kanan: rupiahPendek(infaq),
              ),
              BarisMenu(
                'Pengeluaran tetap',
                u.tetap.isEmpty
                    ? 'Listrik, internet, langganan'
                    : '${u.belumBayar.length} belum dibayar',
                () => buka(context, LayarTetap(p)),
                kanan: rupiahPendek(u.totalTetap),
              ),
              BarisMenu(
                'Talangan',
                u.belumDiganti.isEmpty
                    ? 'Tidak ada yang ditunggu'
                    : '${u.belumDiganti.length} belum diganti',
                () => buka(context, LayarTalangan(p)),
                kanan: rupiahPendek(u.totalTalangan),
              ),
              BarisMenu(
                'Anggaran belanja',
                u.belanja.isEmpty ? 'Rencanakan sebelum ke toko' : '${u.belanja.length} barang',
                () => buka(context, LayarBelanja(p)),
              ),
              BarisMenu(
                'Tabungan impian',
                'Terpisah dari saldo belanja',
                () => buka(context, LayarTabungan(p)),
                kanan: rupiahPendek(u.tabunganTotal),
              ),
              BarisMenu(
                'Dompet',
                u.dompet.map((d) => d.nama).join(', '),
                () => buka(context, LayarDompet(p)),
                kanan: rupiahPendek(u.saldoTotal),
              ),
              BarisMenu(
                'Zakat',
                'Dicatat terpisah dari sedekah',
                () => buka(context, LayarZakat(p)),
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

class _Tombol extends StatelessWidget {
  const _Tombol(this.nama, this.ikon, this.tap, {this.utama = false});
  final String nama;
  final IconData ikon;
  final VoidCallback tap;
  final bool utama;

  @override
  Widget build(BuildContext context) => Material(
    color: utama ? Warna.kuning : Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        child: Column(
          children: [
            Icon(ikon, color: Warna.teks),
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
              : buka(context, LayarPembagian(p)),
        ),
      );
    }
    final lewat = u.sisaAman < 0;
    return KartuHijau(
      atas: lewat ? 'Lewat dari jatah hari ini' : 'Sisa aman hari ini',
      besar: rupiah(u.sisaAman.abs()),
      bawah: 'Terpakai ${rupiah(u.terpakaiHariIni)} dari jatah ${rupiah(u.jatahHarian)}',
      isinya: Batang(
        u.jatahHarian == 0 ? 1 : u.terpakaiHariIni / u.jatahHarian,
        lewat ? Warna.oranye : Warna.kuning,
        dasar: Warna.hijau,
      ),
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
            const Icon(Icons.chevron_right),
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
  late int _ke = dompetAwal(u, 'Bank');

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
                        Setor(p, impian: i.id, jumlah: i.setoran),
                      ),
                kanan: rupiah(i.setoran),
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
  late final _n = Nominal(u.gaji);
  late List<int> _v = [...u.pembagian];
  late int _tgl = u.tanggalGajian;

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    await u.simpanGaji(_n.nilai, tanggal: _tgl);
    await u.simpanPembagian(_v);
    if (!mounted) return;
    pesan(context, 'Pembagiannya berlaku mulai uang masuk berikutnya');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sisa = 100 - _v.reduce((a, b) => a + b);
    void ubah(int i, int d) => setState(() => _v = [..._v]..[i] += d);
    return Halaman(
      widget.p,
      'Pembagian gaji',
      (_) => [
        Bagian('Gaji per bulan', IsianUang(_n, ubah: () => setState(() {}))),
        Kartu([
          BarisAtur(
            'Tanggal gajian',
            '$_tgl',
            ket: 'Diingatkan untuk konfirmasi di tanggal ini',
            kurang: _tgl > 1 ? () => setState(() => _tgl--) : null,
            tambah: _tgl < 31 ? () => setState(() => _tgl++) : null,
          ),
        ]),
        const SubJudul('Dibagi ke empat pos'),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 24,
            child: Row(
              children: [
                for (var i = 0; i < 4; i++)
                  if (_v[i] > 0)
                    Expanded(
                      flex: _v[i],
                      child: ColoredBox(color: warnaPos[i], child: const SizedBox.expand()),
                    ),
                if (sisa > 0)
                  Expanded(
                    flex: sisa,
                    child: const ColoredBox(color: Warna.garis, child: SizedBox.expand()),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Kartu([
          for (var i = 0; i < 4; i++)
            BarisAtur(
              namaPos[i],
              '${_v[i]}%',
              ket: rupiah(_n.nilai * _v[i] ~/ 100),
              kurang: _v[i] >= 5 ? () => ubah(i, -5) : null,
              tambah: sisa >= 5 ? () => ubah(i, 5) : null,
            ),
        ]),
        Keterangan(
          sisa > 0
              ? 'Masih ada $sisa% yang belum dibagi.'
              : 'Semua sudah terbagi. Kurangi satu pos untuk menambah pos lain.',
        ),
        TombolBesar('Simpan pembagian', tap: sisa == 0 ? _simpan : null),
      ],
    );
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
        atas: u.adaJatah ? 'Sisa jatah sampai gajian' : 'Disalurkan bulan ini',
        besar: rupiah(u.adaJatah ? u.sisaPos(3) : total),
        bawah:
            '${rupiah(total)} disalurkan di ${namaBulan[h.month - 1]}, '
            '${rupiah(u.sedekah(DateTime(h.year), h))} tahun ini',
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          for (final (a, b) in minggu)
            Expanded(
              child: Column(
                children: [
                  Icon(
                    u.sedekah(a, b) > 0 ? Icons.check_circle : Icons.circle_outlined,
                    size: 32,
                    color: u.sedekah(a, b) > 0
                        ? Warna.hijauTua
                        : a.isAfter(h)
                        ? Warna.garis
                        : const Color(0xFF6E8A80),
                  ),
                  Text('${a.day}–${b.day}', style: isi(13, warna: Warna.teksRedup)),
                ],
              ),
            ),
        ],
      ),
      Keterangan(
        u.infaqMingguIni
            ? 'Minggu ini sudah ada infaq.'
            : 'Minggu ini belum ada. Targetmu ${rupiah(u.targetInfaq)}.',
      ),
      Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian(
        'Untuk',
        Pilihanku(
          jenisInfaq,
          (x) => x,
          aktif: (x) => x == _jenis,
          tap: (x) => setState(() => _jenis = x),
        ),
      ),
      Bagian('Diambil dari', PilihDompet(u, _dompet, (d) => setState(() => _dompet = d))),
      TombolBesar('Catat ${rupiah(_n.nilai)}', tap: _n.nilai > 0 ? _catat : null),
      const SizedBox(height: 18),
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
                  : FilledButton(
                      onPressed: u.lunas(t)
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
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        backgroundColor: Warna.kuning,
                        foregroundColor: Warna.teks,
                      ),
                      child: Text(u.lunas(t) ? 'Lunas' : 'Bayar', style: isi(14, tebal: 700)),
                    ),
            ),
        ]),
        Keterangan(
          belum == 0
              ? 'Semua sudah lunas sampai gajian berikutnya.'
              : '${rupiah(belum)} belum dibayar dan sudah dipisahkan dari sisa aman.',
        ),
      ],
      TombolBesar('Tambah pengeluaran tetap', tap: () => _isi(context)),
    ];
  });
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
        bawah: 'Saldo semua dompet ${rupiah(u.saldoTotal)}',
      ),
      const SubJudul('Belum diganti'),
      if (belum.isEmpty)
        const Keterangan('Semua sudah diganti.')
      else
        Kartu([
          for (final t in belum)
            BarisNilai(
              t.nama,
              rupiah(t.jumlah),
              ket: [
                if (t.untuk.isNotEmpty) t.untuk,
                sebutHari(t.tanggal, u.hariIni).toLowerCase(),
              ].join(', '),
              kanan: FilledButton(
                onPressed: () => bukaLembar<void>(
                  context,
                  '${t.nama} mengganti',
                  _PilihLalu(
                    p,
                    'Uangnya masuk ke',
                    'Terima ${rupiah(t.jumlah)}',
                    (d) => u.terimaGanti(t, d),
                  ),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: Warna.kuning,
                  foregroundColor: Warna.teks,
                ),
                child: Text('Diganti', style: isi(14, tebal: 700)),
              ),
            ),
        ]),
      if (lunas.isNotEmpty) ...[
        const SubJudul('Sudah lunas'),
        Kartu([
          for (final t in lunas)
            BarisNilai(
              t.nama,
              rupiah(t.jumlah),
              ket: 'Diganti ${sebutHari(t.lunas!, u.hariIni).toLowerCase()}',
            ),
        ]),
      ],
      const Keterangan(
        'Uang yang diganti menambah saldo, tapi tidak dihitung sebagai penghasilan baru.',
      ),
      TombolBesar(
        'Catat talangan',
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
            'Ketuk untuk mencocokkan saldo',
            () => bukaLembar<void>(context, d.nama, _IsiDompet(p, d)),
            kanan: rupiah(u.saldo(d)),
          ),
        BarisNilai('Tabungan impian', rupiah(u.tabunganTotal), ket: 'Tidak dihitung di saldo'),
      ]),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: TombolBesar(
              'Pindah uang',
              tap: () => bukaLembar<void>(context, 'Pindah uang', _Pindah(p)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TombolBesar(
              'Tambah dompet',
              utama: false,
              tap: () => bukaLembar<void>(context, 'Tambah dompet', _IsiDompet(p, null)),
            ),
          ),
        ],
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

class _Pindah extends StatefulWidget {
  const _Pindah(this.p);
  final Pengendali p;

  @override
  State<_Pindah> createState() => _PindahState();
}

class _PindahState extends State<_Pindah> {
  final _n = Nominal();
  late int _a = dompetAwal(widget.p.uang, 'Bank'), _b = dompetAwal(widget.p.uang, 'Tunai');

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.p.uang;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian('Dari', PilihDompet(u, _a, (d) => setState(() => _a = d))),
        Bagian('Ke', PilihDompet(u, _b, (d) => setState(() => _b = d))),
        Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
        const Keterangan('Pindah dompet tidak dihitung sebagai pengeluaran.'),
        TombolBesar(
          'Pindahkan',
          tap: _a == _b || _n.nilai == 0
              ? null
              : () async {
                  await u.catat(
                    Transaksi(
                      pada: u.sekarang(),
                      jenis: Jenis.pindah,
                      jumlah: _n.nilai,
                      kategori: 'Pindah uang',
                      dompet: _a,
                      keDompet: _b,
                    ),
                  );
                  if (context.mounted) Navigator.pop(context);
                },
        ),
      ],
    );
  }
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
        bawah: u.adaJatah ? 'per hari, dari sebelumnya ${rupiah(u.jatahBesok(0))}' : null,
      ),
      SubJudul('Rencana belanja, ${rupiah(total)}'),
      if (u.rencana.isEmpty)
        const Keterangan('Tulis dulu yang mau dibeli, supaya kelihatan pengaruhnya.')
      else
        Kartu([
          for (final b in u.rencana)
            Row(
              children: [
                Expanded(
                  child: BarisCentang(
                    b.nama,
                    b.jadi,
                    () => u.ubahBelanja(b.id, {'jadi': b.jadi ? 0 : 1}),
                    ket: b.jadi ? 'Jadi dibeli' : 'Tidak dulu',
                    kanan: rupiah(b.perkiraan),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus ${b.nama}',
                  onPressed: () => hapus(b),
                  icon: const Icon(Icons.close, size: 20, color: Warna.teksRedup),
                ),
              ],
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
          BarisCentang(
            b.nama,
            b.harga != null,
            () => bukaLembar<void>(context, b.nama, _Harga(p, b)),
            ket: 'Perkiraan ${rupiah(b.perkiraan)}',
            kanan: b.harga == null ? 'Isi harga' : rupiah(b.harga!),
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
    final tahun = u.transaksi
        .where((t) => t.jenis == Jenis.zakat && t.pada.year == u.hariIni.year)
        .toList();
    return [
      KartuHijau(
        atas: 'Dicatat tahun ini',
        besar: rupiah(tahun.fold<int>(0, (a, t) => a + t.jumlah)),
        bawah: 'Terpisah dari jatah sedekah',
      ),
      const SizedBox(height: 14),
      if (tahun.isEmpty)
        const Keterangan('Belum ada catatan zakat.')
      else
        Kartu([for (final t in tahun) barisTransaksi(context, p, t)]),
      const Keterangan(
        'Aplikasi hanya mencatat. Untuk wajib atau tidaknya dan besarnya, ikuti hitungan '
        'lembaga zakat yang kamu pakai.',
      ),
      TombolBesar('Catat zakat', tap: () => bukaLembar<void>(context, 'Catat zakat', _IsiZakat(p))),
    ];
  });
}

class _IsiZakat extends StatefulWidget {
  const _IsiZakat(this.p);
  final Pengendali p;

  @override
  State<_IsiZakat> createState() => _IsiZakatState();
}

class _IsiZakatState extends State<_IsiZakat> {
  final _n = Nominal();
  String _j = 'Zakat fitrah';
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
        Pilihanku(
          const ['Zakat fitrah', 'Zakat penghasilan', 'Zakat maal'],
          (x) => x,
          aktif: (x) => x == _j,
          tap: (x) => setState(() => _j = x),
        ),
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
