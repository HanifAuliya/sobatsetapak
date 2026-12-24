import 'package:material_ui/material_ui.dart';

import 'data/alarm_android.dart';
import 'data/basis_data.dart';
import 'layar/panggung.dart';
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
          : Panggung(_p!),
    ),
  );
}
