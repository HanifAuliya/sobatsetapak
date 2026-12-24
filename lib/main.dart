import 'package:material_ui/material_ui.dart';

import 'data/alarm_android.dart';
import 'data/basis_data.dart';
import 'layar/awal.dart';
import 'layar/beranda.dart';
import 'layar/kunci.dart';
import 'layar/pembuka.dart';
import 'pengendali.dart';
import 'tema.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Mulai());
}

/// Layar muat dulu, lalu aplikasinya begitu data siap.
class Mulai extends StatefulWidget {
  const Mulai({super.key});

  @override
  State<Mulai> createState() => _MulaiState();
}

class _MulaiState extends State<Mulai> {
  Pengendali? _p;

  Future<void> _muat() async {
    // Paling sebentar segini, supaya animasi layar muatnya sempat selesai.
    final sebentar = Future<void>.delayed(const Duration(milliseconds: 2300));
    final p = Pengendali(await BasisData.buka(), AlarmAndroid());
    await p.muat();
    await sebentar;
    if (mounted) setState(() => _p = p);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Warna.dasar,
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: _p == null
          ? MaterialApp(debugShowCheckedModeBanner: false, theme: tema(), home: LayarMuat(_muat))
          : Aplikasi(_p!),
    ),
  );
}

class Aplikasi extends StatelessWidget {
  const Aplikasi(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sobat Setapak',
    debugShowCheckedModeBanner: false,
    theme: tema(),
    builder: (_, anak) => GerbangPin(p, anak!),
    home: ListenableBuilder(
      listenable: p,
      builder: (_, _) => p.pengaturan.containsKey('awal_selesai') ? Beranda(p) : LayarAwal(p),
    ),
  );
}
