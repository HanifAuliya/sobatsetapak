import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';

class LembarAturAlarm extends StatefulWidget {
  const LembarAturAlarm(this.p, {super.key, this.mulai = Waktu.subuh});
  final Pengendali p;
  final Waktu mulai;

  @override
  State<LembarAturAlarm> createState() => _LembarAturAlarmState();
}

class _LembarAturAlarmState extends State<LembarAturAlarm> {
  late Waktu _w = widget.mulai;
  late final Map<Waktu, AturAlarm> _m = {...widget.p.atur};

  AturAlarm get _a => _m[_w]!;
  void _ubah(AturAlarm a) => setState(() => _m[_w] = a);

  Widget _bagian(String j, List<Widget> pilihan) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(j, style: isi(15, tebal: 700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: pilihan),
      ],
    ),
  );

  Future<void> _coba() async {
    final pesan = ScaffoldMessenger.of(context);
    final t = widget.p.sekarang().add(const Duration(seconds: 15));
    await widget.p.android.coba(
      waktu: _w,
      nama: _w.nama(widget.p.hariIni),
      jam: jam(t),
      suara: _a.suara,
      detik: 15,
    );
    if (!mounted) return;
    Navigator.pop(context);
    pesan.showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 8),
        content: Text('Bunyi 15 detik lagi. Kunci HP sekarang untuk mencobanya.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hari = widget.p.hariIni;
    final masuk = widget.p.lokasi == null
        ? null
        : hitungJadwal(hari, widget.p.lokasi!, _m).masuk[_w]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bagian('Waktu', [
          for (final w in Waktu.values)
            Pilihan(w.nama(hari), aktif: w == _w, tap: () => setState(() => _w = w)),
        ]),
        _bagian('Suara', [
          for (final s in Suara.values)
            Pilihan(
              s.nama,
              aktif: s == _a.suara,
              tap: () => _ubah(_a.ubah(suara: s)),
            ),
        ]),
        if (_a.suara == Suara.azan)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: ListenableBuilder(
              listenable: widget.p,
              builder: (_, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Kotak(
                    judul: widget.p.namaAzan ?? 'Azan bawaan',
                    ket: widget.p.namaAzan == null
                        ? 'Subuh memakai azan Subuh. Bisa diganti file dari HP.'
                        : 'Dipakai untuk semua waktu bersuara azan',
                    kanan: TextButton(
                      onPressed: widget.p.pilihAzan,
                      child: Text('Ganti', style: isi(15, tebal: 700)),
                    ),
                  ),
                  if (widget.p.namaAzan != null)
                    TextButton(
                      onPressed: widget.p.azanBawaan,
                      child: Text('Pakai azan bawaan', style: isi(15, tebal: 700)),
                    )
                  else
                    // Lisensi azan Subuh mewajibkan pembuat dan perubahannya disebut.
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Rekaman: Asim Javed (CC0). Subuh: Besim Azemi, Islamic Center Malmö '
                        '(CC BY 3.0, creativecommons.org/licenses/by/3.0), dipotong dan '
                        'volumenya disamakan.',
                        style: isi(13, warna: Warna.teksRedup),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (_a.suara != Suara.mati)
          _bagian('Ingatkan sebelum masuk waktu', [
            for (final n in [0, 5, 10, 15])
              Pilihan(
                n == 0 ? 'Tidak' : '$n menit',
                aktif: _a.awal == n,
                tap: () => _ubah(_a.ubah(awal: n)),
              ),
          ]),
        _bagian('Ingatkan lagi kalau belum dicatat', [
          Pilihan('Tidak', aktif: !_a.ulang, tap: () => _ubah(_a.ubah(ulang: false))),
          Pilihan(
            _w == Waktu.isya ? 'Jam 23.30' : '30 menit sebelum habis',
            aktif: _a.ulang,
            tap: () => _ubah(_a.ubah(ulang: true)),
          ),
        ]),
        _Kotak(
          judul: 'Koreksi menit',
          ket: masuk == null ? 'Samakan dengan masjid terdekat' : 'Hari ini jadi jam ${jam(masuk)}',
          kanan: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Kurangi',
                onPressed: _a.koreksi > -15 ? () => _ubah(_a.ubah(koreksi: _a.koreksi - 1)) : null,
                icon: const Ikon(Bentuk.kurang),
              ),
              SizedBox(
                width: 36,
                child: Text(
                  '${_a.koreksi > 0 ? '+' : ''}${_a.koreksi}',
                  textAlign: TextAlign.center,
                  style: isi(16, tebal: 700),
                ),
              ),
              IconButton(
                tooltip: 'Tambah',
                onPressed: _a.koreksi < 15 ? () => _ubah(_a.ubah(koreksi: _a.koreksi + 1)) : null,
                icon: const Ikon(Bentuk.tambah),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: TombolBesar(
                'Coba bunyikan',
                utama: false,
                tap: _a.suara == Suara.mati ? null : _coba,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TombolBesar(
                'Simpan',
                tap: () async {
                  await widget.p.simpanAtur(_m);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({required this.judul, required this.ket, required this.kanan});
  final String judul, ket;
  final Widget kanan;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: bayangan,
    ),
    padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: isi(16, tebal: 700)),
              Text(ket, style: isi(14, warna: Warna.teksRedup)),
            ],
          ),
        ),
        kanan,
      ],
    ),
  );
}
