import 'package:material_ui/material_ui.dart';

import '../data/alarm_android.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'sholat.dart';
import 'umum.dart';

class LembarIzin extends StatelessWidget {
  const LembarIzin(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: p,
    builder: (_, _) {
      final i = p.izin;
      if (i == null) return const SizedBox();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Supaya alarm tetap bunyi walau HP terkunci dan aplikasinya ditutup.',
            style: isi(15, warna: Warna.teksRedup),
          ),
          const SizedBox(height: 14),
          Kartu([
            _Baris(p, 'notif', 'Notifikasi', 'Menampilkan alarm dan pengingat', i.notif),
            _Baris(p, 'tepat', 'Alarm tepat waktu', 'Bunyi pas di menitnya', i.tepat),
            _Baris(
              p,
              'layar',
              'Tampil di layar terkunci',
              'Tombol alarm langsung kelihatan',
              i.layar,
            ),
            _Baris(
              p,
              'baterai',
              'Baterai tanpa batasan',
              'Tidak ditahan penghemat baterai',
              i.baterai,
            ),
            ..._khusus(i),
          ]),
        ],
      );
    },
  );

  /// Pengaturan merek yang tidak bisa dibaca aplikasi, jadi hanya bisa dibukakan.
  List<Widget> _khusus(Izin i) => [
    if (i.xiaomi) ...[
      _Baris(p, 'autostart', 'Mulai otomatis', 'Khusus Redmi: nyalakan untuk Sobat Setapak', null),
      _Baris(
        p,
        'kunciXiaomi',
        'Izin lainnya',
        'Khusus Redmi: nyalakan "Tampilkan di layar kunci"',
        null,
      ),
    ],
    if (i.samsung)
      _Baris(p, 'detail', 'Baterai Samsung', 'Buka Baterai, lalu pilih "Tidak dibatasi"', null),
  ];
}

class _Baris extends StatelessWidget {
  const _Baris(this.p, this.jenis, this.nama, this.ket, this.sudah);
  final Pengendali p;
  final String jenis, nama, ket;

  /// Null kalau Android tidak memberi tahu keadaannya.
  final bool? sudah;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nama, style: isi(16, tebal: 700)),
              Text(ket, style: isi(14, warna: Warna.teksRedup)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (sudah == true)
          Container(
            constraints: const BoxConstraints(minWidth: 84, minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Warna.hijauTua,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text('Aktif', style: isi(14, tebal: 700, warna: Colors.white)),
          )
        else
          TombolKecil(sudah == false ? 'Izinkan' : 'Buka', () => p.android.bukaIzin(jenis)),
      ],
    ),
  );
}
