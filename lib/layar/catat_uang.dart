import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'gambar.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'tabungan.dart';
import 'umum.dart';

/// Dompet dengan nama itu, atau yang pertama kalau sudah diganti namanya.
int dompetAwal(Uang u, String nama) =>
    (u.dompet.where((d) => d.nama == nama).firstOrNull ?? u.dompet.first).id;

class PilihDompet extends StatelessWidget {
  const PilihDompet(this.u, this.kini, this.tap, {super.key});
  final Uang u;
  final int kini;
  final ValueChanged<int> tap;

  @override
  Widget build(BuildContext context) =>
      Pilihanku<Dompet>(u.dompet, (d) => d.nama, aktif: (d) => d.id == kini, tap: (d) => tap(d.id));
}

Lambang lambangTransaksi(Transaksi t) =>
    lambangKategori(t.kategori, masuk: t.menambah, talangan: t.talangan != null);

Widget barisTransaksi(BuildContext c, Pengendali p, Transaksi t, {bool tanpaHari = false}) {
  final d = p.uang.dompet.where((d) => d.id == t.dompet).firstOrNull?.nama ?? '';
  final ket = [
    if (!tanpaHari) sebutHari(t.pada, p.hariIni),
    if (t.catatan.isNotEmpty) t.kategori,
    if (t.jenis != Jenis.geser) d.toLowerCase(),
  ].join(', ');
  return BarisNilai(
    t.nama,
    '${t.menambah ? '+' : ''}${rupiah(t.jumlah)}',
    lambang: lambangTransaksi(t),
    ket: ket.isEmpty ? '' : ket[0].toUpperCase() + ket.substring(1),
    tap: () => bukaLembar<void>(c, t.nama, _Rincian(p, t)),
  );
}

class _Rincian extends StatelessWidget {
  const _Rincian(this.p, this.t);
  final Pengendali p;
  final Transaksi t;

  @override
  Widget build(BuildContext context) {
    final u = p.uang;
    String dompet(int? id) => u.dompet.where((d) => d.id == id).firstOrNull?.nama ?? '-';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(rupiah(t.jumlah), style: judul(36, tebal: 800)),
        const SizedBox(height: 14),
        Kartu([
          BarisNilai('Kategori', t.kategori),
          if (t.pos != null) BarisNilai('Pos', namaPos[t.pos!]),
          if (t.jenis == Jenis.geser) ...[
            BarisNilai('Dari', namaTabungan(p, t.dariImpian!)),
            BarisNilai('Ke', namaTabungan(p, t.impian!)),
          ] else
            BarisNilai(t.keDompet == null ? 'Dompet' : 'Dari', dompet(t.dompet)),
          if (t.keDompet != null) BarisNilai('Ke', dompet(t.keDompet)),
          BarisNilai('Waktu', '${tanggalPendek(t.pada)}, ${jam(t.pada)}'),
        ]),
        if (u.fotoNota.contains(t.id)) ...[const SizedBox(height: 14), _FotoNota(p, t.id!)],
        const SizedBox(height: 14),
        if (t.jenis == Jenis.keluar && t.tetap == null && t.pos != 3) ...[
          TombolBesar(
            'Ubah',
            tap: () {
              final nav = Navigator.of(context)..pop();
              nav.push(MaterialPageRoute<void>(builder: (_) => CatatKeluar(p, ubah: t)));
            },
          ),
          const SizedBox(height: 8),
        ],
        if (PindahUang.bisaUbah(p, t)) ...[
          TombolBesar(
            'Ubah',
            tap: () {
              final nav = Navigator.of(context)..pop();
              bukaLembar<void>(nav.context, 'Ubah catatan', PindahUang.ubah(p, t));
            },
          ),
          const SizedBox(height: 8),
        ],
        TombolBesar(
          'Hapus',
          utama: false,
          tap: () async {
            final ok = await yakin(
              context,
              'Hapus catatan ini?',
              t.jenis == Jenis.talangan
                  ? 'Catatan talangannya ikut terhapus, dan saldonya disesuaikan lagi.'
                  : 'Saldo dan sisa amanmu disesuaikan lagi.',
              'Hapus',
            );
            if (!ok) return;
            await u.hapus(t);
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }
}

class _FotoNota extends StatefulWidget {
  const _FotoNota(this.p, this.id);
  final Pengendali p;
  final int id;

  @override
  State<_FotoNota> createState() => _FotoNotaState();
}

class _FotoNotaState extends State<_FotoNota> {
  late final _isi = widget.p.db.fotoNota(widget.id);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _isi,
    builder: (context, s) {
      final f = s.data;
      if (f == null) return const SizedBox(height: 180);
      return Semantics(
        button: true,
        label: 'Foto nota, ketuk untuk memperbesar',
        child: GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (c) => GestureDetector(
              onTap: () => Navigator.pop(c),
              child: InteractiveViewer(maxScale: 5, child: Center(child: Image.memory(f))),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.memory(
              f,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(),
            ),
          ),
        ),
      );
    },
  );
}

class CatatKeluar extends StatefulWidget {
  const CatatKeluar(this.p, {super.key, this.ubah});
  final Pengendali p;
  final Transaksi? ubah;

  @override
  State<CatatKeluar> createState() => _CatatKeluarState();
}

class _CatatKeluarState extends State<CatatKeluar> {
  late final u = widget.p.uang;
  late final Transaksi? _t = widget.ubah;
  late int _n = _t?.jumlah ?? 0;
  late String _kat = _t?.kategori ?? 'Makan';
  late int _pos = _t?.pos ?? 0;
  late int _dompet = _t?.dompet ?? dompetAwal(u, 'Tunai');
  late DateTime _hari = tanggalSaja(_t?.pada ?? u.sekarang());
  late final _catatan = TextEditingController(text: _t?.catatan);
  final _teman = TextEditingController();
  final _bagian = Nominal();
  bool _talang = false;
  late bool _rinci = _t != null;

  @override
  void dispose() {
    _catatan.dispose();
    _teman.dispose();
    _bagian.dispose();
    super.dispose();
  }

  int get _bagianTeman => _talang ? _bagian.nilai : 0;
  int get _milikku => _n - _bagianTeman;
  bool get _bisa =>
      _n > 0 && _milikku >= 0 && (!_talang || (_bagianTeman > 0 && _teman.text.trim().isNotEmpty));

  void _ketik(String k) {
    final baru = switch (k) {
      'Hapus' => _n ~/ 10,
      _ => int.parse('$_n$k'),
    };
    if (baru <= 999999999) setState(() => _n = baru);
  }

  Future<void> _pilihTanggal() async {
    final h = await showDatePicker(
      context: context,
      initialDate: _hari,
      firstDate: DateTime(2020),
      lastDate: u.hariIni,
      helpText: 'Tanggalnya',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (h != null) setState(() => _hari = h);
  }

  Future<void> _simpan() async {
    final kini = u.sekarang();
    final pada = _t != null && tanggalSaja(_t.pada) == _hari
        ? _t.pada
        : _hari == u.hariIni
        ? kini
        : _hari.add(const Duration(hours: 12));
    Transaksi buat(int jumlah) => Transaksi(
      pada: pada,
      jenis: Jenis.keluar,
      jumlah: jumlah,
      kategori: _kat,
      catatan: _catatan.text.trim(),
      pos: _pos,
      dompet: _dompet,
    );
    if (_t != null) {
      await u.ubah(_t.id!, buat(_n));
    } else {
      await u.catatKeluar(
        _milikku > 0 ? buat(_milikku) : null,
        talanganJumlah: _bagianTeman,
        teman: _teman.text.trim(),
        untuk: _catatan.text.trim().isEmpty ? _kat : _catatan.text.trim(),
        dompetnya: _dompet,
      );
    }
    if (!mounted) return;
    pesan(context, 'Tersimpan');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sisa = u.sisaAman - (_hari == u.hariIni && _pos < 2 ? _milikku - (_t?.jumlah ?? 0) : 0);
    return Halaman(
      widget.p,
      _t == null ? 'Catat pengeluaran' : 'Ubah pengeluaran',
      (_) => [
        Center(
          child: FittedBox(child: Text(rupiah(_n), style: judul(48, tebal: 800))),
        ),
        if (u.adaJatah) ...[
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: sisa >= 0 ? Warna.garis : Warna.oranye,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                sisa >= 0
                    ? 'Sisa aman hari ini jadi ${rupiah(sisa)}'
                    : 'Lewat ${rupiah(-sisa)} dari sisa aman hari ini',
                textAlign: TextAlign.center,
                style: isi(14, tebal: 600),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Petak(3, [
          for (final x in kategoriKeluar.keys)
            (
              x,
              x == _kat,
              () => setState(() {
                _kat = x;
                _pos = kategoriKeluar[x]!;
              }),
            ),
        ], latar: Colors.white),
        const SizedBox(height: 14),
        Kartu([
          if (_t == null)
            BarisSakelar(
              'Bayari teman juga',
              _talang
                  ? 'Kamu ${rupiah(_milikku.clamp(0, _n))}, teman ${rupiah(_bagianTeman)}'
                  : 'Bagiannya masuk ke Talangan',
              _talang,
              (v) => setState(() {
                _talang = v;
                if (v && _bagian.nilai == 0) _bagian.nilai = _n ~/ 2;
              }),
            ),
          if (!_rinci)
            BarisMenu(
              '${u.dompet.firstWhere((d) => d.id == _dompet).nama}, '
                  '${kecil(sebutHari(_hari, u.hariIni))}',
              'Masuk pos ${namaPos[_pos]}. Ketuk untuk mengganti',
              () => setState(() => _rinci = true),
            )
          else
            BarisMenu('Tanggal', sebutHari(_hari, u.hariIni), _pilihTanggal),
        ]),
        const SizedBox(height: 14),
        if (_rinci) ...[
          Bagian('Dibayar dari', PilihDompet(u, _dompet, (d) => setState(() => _dompet = d))),
          Bagian(
            'Pos',
            Pilihanku(
              const [0, 1],
              (i) => namaPos[i],
              aktif: (i) => i == _pos,
              tap: (i) => setState(() => _pos = i),
            ),
          ),
        ],
        if (_talang) ...[
          Bagian('Nama teman', Isian(_teman, petunjuk: 'Siapa', ubah: (_) => setState(() {}))),
          Bagian('Bagian teman', IsianUang(_bagian, ubah: () => setState(() {}))),
        ],
        Isian(_catatan, petunjuk: 'Catatan, boleh kosong'),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 2.3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '000', '0', 'Hapus'])
              FilledButton(
                onPressed: () => _ketik(k),
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.white,
                  foregroundColor: Warna.teks,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Text(k, style: k == 'Hapus' ? isi(15, tebal: 700) : judul(22)),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TombolBesar('Simpan', tap: _bisa ? _simpan : null),
      ],
    );
  }
}

class UangMasuk extends StatefulWidget {
  const UangMasuk(this.p, {super.key});
  final Pengendali p;

  @override
  State<UangMasuk> createState() => _UangMasukState();
}

class _UangMasukState extends State<UangMasuk> {
  late final u = widget.p.uang;
  final _n = Nominal();
  String _dari = kategoriMasuk.first;
  int? _pos;
  late int _dompet = dompetAwal(u, 'Bank');

  /// Tabungan yang langsung diisi, null berarti nanti saja.
  int? _untuk;

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  List<int> get _bagi =>
      _pos == null ? u.pembagian : [for (var i = 0; i < 4; i++) i == _pos ? 100 : 0];

  int get _tabungan => (_n.nilai * _bagi[2] / 100).round();

  Future<void> _simpan() async {
    final masuk = Transaksi(
      pada: u.sekarang(),
      jenis: Jenis.masuk,
      jumlah: _n.nilai,
      kategori: _dari,
      bagi: _bagi,
      dompet: _dompet,
    );
    await u.catatSemua([
      masuk,
      if (_untuk != null && _tabungan > 0)
        u.pindahan(
          (tabungan: false, id: _dompet),
          (tabungan: true, id: _untuk!),
          _tabungan,
          (i) => namaTabungan(widget.p, i),
        ),
    ]);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian(
        'Dari mana',
        Pilihanku(
          ['Gaji', ...kategoriMasuk],
          (x) => x,
          aktif: (x) => x == _dari,
          tap: (x) => setState(() => _dari = x),
        ),
      ),
      Bagian(
        'Dipakai untuk',
        Pilihanku<int?>(
          const [null, 0, 1, 2, 3],
          (i) => i == null ? 'Dibagi ke semua pos' : namaPos[i],
          aktif: (i) => i == _pos,
          tap: (i) => setState(() {
            _pos = i;
            _untuk = i == 2 ? widget.p.diri.utama?.id ?? tabunganUmum : null;
          }),
        ),
      ),
      Bagian('Masuk ke', PilihDompet(u, _dompet, (d) => setState(() => _dompet = d))),
      if (_n.nilai > 0 && _pos == null)
        Keterangan(
          [
            for (var i = 0; i < 4; i++)
              if (_bagi[i] > 0) '${namaPos[i]} ${rupiah(_n.nilai * _bagi[i] ~/ 100)}',
          ].join(', '),
        ),
      if (_bagi[2] > 0)
        Bagian(
          _n.nilai == 0 ? 'Tabungannya untuk apa' : 'Tabungan ${rupiah(_tabungan)} untuk apa',
          Pilihanku<int?>(
            [null, ...tujuanTabungan(widget.p)],
            (i) => i == null ? 'Nanti saja' : namaTabungan(widget.p, i),
            aktif: (i) => i == _untuk,
            tap: (i) => setState(() => _untuk = i),
          ),
        ),
      const Keterangan('Uang yang diganti teman dicatat lewat Talangan, bukan di sini.'),
      TombolBesar('Simpan', tap: _n.nilai == 0 ? null : _simpan),
    ],
  );
}

class LayarTransaksi extends StatefulWidget {
  const LayarTransaksi(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarTransaksi> createState() => _LayarTransaksiState();
}

class _LayarTransaksiState extends State<LayarTransaksi> {
  final _cari = TextEditingController();
  String _f = 'Semua';
  int _batas = 60;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  bool _cocok(Transaksi t) {
    final q = _cari.text.trim().toLowerCase();
    return (q.isEmpty || '${t.kategori} ${t.catatan}'.toLowerCase().contains(q)) &&
        switch (_f) {
          'Keluar' => t.pengeluaran && t.pos != 3,
          'Masuk' => t.menambah,
          'Talangan' => t.jenis == Jenis.talangan || t.jenis == Jenis.ganti,
          'Sedekah' => t.pos == 3,
          _ => true,
        };
  }

  @override
  Widget build(BuildContext context) => Halaman(widget.p, 'Transaksi', (context) {
    final semua = widget.p.uang.transaksi.where(_cocok).toList();
    final grup = <DateTime, List<Transaksi>>{};
    for (final t in semua.take(_batas)) {
      (grup[tanggalSaja(t.pada)] ??= []).add(t);
    }
    return [
      Isian(_cari, petunjuk: 'Cari nama atau catatan', ubah: (_) => setState(() {})),
      const SizedBox(height: 12),
      Pilihanku(
        const ['Semua', 'Keluar', 'Masuk', 'Talangan', 'Sedekah'],
        (x) => x,
        aktif: (x) => x == _f,
        tap: (x) => setState(() => _f = x),
      ),
      if (semua.isEmpty) const Keterangan('Tidak ada yang cocok.'),
      for (final e in grup.entries) ...[
        SubJudul(sebutHari(e.key, widget.p.hariIni)),
        Kartu([for (final t in e.value) barisTransaksi(context, widget.p, t, tanpaHari: true)]),
      ],
      if (semua.length > _batas) ...[
        const SizedBox(height: 14),
        TombolBesar('Tampilkan lebih lama', utama: false, tap: () => setState(() => _batas += 60)),
      ],
    ];
  });
}
