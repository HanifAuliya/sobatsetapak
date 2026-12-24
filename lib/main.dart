import 'package:material_ui/material_ui.dart';

import 'data/alarm_android.dart';
import 'data/basis_data.dart';
import 'layar/sholat.dart';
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
    home: LayarSholat(p),
  );
}
