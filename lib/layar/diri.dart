import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'curah.dart';
import 'kebiasaan.dart';
import 'latihan.dart';
import 'sholat.dart';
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
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text('Diri', style: judul(28)),
            const SizedBox(height: 18),
            Kartu([
              BarisMenu(
                'Workout',
                p.diri.gerakanAktif.isEmpty
                    ? 'Pilih gerakan pertama'
                    : p.diri.sudahLatihan(p.hariIni)
                    ? 'Beres hari ini'
                    : p.diri.jadwalLatihan(p.hariIni)
                    ? 'Jadwalnya hari ini'
                    : 'Hari ini istirahat',
                () => buka(context, LayarLatihan(p)),
              ),
              BarisMenu(
                'Curah pikiran',
                p.diri.curah.containsKey(kunciTanggal(p.hariIni))
                    ? 'Sudah menulis hari ini'
                    : 'Satu kalimat juga cukup',
                () => buka(context, LayarCurah(p)),
              ),
            ]),
            const SubJudul('Kebiasaanku'),
            Kartu([
              for (final k in aktif) _baris(context, k),
              BarisMenu(
                'Buat kebiasaan baru',
                'Belajar, mengaji, tidur awal',
                () => bukaFormKebiasaan(context, p),
              ),
            ]),
            if (jeda.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('Berhenti dulu', style: isi(17, tebal: 700)),
              const SizedBox(height: 10),
              Kartu([for (final k in jeda) _baris(context, k)]),
            ],
          ],
        );
      },
    ),
  );

  Widget _baris(BuildContext context, Kebiasaan k) => BarisMenu(
    k.judul,
    '${k.ringkasHari}, ${k.kapan.toLowerCase()}',
    () => bukaKebiasaan(context, p, k.id!),
  );
}
