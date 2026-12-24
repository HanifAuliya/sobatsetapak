import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart' show inMemoryDatabasePath;

import '../data/basis_data.dart';
import '../data/contoh.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'awal.dart';
import 'beranda.dart';
import 'kunci.dart';

/// Pintu masuk dan keluar data contoh, dibaca dari layar mana pun.
class ModeContoh extends InheritedWidget {
  const ModeContoh({
    super.key,
    required this.aktif,
    required this.buka,
    required this.tutup,
    required super.child,
  });
  final bool aktif;
  final Future<void> Function() buka;
  final VoidCallback tutup;

  static ModeContoh dari(BuildContext c) => c.dependOnInheritedWidgetOfExactType<ModeContoh>()!;

  @override
  bool updateShouldNotify(ModeContoh l) => l.aktif != aktif;
}

/// Menampilkan aplikasi dengan data asli, atau dengan data contoh yang hanya ada di memori.
/// Data asli tidak pernah disentuh selama data contohnya tampil.
class Panggung extends StatefulWidget {
  const Panggung(this.p, {super.key, this.dbContoh});
  final Pengendali p;
  final Future<BasisData> Function()? dbContoh;

  @override
  State<Panggung> createState() => _PanggungState();
}

class _PanggungState extends State<Panggung> {
  Pengendali? _contoh;

  Future<void> _buka() async {
    if (_contoh != null) return;
    final db = await (widget.dbContoh ?? () => BasisData.buka(lokasi: inMemoryDatabasePath))();
    await isiContoh(db, widget.p.sekarang(), widget.p.lokasi);
    final c = Pengendali(db, AlarmContoh(), jamSekarang: widget.p.sekarang);
    await c.muat();
    if (mounted) setState(() => _contoh = c);
  }

  void _tutup() {
    final c = _contoh;
    if (c == null) return;
    setState(() => _contoh = null);
    widget.p.muat();
    // Layar lamanya masih memudar sebentar, jadi databasenya ditutup setelah itu.
    Future<void>.delayed(const Duration(seconds: 2), c.db.tutup);
  }

  @override
  Widget build(BuildContext context) => ModeContoh(
    aktif: _contoh != null,
    buka: _buka,
    tutup: _tutup,
    child: Aplikasi(_contoh ?? widget.p, key: ValueKey(_contoh != null), contoh: _contoh != null),
  );
}

class Aplikasi extends StatelessWidget {
  const Aplikasi(this.p, {super.key, this.contoh = false});
  final Pengendali p;
  final bool contoh;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Sobat Setapak',
    debugShowCheckedModeBanner: false,
    theme: tema(),
    builder: (c, anak) => contoh ? _denganPita(c, anak!) : GerbangPin(p, anak!),
    home: ListenableBuilder(
      listenable: p,
      builder: (_, _) => p.pengaturan.containsKey('awal_selesai') ? Beranda(p) : LayarAwal(p),
    ),
  );

  Widget _denganPita(BuildContext context, Widget anak) => Column(
    children: [
      Material(
        color: Warna.oranye,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 8),
            child: Row(
              children: [
                Expanded(child: Text('Ini data contoh', style: isi(15, tebal: 700))),
                TextButton(
                  onPressed: ModeContoh.dari(context).tutup,
                  child: Text('Kembali ke dataku', style: isi(15, tebal: 700)),
                ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: MediaQuery.removePadding(context: context, removeTop: true, child: anak),
      ),
    ],
  );
}
