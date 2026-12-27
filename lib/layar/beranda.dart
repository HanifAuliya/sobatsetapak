import 'package:material_ui/material_ui.dart';

import '../pengendali.dart';
import '../tema.dart';
import 'diri.dart';
import 'gambar.dart';
import 'haid.dart';
import 'hari_ini.dart';
import 'sampai_besok.dart';
import 'setapak.dart';
import 'sholat.dart';
import 'uang.dart';

class Beranda extends StatefulWidget {
  const Beranda(this.p, {super.key});
  final Pengendali p;

  @override
  State<Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<Beranda> with WidgetsBindingObserver {
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _cekLama());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Izin dan catatan dari tombol alarm bisa berubah selagi aplikasi di belakang.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) widget.p.muat().then((_) => _cekLama());
  }

  void _cekLama() {
    if (mounted && (ModalRoute.isCurrentOf(context) ?? true)) tanyaKelamaan(context, widget.p);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (sudah, _) {
      if (sudah) return;
      _i == 0 ? LayarSampaiBesok.tampilkan(context, widget.p) : setState(() => _i = 0);
    },
    child: _isi(),
  );

  Widget _isi() => Scaffold(
    body: IndexedStack(
      index: _i,
      children: [
        LayarHariIni(widget.p),
        LayarSholat(widget.p),
        LayarUang(widget.p),
        LayarDiri(widget.p),
        LayarSetapak(widget.p),
      ],
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Color(0x0F0F3D33), offset: Offset(0, -8), blurRadius: 24),
          BoxShadow(color: Warna.garis, offset: Offset(0, -1)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [for (final (i, (n, g)) in _menu.indexed) Expanded(child: _tombol(i, n, g))],
          ),
        ),
      ),
    ),
  );

  static const _menu = [
    ('Hari ini', Gambar.matahari),
    ('Sholat', Gambar.masjid),
    ('Uang', Gambar.dompet),
    ('Diri', Gambar.orang),
    ('Setapak', Gambar.gunung),
  ];

  Widget _tombol(int i, String n, Gambar g) {
    final aktif = i == _i;
    final warna = aktif ? Warna.teks : Warna.teksRedup;
    return Semantics(
      selected: aktif,
      button: true,
      child: InkResponse(
        onTap: () => setState(() => _i = i),
        radius: 36,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 56,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: aktif ? Warna.kuning : const Color(0x00FFC845),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Garisan(g, ukuran: 22, warna: warna),
            ),
            const SizedBox(height: 3),
            FittedBox(
              child: Text(
                n,
                style: isi(13, tebal: aktif ? 700 : 600, warna: warna),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
