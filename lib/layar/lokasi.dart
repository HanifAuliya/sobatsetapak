import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';

const kota = [
  Lokasi('Ambon', -3.6954, 128.1814),
  Lokasi('Balikpapan', -1.2379, 116.8529),
  Lokasi('Banda Aceh', 5.5483, 95.3238),
  Lokasi('Bandar Lampung', -5.3971, 105.2668),
  Lokasi('Bandung', -6.9175, 107.6191),
  Lokasi('Banjarbaru', -3.4400, 114.8300),
  Lokasi('Banjarmasin', -3.3186, 114.5944),
  Lokasi('Denpasar', -8.6705, 115.2126),
  Lokasi('Jakarta', -6.2088, 106.8456),
  Lokasi('Jayapura', -2.5337, 140.7181),
  Lokasi('Kendari', -3.9985, 122.5130),
  Lokasi('Kupang', -10.1772, 123.6070),
  Lokasi('Makassar', -5.1477, 119.4327),
  Lokasi('Malang', -7.9666, 112.6326),
  Lokasi('Manado', 1.4748, 124.8421),
  Lokasi('Mataram', -8.5833, 116.1167),
  Lokasi('Medan', 3.5952, 98.6722),
  Lokasi('Padang', -0.9471, 100.4172),
  Lokasi('Palangka Raya', -2.2161, 113.9135),
  Lokasi('Palembang', -2.9761, 104.7754),
  Lokasi('Palu', -0.8917, 119.8707),
  Lokasi('Pekanbaru', 0.5071, 101.4478),
  Lokasi('Pontianak', -0.0263, 109.3425),
  Lokasi('Samarinda', -0.5022, 117.1536),
  Lokasi('Semarang', -6.9667, 110.4167),
  Lokasi('Surabaya', -7.2575, 112.7521),
  Lokasi('Yogyakarta', -7.7956, 110.3695),
];

class PilihLokasi extends StatefulWidget {
  const PilihLokasi(this.p, {super.key});
  final Pengendali p;

  @override
  State<PilihLokasi> createState() => _PilihLokasiState();
}

class _PilihLokasiState extends State<PilihLokasi> {
  bool _cari = false;
  String? _galat;

  Future<void> _pakaiHp() async {
    setState(() {
      _cari = true;
      _galat = null;
    });
    String? galat;
    try {
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) izin = await Geolocator.requestPermission();
      if (izin == LocationPermission.denied || izin == LocationPermission.deniedForever) {
        galat = 'Izin lokasi belum diberikan. Pilih kota di bawah juga bisa.';
      } else if (!await Geolocator.isLocationServiceEnabled()) {
        galat = 'Lokasi HP sedang mati. Nyalakan dulu, atau pilih kota di bawah.';
      } else {
        final x = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 20),
          ),
        );
        await widget.p.simpanLokasi(Lokasi('Lokasi HP', x.latitude, x.longitude));
        if (mounted) Navigator.pop(context);
        return;
      }
    } catch (_) {
      galat = 'Lokasi belum ketemu. Coba lagi, atau pilih kota di bawah.';
    }
    if (mounted) {
      setState(() {
        _cari = false;
        _galat = galat;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Dipakai untuk menghitung jadwal sholat. Lokasimu hanya disimpan di HP ini.',
        style: isi(15, warna: Warna.teksRedup),
      ),
      const SizedBox(height: 14),
      TombolBesar(_cari ? 'Mencari lokasi...' : 'Pakai lokasi HP', tap: _cari ? null : _pakaiHp),
      if (_galat != null) ...[
        const SizedBox(height: 10),
        Text(_galat!, style: isi(15, tebal: 600)),
      ],
      const SizedBox(height: 18),
      Text('Atau pilih kota', style: isi(15, tebal: 700)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in kota)
            Pilihan(
              k.nama,
              aktif: widget.p.lokasi?.nama == k.nama,
              tap: () async {
                await widget.p.simpanLokasi(k);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
    ],
  );
}
