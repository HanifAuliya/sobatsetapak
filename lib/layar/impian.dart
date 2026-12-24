import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'kebiasaan.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'umum.dart';

String _bulanTahun(DateTime t) => '${namaBulan[t.month - 1]} ${t.year}';

String ringkasImpian(Pengendali p, Impian i) => i.biaya > 0
    ? '${rupiahPendek(p.uang.tabungan(i.id))} dari ${rupiahPendek(i.biaya)}'
    : i.target == null
    ? 'Tanpa tabungan'
    : 'Target ${_bulanTahun(i.target!)}';

class LayarImpian extends StatelessWidget {
  const LayarImpian(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Impianku', (context) {
    final d = p.diri.impian;
    List<Widget> grup(String j, String status) {
      final x = d.where((i) => i.status == status).toList();
      return [
        if (x.isNotEmpty) ...[
          SubJudul(j),
          Kartu([
            for (final i in x)
              BarisMenu(
                i.nama,
                i.utama && i.aktif ? 'Impian utama, ${ringkasImpian(p, i)}' : ringkasImpian(p, i),
                () => buka(context, LayarSatuImpian(p, i.id)),
              ),
          ]),
        ],
      ];
    }

    return [
      if (d.isEmpty)
        const Keterangan('Mau sampai ke mana? Tulis satu dulu, nanti jadi puncak bukitmu.'),
      ...grup('Sedang dikejar', 'aktif'),
      if (d.where((i) => i.aktif).length > 3)
        const Keterangan('Tiga impian sekaligus sudah banyak. Sisanya bisa ditaruh di Nanti dulu.'),
      ...grup('Nanti dulu', 'nanti'),
      ...grup('Sudah tercapai', 'tercapai'),
      const SizedBox(height: 18),
      TombolBesar('Tambah impian', tap: () => buka(context, FormImpian(p))),
    ];
  });
}

class LayarSatuImpian extends StatelessWidget {
  const LayarSatuImpian(this.p, this.id, {super.key});
  final Pengendali p;
  final int id;

  @override
  Widget build(BuildContext context) {
    final nama = p.diri.impian.firstWhere((i) => i.id == id).nama;
    return Halaman(p, nama, (context) {
      final i = p.diri.impian.firstWhere((i) => i.id == id);
      final kini = p.hariIni;
      final ada = p.uang.tabungan(id);
      final tahap = p.diri.tahapanDari(id);
      final beres = tahap.where((t) => t.selesai).length;
      final keb = p.kebiasaan.where((k) => k.impian == id && k.aktif).toList();
      final perlu = i.perluSebulan(kini, ada);
      final awal = DateTime(kini.year, kini.month);
      final jadwal = [
        for (var h = awal; !h.isAfter(kini); h = tambahHari(h, 1))
          for (final k in keb)
            if (k.pada(h)) p.semuaHasil[kunciTanggal(h)]?.containsKey(k.id) ?? false,
      ];
      final jalan = jadwal.where((x) => x).length;

      Widget bar(String n, double v, String ket) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(n, style: isi(16, tebal: 700))),
                Text('${(v.isFinite ? v * 100 : 0).floor()}%', style: isi(16, tebal: 700)),
              ],
            ),
            const SizedBox(height: 6),
            Batang(v, Warna.kuning),
            const SizedBox(height: 4),
            Text(ket, style: isi(14, warna: Warna.teksRedup)),
          ],
        ),
      );

      return [
        if (i.alasan.isNotEmpty) ...[
          Text('“${i.alasan}”', style: isi(17, tebal: 500)),
          const SizedBox(height: 14),
        ],
        if (i.biaya > 0 || jadwal.isNotEmpty || tahap.isNotEmpty)
          Kotak(
            Column(
              children: [
                if (i.biaya > 0)
                  bar('Tabungan', ada / i.biaya, '${rupiah(ada)} dari ${rupiah(i.biaya)}'),
                if (jadwal.isNotEmpty)
                  bar('Kebiasaan', jalan / jadwal.length, '$jalan dari ${jadwal.length} bulan ini'),
                if (tahap.isNotEmpty)
                  bar('Tahapan', beres / tahap.length, '$beres dari ${tahap.length} tahap selesai'),
              ],
            ),
          ),
        if (i.biaya > ada && i.aktif) ...[
          const SizedBox(height: 12),
          Kotak(
            Text(
              [
                if (i.setoran > 0)
                  'Dengan ${rupiah(i.setoran)} sebulan, sampainya sekitar '
                      '${((i.biaya - ada) / i.setoran).ceil()} bulan lagi.'
                else
                  'Setoran bulanannya belum diatur.',
                if (perlu != null)
                  'Target ${_bulanTahun(i.target!)} perlu ${rupiah(perlu)} sebulan.',
              ].join(' '),
              style: isi(16),
            ),
            warna: Warna.hijauMuda,
          ),
          const SizedBox(height: 12),
          TombolBesar(
            'Setor sekarang',
            tap: () => bukaLembar<void>(context, 'Setor ke $nama', Setor(p, impian: id)),
          ),
        ],
        const SubJudul('Tahapan'),
        Kartu([
          for (final t in tahap)
            Row(
              children: [
                Expanded(child: BarisCentang(t.nama, t.selesai, () => p.diri.ubahTahapan(t))),
                IconButton(
                  tooltip: 'Hapus ${t.nama}',
                  onPressed: () => p.diri.ubahTahapan(t, hapus: true),
                  icon: const Icon(Icons.close, size: 20, color: Warna.teksRedup),
                ),
              ],
            ),
          BarisMenu(
            'Tambah tahapan',
            'Misalnya buat paspor',
            () => bukaLembar<void>(
              context,
              'Tambah tahapan',
              SatuIsian('Langkah berikutnya', (s) => p.diri.tambahTahapan(id, s)),
            ),
          ),
        ]),
        const SubJudul('Kebiasaan pendukung'),
        Kartu([
          for (final k in keb)
            BarisMenu(
              k.judul,
              '${k.ringkasHari}, ${k.kapan.toLowerCase()}',
              () => bukaKebiasaan(context, p, k.id!),
            ),
          BarisMenu(
            'Tambah kebiasaan',
            'Langkah kecil menuju $nama',
            () => bukaFormKebiasaan(context, p, impian: id),
          ),
        ]),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: TombolBesar(
                'Ubah',
                utama: false,
                tap: () => buka(context, FormImpian(p, i: i)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TombolBesar(
                i.aktif ? 'Nanti dulu' : 'Kejar lagi',
                utama: false,
                tap: () => p.diri.simpanImpian({'status': i.aktif ? 'nanti' : 'aktif'}, id: id),
              ),
            ),
          ],
        ),
        if (i.aktif) ...[
          const SizedBox(height: 10),
          if (!i.utama) ...[
            TombolBesar('Jadikan impian utama', utama: false, tap: () => p.diri.jadikanUtama(id)),
            const SizedBox(height: 10),
          ],
          TombolBesar(
            'Sudah tercapai',
            utama: false,
            tap: () async {
              await p.diri.simpanImpian({'status': 'tercapai'}, id: id);
              if (!context.mounted) return;
              await bukaLembar<void>(context, 'Impian tercapai', _Tercapai(p, i));
            },
          ),
        ],
      ];
    });
  }
}

class _Tercapai extends StatelessWidget {
  const _Tercapai(this.p, this.i);
  final Pengendali p;
  final Impian i;

  @override
  Widget build(BuildContext context) {
    final lain = p.diri.impian.where((x) => x.id != i.id && x.status != 'tercapai').toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('${i.nama} selesai. Dari langkah kecil sampai ke puncak.', style: isi(17)),
        const SizedBox(height: 18),
        if (lain.isNotEmpty)
          Bagian(
            'Puncak berikutnya',
            Pilihanku<Impian>(
              lain,
              (x) => x.nama,
              aktif: (_) => false,
              tap: (x) async {
                await p.diri.jadikanUtama(x.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ),
        TombolBesar('Tutup', tap: () => Navigator.pop(context)),
      ],
    );
  }
}

/// Satu isian teks dengan tombol simpan.
class SatuIsian extends StatefulWidget {
  const SatuIsian(this.petunjuk, this.simpan, {super.key, this.awal = ''});
  final String petunjuk, awal;
  final Future<void> Function(String) simpan;

  @override
  State<SatuIsian> createState() => _SatuIsianState();
}

class _SatuIsianState extends State<SatuIsian> {
  late final _t = TextEditingController(text: widget.awal);

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (_t.text.trim().isEmpty) return;
    await widget.simpan(_t.text.trim());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Isian(
        _t,
        petunjuk: widget.petunjuk,
        fokus: true,
        selesai: _simpan,
        ubah: (_) => setState(() {}),
      ),
      const SizedBox(height: 18),
      TombolBesar('Simpan', tap: _t.text.trim().isEmpty ? null : _simpan),
    ],
  );
}

class FormImpian extends StatefulWidget {
  const FormImpian(this.p, {super.key, this.i});
  final Pengendali p;
  final Impian? i;

  @override
  State<FormImpian> createState() => _FormImpianState();
}

class _FormImpianState extends State<FormImpian> {
  late final Impian? _i = widget.i;
  late final _nama = TextEditingController(text: _i?.nama);
  late final _alasan = TextEditingController(text: _i?.alasan);
  late final _biaya = Nominal(_i?.biaya ?? 0);
  late final _setoran = Nominal(_i?.setoran ?? 0);
  late DateTime? _target = _i?.target;
  late bool _nabung = _i == null || _i.biaya > 0;

  @override
  void dispose() {
    for (final c in [_nama, _alasan, _biaya, _setoran]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime _tahun(int n) => DateTime(widget.p.hariIni.year + n, widget.p.hariIni.month);

  Future<void> _simpan() async {
    final d = widget.p.diri;
    final id = await d.simpanImpian({
      'nama': _nama.text.trim(),
      'alasan': _alasan.text.trim(),
      'biaya': _nabung ? _biaya.nilai : 0,
      'setoran': _nabung ? _setoran.nilai : 0,
      'target': _target == null ? null : kunciTanggal(_target!),
    }, id: _i?.id);
    if (!mounted) return;
    Navigator.pop(context);
    if (_i == null) await buka(context, LayarSatuImpian(widget.p, id));
  }

  @override
  Widget build(BuildContext context) {
    void ubah() => setState(() {});
    final perlu = !_nabung || _target == null || _biaya.nilai == 0
        ? null
        : Impian(
            id: 0,
            nama: '',
            alasan: '',
            biaya: _biaya.nilai,
            target: _target,
            setoran: 0,
            utama: false,
            status: 'aktif',
          ).perluSebulan(widget.p.hariIni, _i == null ? 0 : widget.p.uang.tabungan(_i.id));
    return Halaman(
      widget.p,
      _i == null ? 'Impian baru' : 'Ubah impian',
      (_) => [
        Bagian('Mau mencapai apa?', Isian(_nama, petunjuk: 'Misalnya Umrah', ubah: (_) => ubah())),
        Bagian(
          'Kenapa ini penting buatmu?',
          Isian(_alasan, petunjuk: 'Boleh kosong', panjang: 200),
        ),
        Bagian(
          'Kapan targetnya',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final n in [1, 2, 3, 5])
                Pilihan(
                  '$n tahun',
                  aktif: _target == _tahun(n),
                  tap: () => setState(() => _target = _tahun(n)),
                ),
              Pilihan(
                _target == null || [1, 2, 3, 5].any((n) => _tahun(n) == _target)
                    ? 'Pilih bulan'
                    : _bulanTahun(_target!),
                aktif: _target != null && ![1, 2, 3, 5].any((n) => _tahun(n) == _target),
                tap: () async {
                  final h = await showDatePicker(
                    context: context,
                    initialDate: _target ?? _tahun(1),
                    firstDate: widget.p.hariIni,
                    lastDate: _tahun(40),
                    initialDatePickerMode: DatePickerMode.year,
                    helpText: 'Bulan targetnya',
                    cancelText: 'Batal',
                    confirmText: 'Pilih',
                  );
                  if (h != null) setState(() => _target = DateTime(h.year, h.month));
                },
              ),
              Pilihan(
                'Belum tahu',
                aktif: _target == null,
                tap: () => setState(() => _target = null),
              ),
            ],
          ),
        ),
        Bagian(
          'Butuh tabungan?',
          Pilihanku(
            const [true, false],
            (x) => x ? 'Ya' : 'Tidak',
            aktif: (x) => x == _nabung,
            tap: (x) => setState(() => _nabung = x),
          ),
        ),
        if (_nabung) ...[
          Bagian('Perkiraan biaya', IsianUang(_biaya, ubah: ubah)),
          Bagian('Setoran tiap gajian', IsianUang(_setoran, ubah: ubah)),
          if (perlu != null)
            Keterangan(
              'Supaya tercapai di ${_bulanTahun(_target!)}, perlu ${rupiah(perlu)} sebulan.',
            ),
        ],
        TombolBesar('Simpan impian', tap: _nama.text.trim().isEmpty ? null : _simpan),
      ],
    );
  }
}

class Setor extends StatefulWidget {
  const Setor(this.p, {super.key, required this.impian, this.jumlah});
  final Pengendali p;
  final int impian;
  final int? jumlah;

  @override
  State<Setor> createState() => _SetorState();
}

class _SetorState extends State<Setor> {
  late final u = widget.p.uang;
  late final _i = widget.p.diri.impian.firstWhere((i) => i.id == widget.impian);
  late final _n = Nominal(widget.jumlah ?? _i.setoran);
  late int _dompet = dompetAwal(u, 'Bank');

  @override
  void dispose() {
    _n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Bagian('Nominal', IsianUang(_n, ubah: () => setState(() {}))),
      Bagian('Diambil dari', PilihDompet(u, _dompet, (d) => setState(() => _dompet = d))),
      TombolBesar(
        'Setor',
        tap: _n.nilai == 0
            ? null
            : () async {
                await u.catat(
                  Transaksi(
                    pada: u.sekarang(),
                    jenis: Jenis.setor,
                    jumlah: _n.nilai,
                    kategori: 'Tabungan',
                    catatan: 'Setor ke ${_i.nama}',
                    dompet: _dompet,
                    impian: _i.id,
                  ),
                );
                if (context.mounted) Navigator.pop(context);
              },
      ),
    ],
  );
}

class LayarTabungan extends StatelessWidget {
  const LayarTabungan(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Tabungan impian', (context) {
    final u = p.uang;
    final d = p.diri.impian.where((i) => i.aktif && i.biaya > 0).toList();
    final jatah = u.gaji * u.pembagian[2] ~/ 100;
    final sisa = jatah - d.fold<int>(0, (a, i) => a + i.setoran);
    return [
      KartuHijau(
        atas: 'Terkumpul semuanya',
        besar: rupiah(u.tabunganTotal),
        bawah: 'Terpisah dari saldo belanja',
      ),
      SubJudul('Setoran tiap gajian'),
      if (d.isEmpty)
        const Keterangan('Belum ada impian yang butuh tabungan.')
      else ...[
        if (u.gaji > 0)
          Keterangan(
            sisa == 0
                ? 'Pas ${rupiah(jatah)}, sesuai pos Tabungan.'
                : sisa > 0
                ? 'Pos Tabungan masih punya ${rupiah(sisa)} yang belum dibagi.'
                : 'Lewat ${rupiah(-sisa)} dari pos Tabungan.',
          ),
        Kartu([
          for (final i in d)
            Column(
              children: [
                BarisAtur(
                  i.nama,
                  rupiahPendek(i.setoran),
                  ket: i.setoran == 0
                      ? 'Belum ada setoran'
                      : i.biaya <= u.tabungan(i.id)
                      ? 'Sudah cukup'
                      : 'Sekitar ${((i.biaya - u.tabungan(i.id)) / i.setoran).ceil()} bulan lagi',
                  kurang: i.setoran >= 50000
                      ? () => p.diri.simpanImpian({'setoran': i.setoran - 50000}, id: i.id)
                      : null,
                  tambah: () => p.diri.simpanImpian({'setoran': i.setoran + 50000}, id: i.id),
                ),
                Batang(u.tabungan(i.id) / i.biaya, Warna.kuning),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(ringkasImpian(p, i), style: isi(14, warna: Warna.teksRedup)),
                    ),
                    TextButton(
                      onPressed: () =>
                          bukaLembar<void>(context, 'Setor ke ${i.nama}', Setor(p, impian: i.id)),
                      child: Text('Setor', style: isi(15, tebal: 700)),
                    ),
                  ],
                ),
              ],
            ),
        ]),
      ],
      const SizedBox(height: 18),
      TombolBesar('Lihat semua impian', utama: false, tap: () => buka(context, LayarImpian(p))),
    ];
  });
}
