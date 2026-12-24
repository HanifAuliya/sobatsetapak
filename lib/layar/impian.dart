import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'catat_uang.dart';
import 'foto_impian.dart';
import 'kebiasaan.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'tabungan.dart';
import 'popup.dart';
import 'umum.dart';

String bulanTahun(DateTime t) => '${namaBulan[t.month - 1]} ${t.year}';

String _penuh(int n) => rupiahPendek(n).replaceAll(' jt', ' juta').replaceAll(' rb', ' ribu');

String ringkasImpian(Pengendali p, Impian i) => i.biaya > 0
    ? '${_penuh(p.uang.tabungan(i.id))} dari ${_penuh(i.biaya)}'
    : p.uang.tabungan(i.id) > 0
    ? '${_penuh(p.uang.tabungan(i.id))} terkumpul'
    : i.target == null
    ? 'Tanpa tabungan'
    : 'Target ${bulanTahun(i.target!)}';

class LayarImpian extends StatelessWidget {
  const LayarImpian(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Halaman(p, 'Impianku', (context) {
    final d = p.diri.impian;
    final utama = p.diri.utama;
    List<Widget> grup(String j, String status) {
      final x = d.where((i) => i.status == status && i != utama).toList();
      return [
        if (x.isNotEmpty) ...[
          SubJudul(j),
          for (final i in x)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: KartuImpianKecil(p, i)),
        ],
      ];
    }

    return [
      if (d.isEmpty)
        const Keterangan('Mau sampai ke mana? Tulis satu dulu, nanti jadi puncak bukitmu.'),
      if (utama != null) KartuImpian(p, utama),
      if (utama != null) const SizedBox(height: 14),
      for (final i in d.where((i) => i.aktif && i != utama))
        Padding(padding: const EdgeInsets.only(bottom: 14), child: KartuImpianKecil(p, i)),
      if (d.where((i) => i.aktif).length > 3)
        const Keterangan('Tiga impian sekaligus sudah banyak. Sisanya bisa ditaruh di Nanti dulu.'),
      if (d.any((i) => i.status == 'nanti')) ...[
        const SubJudul('Nanti dulu'),
        Kartu([
          for (final i in d.where((i) => i.status == 'nanti'))
            BarisNilai(
              i.nama,
              '',
              ket: 'Belum aktif',
              tap: () => buka(context, LayarSatuImpian(p, i.id)),
              kanan: TextButton(
                onPressed: () => p.diri.simpanImpian({'status': 'aktif'}, id: i.id),
                style: TextButton.styleFrom(
                  backgroundColor: Warna.dasar,
                  minimumSize: const Size(72, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text('Aktifkan', style: isi(14, tebal: 700)),
              ),
            ),
        ]),
      ],
      ...grup('Sudah tercapai', 'tercapai'),
      const SizedBox(height: 18),
      TombolBesar('Tambah impian', tambah: true, tap: () => buka(context, FormImpian(p))),
    ];
  });
}

class LayarSatuImpian extends StatelessWidget {
  const LayarSatuImpian(this.p, this.id, {super.key});
  final Pengendali p;
  final int id;

  @override
  Widget build(BuildContext context) {
    // Yang terakhir dilihat tetap dipakai selama halamannya menutup setelah dihapus.
    var i = p.diri.impian.firstWhere((i) => i.id == id);
    return Halaman(p, i.nama, (context) {
      i = p.diri.impian.where((x) => x.id == id).firstOrNull ?? i;
      final nama = i.nama;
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
            Batang(v, const Color(0xFF3A8A70)),
            const SizedBox(height: 4),
            Text(ket, style: isi(14, warna: Warna.teksRedup)),
          ],
        ),
      );

      final riwayat = p.uang.riwayatTabungan(id);
      return [
        FotoImpian(p, i),
        const SizedBox(height: 14),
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
        if (i.status != 'tercapai' || ada > 0) ...[
          const SizedBox(height: 12),
          Kotak(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  i.biaya > 0 && ada >= i.biaya
                      ? 'Tabungannya sudah cukup'
                      : i.biaya > 0 && i.setoran > 0
                      ? 'Dengan ${rupiah(i.setoran)} sebulan, sampainya sekitar '
                            '${((i.biaya - ada) / i.setoran).ceil()} bulan lagi'
                      : 'Terkumpul ${rupiah(ada)}',
                  style: judul(22),
                ),
                if (perlu != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Target ${bulanTahun(i.target!)} perlu ${rupiah(perlu)} sebulan.',
                    style: isi(15),
                  ),
                ],
                const SizedBox(height: 14),
                TombolBesar(
                  'Isi tabungan',
                  gelap: true,
                  tap: () => bukaLembar<void>(context, 'Setor ke $nama', PindahUang.setor(p, id)),
                ),
                Row(
                  children: [
                    if (ada > 0)
                      Expanded(
                        child: TextButton(
                          onPressed: () => bukaLembar<void>(
                            context,
                            'Pindah uang',
                            PindahUang(p, dari: (tabungan: true, id: id)),
                          ),
                          child: Text(
                            'Ambil atau pindah',
                            textAlign: TextAlign.center,
                            style: isi(15, tebal: 700),
                          ),
                        ),
                      ),
                    Expanded(
                      child: TextButton(
                        onPressed: () => buka(context, LayarTabungan(p)),
                        child: Text(
                          'Atur setoran',
                          textAlign: TextAlign.center,
                          style: isi(15, tebal: 700),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            warna: Warna.kuning,
          ),
        ],
        const SubJudul('Tahapan'),
        Kartu([
          for (final t in tahap)
            BarisCentang(
              t.nama,
              t.selesai,
              () => p.diri.ubahTahapan(t),
              ujung: IconButton(
                tooltip: 'Hapus ${t.nama}',
                onPressed: () => p.diri.ubahTahapan(t, hapus: true),
                icon: const Ikon(Bentuk.silang, size: 16, color: Warna.teksRedup),
              ),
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
              k.nama,
              [if (k.takaran.isNotEmpty) k.takaran, kecil(k.kapan)].join(', '),
              () => bukaKebiasaan(context, p, k.id!),
            ),
          BarisMenu(
            'Tambah kebiasaan',
            'Langkah kecil menuju $nama',
            () => bukaFormKebiasaan(context, p, impian: id),
          ),
        ]),
        if (riwayat.isNotEmpty) ...[
          const SubJudul('Riwayat tabungan'),
          Kartu([for (final t in riwayat.take(5)) barisTransaksi(context, p, t)]),
        ],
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
              final lanjut = await popup<bool>(
                context,
                'Impian tercapai',
                '${i.nama} selesai. Dari langkah kecil sampai ke puncak.',
                atas: const GambarPuncak(),
                tombol: const [
                  ('Pilih impian berikutnya', true, GayaTombol.utama),
                  ('Simpan kenangannya', false, GayaTombol.biasa),
                ],
              );
              if (lanjut == null || !context.mounted) return;
              if (!lanjut) return aturFoto(context, p, id);
              final lain = [
                for (final x in p.diri.impian)
                  if (x.id != id && x.status != 'tercapai') x,
              ];
              lain.isEmpty
                  ? await buka(context, FormImpian(p))
                  : await bukaLembar<void>(context, 'Puncak berikutnya', _Berikutnya(p, lain));
            },
          ),
        ],
        const SizedBox(height: 10),
        TombolBesar('Hapus impian', utama: false, tap: () => _hapus(context, i)),
      ];
    });
  }

  Future<void> _hapus(BuildContext context, Impian i) async {
    final ada = p.uang.tabungan(id);
    final ok = await yakin(
      context,
      'Hapus ${i.nama}?',
      [
        'Foto dan tahapannya ikut terhapus. Kebiasaannya tetap ada.',
        if (ada > 0) 'Tabungan ${rupiah(ada)} pindah ke Tabungan umum.',
      ].join(' '),
      'Hapus',
    );
    if (!ok || !context.mounted) return;
    Navigator.pop(context);
    await p.diri.hapusImpian(id);
    await p.muat();
  }
}

/// Memilih impian utama berikutnya, atau membuat yang baru kalau tidak ada.
class _Berikutnya extends StatelessWidget {
  const _Berikutnya(this.p, this.lain);
  final Pengendali p;
  final List<Impian> lain;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Pilihanku<Impian>(
        lain,
        (x) => x.nama,
        aktif: (_) => false,
        tap: (x) async {
          await p.diri.jadikanUtama(x.id);
          if (context.mounted) Navigator.pop(context);
        },
      ),
      const SizedBox(height: 18),
      TombolBesar(
        'Buat impian baru',
        utama: false,
        tap: () {
          final nav = Navigator.of(context)..pop();
          nav.push(MaterialPageRoute<void>(builder: (_) => FormImpian(p)));
        },
      ),
    ],
  );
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
  final _dukung = <int>{};
  final _tahap = <String>{};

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
    for (final k in widget.p.kebiasaan.where((k) => _dukung.contains(k.id)).toList()) {
      await widget.p.simpanKebiasaan(Kebiasaan.dari({...k.baris(), 'id': k.id, 'impian_id': id}));
    }
    for (final t in _tahap) {
      await d.tambahTahapan(id, t);
    }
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
          Isian(_alasan, petunjuk: 'Alasan ini muncul lagi di impianmu', panjang: 200),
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
                    : bulanTahun(_target!),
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
              'Supaya tercapai di ${bulanTahun(_target!)}, perlu ${rupiah(perlu)} sebulan.',
            ),
        ],
        if (_i == null) ...[
          if (widget.p.kebiasaan.any((k) => k.aktif))
            Bagian(
              'Kebiasaan yang mendukung',
              Pilihanku(
                widget.p.kebiasaan.where((k) => k.aktif),
                (k) => k.judul,
                aktif: (k) => _dukung.contains(k.id),
                tap: (k) => setState(
                  () => _dukung.contains(k.id) ? _dukung.remove(k.id) : _dukung.add(k.id!),
                ),
              ),
            ),
          Bagian(
            'Tahapan awal',
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _tahap)
                  Pilihan(t, aktif: true, tap: () => setState(() => _tahap.remove(t))),
                Pilihan(
                  'Tambah tahapan',
                  aktif: false,
                  tap: () => bukaLembar<void>(
                    context,
                    'Tambah tahapan',
                    SatuIsian('Misalnya buat paspor', (s) async => setState(() => _tahap.add(s))),
                  ),
                ),
              ],
            ),
          ),
        ],
        TombolBesar('Simpan impian', tap: _nama.text.trim().isEmpty ? null : _simpan),
      ],
    );
  }
}
