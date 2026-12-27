import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/diri.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'alam.dart';
import 'impian.dart';
import 'lembar.dart';
import 'umum.dart';

const _hijauBatang = Color(0xFF3A8A70);

/// Satu baris database paling besar sekitar 2 MB, dan fotonya membengkak sepertiga saat disimpan.
const _batasFoto = 1200000;

Future<void> aturFoto(BuildContext context, Pengendali p, int impian) async {
  Future<void> ambil(BuildContext c, ImageSource s) async {
    Navigator.pop(c);
    try {
      final f = await ImagePicker().pickImage(
        source: s,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 80,
      );
      if (f == null) return;
      final isi = await f.readAsBytes();
      if (isi.length > _batasFoto) {
        if (context.mounted) pesan(context, 'Fotonya terlalu besar. Coba foto lain.');
        return;
      }
      await p.diri.simpanFoto(impian, isi);
    } catch (_) {
      if (context.mounted) pesan(context, 'Fotonya belum bisa dibuka. Coba foto lain.');
    }
  }

  await bukaLembar<void>(
    context,
    'Foto impian',
    Builder(
      builder: (c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TombolBesar('Pilih dari galeri', tap: () => ambil(c, ImageSource.gallery)),
          const SizedBox(height: 8),
          TombolBesar('Foto sekarang', utama: false, tap: () => ambil(c, ImageSource.camera)),
          if (p.diri.foto.containsKey(impian)) ...[
            const SizedBox(height: 8),
            TombolBesar(
              'Hapus foto',
              utama: false,
              tap: () async {
                Navigator.pop(c);
                await p.diri.simpanFoto(impian, null);
              },
            ),
          ],
          const Keterangan('Fotonya disimpan di HP ini dan ikut di file cadangan.'),
        ],
      ),
    ),
  );
}

class _Foto extends StatelessWidget {
  const _Foto(this.p, this.id);
  final Pengendali p;
  final int id;

  @override
  Widget build(BuildContext context) => Image.memory(
    p.diri.foto[id]!,
    fit: BoxFit.cover,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const ColoredBox(color: Warna.hijau),
  );
}

/// Foto besar di halaman satu impian.
class FotoImpian extends StatelessWidget {
  const FotoImpian(this.p, this.i, {super.key});
  final Pengendali p;
  final Impian i;

  @override
  Widget build(BuildContext context) {
    final ada = p.diri.foto.containsKey(i.id);
    return Semantics(
      button: true,
      label: ada ? 'Ganti foto ${i.nama}' : 'Tambah foto ${i.nama}',
      child: Material(
        color: Warna.hijauMuda,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: ada ? 220 : 190,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ada) _Foto(p, i.id),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => aturFoto(context, p, i.id),
                  child: ada
                      ? const Align(
                          alignment: Alignment.bottomRight,
                          child: Padding(padding: EdgeInsets.all(12), child: _Kamera()),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_a_photo_outlined, size: 32, color: Warna.teks),
                            const SizedBox(height: 8),
                            Text('Tambah foto impianmu', style: isi(16, tebal: 700)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Kamera extends StatelessWidget {
  const _Kamera();

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: const BoxDecoration(color: Color(0xCCFFFFFF), shape: BoxShape.circle),
    child: const Icon(Icons.photo_camera_outlined, size: 22, color: Warna.teks),
  );
}

/// Kartu besar untuk impian utama: fotonya, atau bukit dengan bendera kalau belum ada foto.
class KartuImpian extends StatelessWidget {
  const KartuImpian(this.p, this.i, {super.key});
  final Pengendali p;
  final Impian i;

  @override
  Widget build(BuildContext context) {
    final ada = p.diri.foto.containsKey(i.id);
    return Material(
      color: Warna.hijauTua,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: ada ? _Foto(p, i.id) : const CustomPaint(painter: Pemandangan(Langit.sore)),
          ),
          if (ada)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xB30A2A23), Color(0x4D0A2A23), Color(0xE60A2A23)],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
            ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => buka(context, LayarSatuImpian(p, i.id)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 52),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            i.nama,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: judul(34, tebal: 800, warna: Colors.white),
                          ),
                          Text(
                            i.target == null
                                ? 'Impian utamamu'
                                : 'Impian utama, target ${bulanTahun(i.target!)}',
                            style: isi(15, warna: KartuHijau.redup),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 66),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ringkasImpian(p, i),
                            style: isi(15, tebal: 700, warna: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: IconButton(
              tooltip: ada ? 'Ganti foto' : 'Tambah foto',
              onPressed: () => aturFoto(context, p, i.id),
              icon: const _Kamera(),
            ),
          ),
        ],
      ),
    );
  }
}

class KartuImpianKecil extends StatelessWidget {
  const KartuImpianKecil(this.p, this.i, {super.key});
  final Pengendali p;
  final Impian i;

  String get _ket {
    final bulan = kunciBulan(p.hariIni);
    final k = p.kebiasaan.where((k) => k.impian == i.id && k.aktif).firstOrNull;
    final hari = k == null
        ? 0
        : p.semuaHasil.entries
              .where((e) => e.key.startsWith(bulan) && e.value.containsKey(k.id))
              .length;
    final lanjut = p.diri.tahapanDari(i.id).where((t) => !t.selesai).firstOrNull;
    return [
      if (k != null) '${k.nama} $hari hari bulan ini.',
      if (lanjut != null) 'Berikutnya: ${kecil(lanjut.nama)}.',
      if (i.biaya == 0) 'Tidak perlu tabungan.',
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => buka(context, LayarSatuImpian(p, i.id)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            if (p.diri.foto.containsKey(i.id)) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox.square(dimension: 72, child: _Foto(p, i.id)),
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(i.nama, maxLines: 2, overflow: TextOverflow.ellipsis, style: judul(22)),
                      if (i.biaya > 0) Text(ringkasImpian(p, i), style: isi(15, tebal: 700)),
                    ],
                  ),
                  if (i.biaya > 0) ...[
                    const SizedBox(height: 10),
                    Batang(p.uang.tabungan(i.id) / i.biaya, _hijauBatang),
                  ],
                  if (_ket.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Text(_ket, style: isi(15, warna: Warna.teksRedup)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Bukit dengan bendera di puncaknya.
class Puncak extends CustomPainter {
  const Puncak();

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 350, s.height / 196);
    c
      ..drawPath(
        Path()
          ..moveTo(0, 196)
          ..cubicTo(110, 184, 190, 112, 280, 108)
          ..cubicTo(312, 108, 332, 124, 350, 136)
          ..lineTo(350, 196)
          ..close(),
        Paint()..color = Warna.hijau,
      )
      ..drawRect(const Rect.fromLTWH(278.5, 74, 3, 36), Paint()..color = Colors.white)
      ..drawPath(
        Path()
          ..moveTo(281, 74)
          ..lineTo(306, 82)
          ..lineTo(281, 91)
          ..close(),
        Paint()..color = Warna.kuning,
      );
  }

  @override
  bool shouldRepaint(Puncak l) => false;
}
