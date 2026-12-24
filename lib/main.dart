import 'package:material_ui/material_ui.dart';

import 'data/alarm_android.dart';
import 'data/basis_data.dart';
import 'layar/awal.dart';
import 'layar/beranda.dart';
import 'layar/kunci.dart';
import 'pengendali.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final p = Pengendali(await BasisData.buka(), AlarmAndroid());
  await p.muat();
  runApp(Aplikasi(p));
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
