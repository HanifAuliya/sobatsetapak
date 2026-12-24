import 'package:material_ui/material_ui.dart';

import '../pengendali.dart';
import '../tema.dart';
import 'diri.dart';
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
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Izin dan catatan dari tombol alarm bisa berubah selagi aplikasi di belakang.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) widget.p.muat();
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
    bottomNavigationBar: Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              for (final (i, n) in ['Hari ini', 'Sholat', 'Uang', 'Diri', 'Setapak'].indexed)
                Expanded(
                  child: Semantics(
                    selected: i == _i,
                    child: TextButton(
                      onPressed: () => setState(() => _i = i),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        backgroundColor: i == _i ? Warna.kuning : null,
                        foregroundColor: i == _i ? Warna.teks : Warna.teksRedup,
                      ),
                      child: FittedBox(
                        child: Text(n, style: isi(14, tebal: i == _i ? 700 : 600)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
