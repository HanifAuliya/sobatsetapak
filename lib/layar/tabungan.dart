import 'package:material_ui/material_ui.dart';

import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'impian.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'umum.dart';

String namaTabungan(Pengendali p, int id) => id == tabunganUmum
    ? 'Tabungan umum'
    : p.diri.impian.where((i) => i.id == id).firstOrNull?.nama ?? 'Impian lama';

/// Tabungan yang bisa diisi: tiap impian yang dikejar, lalu yang umum.
List<int> tujuanTabungan(Pengendali p) => [
  for (final i in p.diri.impian)
    if (i.aktif) i.id,
  tabunganUmum,
];

/// Yang ada isinya, termasuk punya impian yang sudah tercapai atau ditunda.
List<int> tabunganBerisi(Pengendali p) => [
  for (final id in [for (final i in p.diri.impian) i.id, tabunganUmum])
    if (p.uang.tabungan(id) > 0) id,
];

/// Memindahkan uang antar dompet, ke tabungan, dari tabungan, atau antar tabungan.
class PindahUang extends StatefulWidget {
  const PindahUang(this.p, {super.key, this.dari, this.ke, this.jumlah})
    : tetapKe = false,
      lama = null;

  /// Tujuannya sudah pasti, jadi tinggal memilih asal uangnya.
  // ignore: prefer_const_constructors_in_immutables
  PindahUang.setor(this.p, int impian, {super.key, this.jumlah})
    : dari = null,
      ke = (tabungan: true, id: impian),
      tetapKe = true,
      lama = null;

  /// Mengubah catatan yang sudah ada, tanggalnya tetap.
  // ignore: prefer_const_constructors_in_immutables
  PindahUang.ubah(this.p, Transaksi t, {super.key})
    : lama = t,
      jumlah = t.jumlah,
      tetapKe = false,
      dari = _asal(t),
      ke = _tujuan(t);

  static Tempat _asal(Transaksi t) => switch (t.jenis) {
    Jenis.ambil => (tabungan: true, id: t.impian!),
    Jenis.geser => (tabungan: true, id: t.dariImpian!),
    _ => (tabungan: false, id: t.dompet),
  };
  static Tempat _tujuan(Transaksi t) => switch (t.jenis) {
    Jenis.ambil => (tabungan: false, id: t.dompet),
    Jenis.pindah => (tabungan: false, id: t.keDompet!),
    _ => (tabungan: true, id: t.impian!),
  };

  static bool bisaUbah(Pengendali p, Transaksi t) =>
      const {Jenis.pindah, Jenis.setor, Jenis.ambil, Jenis.geser}.contains(t.jenis);

  final Pengendali p;
  final Tempat? dari, ke;
  final int? jumlah;
  final bool tetapKe;
  final Transaksi? lama;

  @override
  State<PindahUang> createState() => _PindahUangState();
}

class _PindahUangState extends State<PindahUang> {
  late final p = widget.p;
  late final u = p.uang;
  late final _n = Nominal(widget.jumlah ?? _setoran);
  late Tempat _dari = widget.dari ?? (tabungan: false, id: dompetAwal(u, 'Bank'));
  late Tempat _ke =
      widget.ke ??
      (widget.dari == null
          ? (tabungan: true, id: p.diri.utama?.id ?? tabunganUmum)
          : (tabungan: false, id: dompetAwal(u, 'Bank')));
  late bool _jatah = widget.lama?.pos == 1;

  int get _setoran => widget.tetapKe
      ? p.diri.impian.where((i) => i.id == widget.ke!.id).firstOrNull?.setoran ?? 0
      : 0;

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  String _nama(Tempat t) =>
      t.tabungan ? namaTabungan(p, t.id) : u.dompet.firstWhere((d) => d.id == t.id).nama;

  Widget _pilih(List<int> tabungan, Tempat kini, ValueChanged<Tempat> tap) {
    Widget baris(String label, List<Tempat> d) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: isi(14, warna: Warna.teksRedup)),
        const SizedBox(height: 6),
        Pilihanku<Tempat>(d, _nama, aktif: (t) => t == kini, tap: (t) => setState(() => tap(t))),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        baris('Dompet', [for (final d in u.dompet) (tabungan: false, id: d.id)]),
        if (tabungan.isNotEmpty) ...[
          const SizedBox(height: 12),
          baris('Tabungan', [for (final i in tabungan) (tabungan: true, id: i)]),
        ],
      ],
    );
  }

  Future<void> _simpan() async {
    final t = u.pindahan(
      _dari,
      _ke,
      _n.nilai,
      (i) => namaTabungan(p, i),
      jatah: _jatah && _bisaJatah,
      pada: widget.lama?.pada,
    );
    final id = widget.lama?.id;
    await (id == null ? u.catat(t) : u.ubah(id, t));
    if (mounted) Navigator.pop(context);
  }

  bool get _bisaJatah => u.adaJatah && !_dari.tabungan && _ke.tabungan;

  @override
  Widget build(BuildContext context) {
    // Catatan yang sedang diubah dianggap belum terjadi.
    final lama = widget.lama;
    final ada = u.isiTempat(_dari) + (lama != null && _dari == widget.dari ? lama.jumlah : 0);
    final lebih = _n.nilai > ada;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Bagian(
          'Dari',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pilih(
                [
                  for (final i in tabunganBerisi(p))
                    if (!widget.tetapKe || i != _ke.id) i,
                  if (_dari.tabungan && !tabunganBerisi(p).contains(_dari.id)) _dari.id,
                ],
                _dari,
                (t) => _dari = t,
              ),
              const SizedBox(height: 8),
              Text('Isinya ${rupiah(ada)}', style: isi(15, warna: Warna.teksRedup)),
            ],
          ),
        ),
        if (!widget.tetapKe)
          Bagian(
            'Ke',
            _pilih(
              [
                ...tujuanTabungan(p),
                // Impian yang ditunda tetap bisa jadi tujuan kalau dibuka dari halamannya.
                if (_ke.tabungan && !tujuanTabungan(p).contains(_ke.id)) _ke.id,
              ],
              _ke,
              (t) => _ke = t,
            ),
          ),
        Bagian(
          'Nominal',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IsianUang(_n, ubah: () => setState(() {})),
              const SizedBox(height: 8),
              Pilihanku<int>(
                [50000, 100000, 500000, if (ada > 0) ada],
                (n) => n == ada ? 'Semuanya' : rupiahPendek(n),
                aktif: (n) => n == _n.nilai,
                tap: (n) => setState(() => _n.nilai = n),
              ),
            ],
          ),
        ),
        if (_bisaJatah) ...[
          Kartu([
            BarisCentang(
              'Ambil dari jatah belanja',
              _jatah,
              () => setState(() => _jatah = !_jatah),
              ket: _jatah
                  ? 'Sisa aman harianmu ikut berkurang'
                  : 'Kalau tidak, sisa aman harianmu tetap',
            ),
          ]),
          const SizedBox(height: 14),
        ],
        if (_dari == _ke)
          const Keterangan('Asal dan tujuannya masih sama.')
        else if (lebih)
          Keterangan(
            _dari.tabungan
                ? 'Isi ${_nama(_dari)} tidak sampai segitu.'
                : 'Catatan saldo ${_nama(_dari)} nanti jadi minus. Cocokkan dulu di Dompet kalau '
                      'isinya beda.',
          )
        else if (!_dari.tabungan && !_ke.tabungan)
          const Keterangan('Pindah dompet tidak dihitung sebagai pengeluaran.'),
        TombolBesar(
          lama == null ? 'Pindahkan' : 'Simpan perubahan',
          tap: _dari == _ke || _n.nilai == 0 || (lebih && _dari.tabungan) ? null : _simpan,
        ),
      ],
    );
  }
}

class LayarTabungan extends StatelessWidget {
  const LayarTabungan(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Tabungan impian', (context) {
    final u = p.uang;
    final d = p.diri.impian.where((i) => i.aktif).toList();
    final lain = [
      for (final id in tabunganBerisi(p))
        if (id != tabunganUmum && !d.any((i) => i.id == id)) id,
    ];
    final jatah = u.gaji * u.pembagian[2] ~/ 100;
    final sisa = jatah - d.fold<int>(0, (a, i) => a + i.setoran);
    void setor(int id) => bukaLembar<void>(
      context,
      id == tabunganUmum ? 'Isi tabungan umum' : 'Setor ke ${namaTabungan(p, id)}',
      PindahUang.setor(p, id),
    );
    Widget tombol(String t, VoidCallback tap) => TextButton(
      onPressed: tap,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Text(t, style: isi(15, tebal: 700)),
    );

    return [
      KartuHijau(
        atas: 'Terkumpul semuanya',
        besar: rupiah(u.tabunganTotal),
        bawah: 'Terpisah dari saldo belanja',
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: TombolBesar(
              'Isi tabungan',
              tap: () => bukaLembar<void>(context, 'Isi tabungan', PindahUang(p)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TombolBesar(
              'Pindahkan',
              utama: false,
              tap: tabunganBerisi(p).isEmpty
                  ? null
                  : () => bukaLembar<void>(
                      context,
                      'Pindah uang',
                      PindahUang(p, dari: (tabungan: true, id: tabunganBerisi(p).first)),
                    ),
            ),
          ),
        ],
      ),
      SubJudul(
        'Setoran tiap gajian',
        ket: d.isEmpty || u.gaji == 0
            ? null
            : sisa == 0
            ? 'Pas ${rupiah(jatah)}'
            : sisa > 0
            ? 'Sisa ${rupiah(sisa)}'
            : 'Lewat ${rupiah(-sisa)}',
      ),
      if (d.isEmpty)
        const Keterangan('Belum ada impian. Tabungannya bisa diisi dulu di Tabungan umum.')
      else ...[
        Kartu([
          for (final i in d)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                children: [
                  BarisAtur(
                    i.nama,
                    rupiah(i.setoran),
                    kurang: i.setoran >= 50000
                        ? () => p.diri.simpanImpian({'setoran': i.setoran - 50000}, id: i.id)
                        : null,
                    tambah: () => p.diri.simpanImpian({'setoran': i.setoran + 50000}, id: i.id),
                  ),
                  if (i.biaya > 0) Batang(u.tabungan(i.id) / i.biaya, const Color(0xFF3A8A70)),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      i.biaya > 0
                          ? '${rupiah(u.tabungan(i.id))} dari ${rupiah(i.biaya)}'
                          : '${rupiah(u.tabungan(i.id))} terkumpul',
                      style: isi(14, warna: Warna.teksRedup),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          i.biaya > 0 && i.biaya <= u.tabungan(i.id)
                              ? 'Sudah cukup'
                              : i.biaya > 0 && i.setoran > 0
                              ? 'Tercapai sekitar '
                                    '${((i.biaya - u.tabungan(i.id)) / i.setoran).ceil()} bulan lagi'
                              : '',
                          style: isi(14, tebal: 600),
                        ),
                      ),
                      tombol('Ubah', () => buka(context, FormImpian(p, i: i))),
                      tombol('Isi', () => setor(i.id)),
                    ],
                  ),
                ],
              ),
            ),
        ]),
      ],
      const SubJudul('Lainnya'),
      Kartu([
        BarisNilai(
          'Tabungan umum',
          rupiah(u.tabungan(tabunganUmum)),
          ket: 'Belum ditentukan untuk apa',
          tap: () => setor(tabunganUmum),
        ),
        for (final id in lain)
          BarisNilai(
            namaTabungan(p, id),
            rupiah(u.tabungan(id)),
            ket: 'Impiannya sedang tidak dikejar',
            tap: () => bukaLembar<void>(
              context,
              'Pindah uang',
              PindahUang(p, dari: (tabungan: true, id: id)),
            ),
          ),
      ]),
      const SizedBox(height: 18),
      TombolBesar('Lihat semua impian', utama: false, tap: () => buka(context, LayarImpian(p))),
    ];
  });
}
