import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'curah.dart';
import 'foto_impian.dart';
import 'gambar.dart';
import 'impian.dart';
import 'kebiasaan.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'tabungan.dart';
import 'umum.dart';

class LayarDiri extends StatelessWidget {
  const LayarDiri(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final aktif = p.kebiasaan.where((k) => k.aktif).toList();
        final jeda = p.kebiasaan.where((k) => !k.aktif).toList();
        final utama = p.diri.utama;
        final bulan = kunciBulan(p.hariIni);
        final tulisan = p.diri.curah.keys.where((t) => t.startsWith(bulan)).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text('Diri', style: judul(28)),
            const SizedBox(height: 14),
            KartuLatihan(p, pilih: () => buka(context, LayarLatihan(p))),
            const SizedBox(height: 12),
            _curah(context),
            const SubJudul('Kebiasaanku'),
            Kartu([
              for (final k in aktif) _baris(context, k, bulan),
              BarisMenu(
                'Buat kebiasaan baru',
                'Belajar, mengaji, tidur awal',
                () => bukaFormKebiasaan(context, p),
                lambang: const (Gambar.tambah, Warna.ubinAbu),
              ),
            ]),
            const SizedBox(height: 14),
            Kartu([
              BarisMenu(
                'Perkembangan badan',
                'Rekor dan kalender latihan',
                () => buka(context, LayarBadan(p)),
                lambang: const (Gambar.barbel, Warna.ubinOranye),
              ),
              BarisMenu(
                'Tulisanku',
                tulisan == 0 ? 'Belum ada bulan ini' : '$tulisan malam bulan ini',
                () => buka(context, LayarCurah(p)),
                lambang: const (Gambar.pena, Warna.ubinKuning),
              ),
            ]),
            const SubJudul('Impian utama'),
            if (utama == null)
              _Ajakan(
                'Mau jadi apa?',
                'Tulis satu impian, misalnya umrah. Fotonya bisa kamu pasang di sini.',
                'Tulis impian',
                () => buka(context, FormImpian(p)),
              )
            else ...[
              KartuImpian(p, utama),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TombolBesar(
                      'Isi tabungan',
                      tap: () => bukaLembar<void>(
                        context,
                        'Setor ke ${utama.nama}',
                        PindahUang.setor(p, utama.id),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TombolBesar(
                      'Semua impian',
                      utama: false,
                      tap: () => buka(context, LayarImpian(p)),
                    ),
                  ),
                ],
              ),
            ],
            if (jeda.isNotEmpty) ...[
              const SubJudul('Berhenti dulu'),
              Kartu([for (final k in jeda) _baris(context, k, bulan)]),
            ],
          ],
        );
      },
    ),
  );

  Widget _curah(BuildContext context) {
    final c = p.diri.curah[kunciTanggal(p.hariIni)];
    return Material(
      color: c == null ? Warna.kuning : latarSuasana[c.suasana],
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => buka(context, TulisCurah(p)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Curah pikiran', style: isi(15, tebal: 600))),
                  if (c != null) Wajah(c.suasana),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                c == null
                    ? pertanyaanCurah.first
                    : c.isi.isEmpty
                    ? 'Hari ini terasa ${namaSuasana[c.suasana].toLowerCase()}'
                    : c.isi,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: judul(c == null ? 26 : 20),
              ),
              const SizedBox(height: 12),
              Text(c == null ? 'Tulis sebentar' : 'Lanjutkan tulisan', style: isi(15, tebal: 700)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _baris(BuildContext context, Kebiasaan k, String bulan) {
    final n = p.semuaHasil.entries
        .where((e) => e.key.startsWith(bulan) && e.value.containsKey(k.id))
        .length;
    final untuk = p.diri.impian.where((i) => i.id == k.impian).firstOrNull;
    return BarisMenu(
      k.nama,
      [
        if (k.takaran.isNotEmpty) k.takaran,
        untuk == null ? kecil(k.kapan) : 'untuk ${untuk.nama}',
      ].join(', '),
      () => bukaKebiasaan(context, p, k.id!),
      kanan: n == 0 ? '' : '$n hari',
      lambang: k.belajar
          ? const (Gambar.buku, Warna.ubinHijau)
          : const (Gambar.bulan, Warna.ubinKuning),
    );
  }
}

class _Ajakan extends StatelessWidget {
  const _Ajakan(this.judulnya, this.ket, this.label, this.tap);
  final String judulnya, ket, label;
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => Kotak(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(judulnya, style: judul(26)),
        const SizedBox(height: 4),
        Text(ket, style: isi(15)),
        const SizedBox(height: 14),
        TombolBesar(label, tap: tap),
      ],
    ),
    warna: Warna.hijauMuda,
  );
}
