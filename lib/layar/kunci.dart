import 'package:material_ui/material_ui.dart';

import '../data/cadangan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'logo.dart';

/// Menutup seluruh aplikasi dengan PIN, termasuk layar yang sedang terbuka.
class GerbangPin extends StatefulWidget {
  const GerbangPin(this.p, this.anak, {super.key});
  final Pengendali p;
  final Widget anak;

  @override
  State<GerbangPin> createState() => _GerbangPinState();
}

class _GerbangPinState extends State<GerbangPin> with WidgetsBindingObserver {
  late bool _terkunci = widget.p.pengaturan.containsKey('pin');
  DateTime? _pergi;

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

  // Diberi waktu dua menit, supaya memotret nota atau memilih berkas tidak minta PIN lagi.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) _pergi = DateTime.now();
    if (s == AppLifecycleState.resumed && _pergi != null) {
      final lama = DateTime.now().difference(_pergi!);
      _pergi = null;
      if (lama.inMinutes >= 2 && widget.p.pengaturan.containsKey('pin')) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _terkunci = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ExcludeSemantics(
        excluding: _terkunci,
        child: ExcludeFocus(excluding: _terkunci, child: widget.anak),
      ),
      if (_terkunci)
        Positioned.fill(child: _Masuk(widget.p, () => setState(() => _terkunci = false))),
    ],
  );
}

class _Masuk extends StatefulWidget {
  const _Masuk(this.p, this.buka);
  final Pengendali p;
  final VoidCallback buka;

  @override
  State<_Masuk> createState() => _MasukState();
}

class _MasukState extends State<_Masuk> {
  String _pesan = 'Masukkan 4 angka PIN';
  int _salah = 0, _ulang = 0;
  DateTime? _tunggu;
  bool _hp = false;

  @override
  void initState() {
    super.initState();
    widget.p.android.kunciHp(cek: true).then((x) {
      if (mounted) setState(() => _hp = x);
    });
  }

  Future<void> _coba(String pin) async {
    if (_tunggu != null && DateTime.now().isBefore(_tunggu!)) {
      return setState(() {
        _pesan = 'Terlalu banyak salah. Tunggu setengah menit.';
        _ulang++;
      });
    }
    if (await pinCocok(pin, widget.p.pengaturan['pin']!)) return widget.buka();
    _salah++;
    if (_salah % 5 == 0) _tunggu = DateTime.now().add(const Duration(seconds: 30));
    if (mounted) {
      setState(() {
        _pesan = 'PIN-nya belum pas. Coba lagi.';
        _ulang++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.p.nama ?? '';
    return PapanPin(
      key: ValueKey(_ulang),
      judulnya: n.isEmpty ? 'Halo lagi' : 'Halo lagi, $n',
      ket: _pesan,
      lengkap: _coba,
      tambahan: _hp ? 'Sidik jari' : null,
      tapTambahan: () async {
        if (await widget.p.android.kunciHp()) widget.buka();
      },
    );
  }
}

class PapanPin extends StatefulWidget {
  const PapanPin({
    super.key,
    required this.judulnya,
    required this.ket,
    required this.lengkap,
    this.tambahan,
    this.tapTambahan,
  });
  final String judulnya, ket;
  final ValueChanged<String> lengkap;

  /// Tombol di kiri bawah.
  final String? tambahan;
  final VoidCallback? tapTambahan;

  @override
  State<PapanPin> createState() => _PapanPinState();
}

class _PapanPinState extends State<PapanPin> {
  String _pin = '';

  void _tekan(String k) {
    if (k == 'Hapus') {
      if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
      return;
    }
    if (_pin.length == 4) return;
    setState(() => _pin += k);
    if (_pin.length == 4) widget.lengkap(_pin);
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.dasar,
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Warna.hijau,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const LogoJejak(72),
              ),
              const SizedBox(height: 18),
              Text(widget.judulnya, textAlign: TextAlign.center, style: judul(28)),
              const SizedBox(height: 8),
              Text(widget.ket, textAlign: TextAlign.center, style: isi(16)),
              const SizedBox(height: 24),
              Semantics(
                label: '${_pin.length} dari 4 angka',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 4; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        child: Tapak(i < _pin.length ? Warna.kuning : const Color(0xFFC3D3C9)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: [
                    for (var i = 1; i <= 9; i++) _tombol('$i', () => _tekan('$i')),
                    widget.tambahan == null
                        ? const SizedBox()
                        : _tombol(widget.tambahan!, widget.tapTambahan!),
                    _tombol('0', () => _tekan('0')),
                    _tombol('Hapus', () => _tekan('Hapus')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _tombol(String k, VoidCallback tap) => TextButton(
    onPressed: tap,
    style: TextButton.styleFrom(
      padding: EdgeInsets.zero,
      backgroundColor: k.length == 1 ? Colors.white : null,
      foregroundColor: Warna.teks,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    child: Text(k, style: k.length == 1 ? judul(26) : isi(15, tebal: 700)),
  );
}

/// Membuat PIN baru, diketik dua kali.
class BuatPin extends StatefulWidget {
  const BuatPin(this.p, {super.key});
  final Pengendali p;

  @override
  State<BuatPin> createState() => _BuatPinState();
}

class _BuatPinState extends State<BuatPin> {
  String? _pertama;
  bool _beda = false;
  int _ulang = 0;

  Future<void> _lengkap(String pin) async {
    if (_pertama == null || _pertama != pin) {
      return setState(() {
        _beda = _pertama != null;
        _pertama = _pertama == null ? pin : null;
        _ulang++;
      });
    }
    final nav = Navigator.of(context);
    await widget.p.simpanPengaturan('pin', await hasilPin(pin));
    nav.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: PapanPin(
      key: ValueKey(_ulang),
      judulnya: _pertama == null ? 'Buat PIN' : 'Ulangi PIN-nya',
      ket: _beda
          ? 'Tadi tidak sama. Mulai lagi dari awal.'
          : 'Kalau lupa, aplikasi masih bisa dibuka dengan kunci layar HP.',
      lengkap: _lengkap,
      tambahan: 'Batal',
      tapTambahan: () => Navigator.pop(context),
    ),
  );
}
