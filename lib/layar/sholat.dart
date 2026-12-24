import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/basis_data.dart';
import '../data/jadwal.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'atur_alarm.dart';
import 'izin.dart';
import 'lembar.dart';
import 'lokasi.dart';

const _namaHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _warnaStatus = {
  Status.awal: Warna.kuning,
  Status.dalam: Warna.hijauMuda,
  Status.qadha: Warna.oranye,
};

class LayarSholat extends StatefulWidget {
  const LayarSholat(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarSholat> createState() => _LayarSholatState();
}

class _LayarSholatState extends State<LayarSholat> with WidgetsBindingObserver {
  Waktu? _buka;
  Timer? _detak;

  Pengendali get p => widget.p;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _detak = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _detak?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Izin dan catatan dari tombol alarm bisa berubah selagi aplikasi di belakang.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) p.muat();
  }

  void _atur([Waktu w = Waktu.subuh]) =>
      bukaLembar<void>(context, 'Atur alarm', LembarAturAlarm(p, mulai: w));
  void _lokasi() => bukaLembar<void>(context, 'Lokasi', PilihLokasi(p));
  void _izin() => bukaLembar<void>(context, 'Izin alarm', LembarIzin(p));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: p,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(
              children: [
                Expanded(child: Text('Sholat', style: judul(28))),
                TextButton(
                  onPressed: _atur,
                  child: Text('Atur alarm', style: isi(15, tebal: 700)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (p.lokasi == null)
              _Sambutan(_lokasi)
            else ...[
              if (p.izin?.lengkap == false) ...[_PeringatanIzin(_izin), const SizedBox(height: 12)],
              _Berikutnya(p),
              const SizedBox(height: 18),
              Text('Sholat wajib', style: isi(17, tebal: 700)),
              const SizedBox(height: 10),
              _minggu(),
              const SizedBox(height: 10),
              _wajib(),
              const SizedBox(height: 18),
              Text('Sholat sunnah', style: isi(17, tebal: 700)),
              const SizedBox(height: 10),
              _sunnah(),
              const SizedBox(height: 18),
              _menu(),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _minggu() => Row(
    children: [
      for (var i = 6; i >= 0; i--) ...[
        Expanded(child: _hari(tambahHari(p.hariIni, -i))),
        if (i > 0) const SizedBox(width: 6),
      ],
    ],
  );

  Widget _hari(DateTime h) {
    final aktif = h == p.dipilih;
    final tgl = kunciTanggal(h);
    return Semantics(
      selected: aktif,
      button: true,
      child: Material(
        color: aktif ? Warna.hijauTua : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() => _buka = null);
            p.pilihHari(h);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Column(
              children: [
                Text(
                  _namaHari[h.weekday - 1],
                  style: isi(13, tebal: 600, warna: aktif ? Colors.white : Warna.teks),
                ),
                Text(
                  '${h.day}',
                  style: isi(17, tebal: 700, warna: aktif ? Colors.white : Warna.teks),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final w in Waktu.values)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              _warnaStatus[p.catatan['$tgl/${w.index}']] ??
                              (aktif ? const Color(0xFF3A8A70) : Warna.garis),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _wajib() {
    final j = p.jadwal(p.dipilih)!;
    final tgl = kunciTanggal(p.dipilih);
    return _Kartu([
      for (final w in Waktu.values) _barisWajib(w, j.masuk[w]!, p.catatan['$tgl/${w.index}']),
    ]);
  }

  Widget _barisWajib(Waktu w, DateTime masuk, Status? s) {
    final nanti = masuk.isAfter(p.sekarang());
    final nama = w.nama(p.dipilih);
    final suara = p.atur[w]!.suara;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama, style: isi(16, tebal: 700)),
                    Text(jam(masuk), style: isi(14, warna: Warna.teksRedup)),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _atur(w),
                style: TextButton.styleFrom(
                  foregroundColor: Warna.teksRedup,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: Icon(
                  suara == Suara.mati ? Icons.notifications_off_outlined : Icons.notifications_none,
                  size: 18,
                ),
                label: Text(suara == Suara.nada ? 'Nada' : suara.nama, style: isi(14, tebal: 600)),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 112,
                height: 44,
                child: FilledButton(
                  onPressed: nanti ? null : () => setState(() => _buka = _buka == w ? null : w),
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: _warnaStatus[s] ?? Warna.hijauTua,
                    foregroundColor: s == null ? Colors.white : Warna.teks,
                    disabledBackgroundColor: Warna.dasar,
                    disabledForegroundColor: Warna.teksRedup,
                  ),
                  child: Text(s?.nama ?? (nanti ? 'Nanti' : 'Catat'), style: isi(14, tebal: 700)),
                ),
              ),
            ],
          ),
        ),
        if (_buka == w && !nanti)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                for (final o in Status.values) ...[
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        setState(() => _buka = null);
                        p.catat(w, s == o ? null : o);
                      },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        backgroundColor: s == o ? _warnaStatus[o] : Warna.dasar,
                        foregroundColor: Warna.teks,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(o.nama, textAlign: TextAlign.center, style: isi(14, tebal: 700)),
                    ),
                  ),
                  if (o != Status.qadha) const SizedBox(width: 6),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _sunnah() => Row(
    children: [
      for (final (i, s) in p.sunnah.indexed) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            button: true,
            selected: p.sunnahHariIni.contains(s.id),
            child: Material(
              color: p.sunnahHariIni.contains(s.id) ? Warna.kuning : Colors.white,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => p.catatSunnah(s.id),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check,
                        size: 20,
                        color: Warna.teks.withValues(
                          alpha: p.sunnahHariIni.contains(s.id) ? 1 : 0.25,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(s.nama, style: isi(16, tebal: 700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _menu() => _Kartu([
    _barisMenu('Lokasi', p.lokasi!.nama, _lokasi),
    _barisMenu(
      'Izin alarm',
      p.izin?.lengkap == true ? 'Semua izin utama sudah aktif' : 'Ada yang belum aktif',
      _izin,
    ),
  ]);

  Widget _barisMenu(String nama, String ket, VoidCallback tap) => InkWell(
    onTap: tap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: isi(16, tebal: 700)),
                Text(ket, style: isi(14, warna: Warna.teksRedup)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Warna.teksRedup),
        ],
      ),
    ),
  );
}

class _Kartu extends StatelessWidget {
  const _Kartu(this.baris);
  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (final (i, b) in baris.indexed) ...[
            if (i > 0) const Divider(height: 1, color: Warna.garis),
            b,
          ],
        ],
      ),
    ),
  );
}

class _Sambutan extends StatelessWidget {
  const _Sambutan(this.tap);
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: Warna.hijauTua, borderRadius: BorderRadius.circular(28)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mulai dari lokasimu', style: judul(26, warna: Colors.white)),
        const SizedBox(height: 8),
        Text(
          'Jadwal dan alarm sholat dihitung dari tempatmu berada.',
          style: isi(16, warna: const Color(0xFFCFE3DA)),
        ),
        const SizedBox(height: 18),
        TombolBesar('Pilih lokasi', tap: tap),
      ],
    ),
  );
}

class _PeringatanIzin extends StatelessWidget {
  const _PeringatanIzin(this.tap);
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.kuning,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Alarm belum siap', style: isi(16, tebal: 700)),
                  Text('Ada izin HP yang belum dinyalakan', style: isi(14)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Warna.teks),
          ],
        ),
      ),
    ),
  );
}

class _Berikutnya extends StatelessWidget {
  const _Berikutnya(this.p);
  final Pengendali p;

  @override
  Widget build(BuildContext context) {
    final (w, t) = p.berikutnya!;
    final menit = (t.difference(p.sekarang()).inSeconds / 60).ceil();
    final sisa = [
      if (menit >= 60) '${menit ~/ 60} jam',
      if (menit % 60 > 0) '${menit % 60} menit',
    ].join(' ');
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: Warna.hijauTua, borderRadius: BorderRadius.circular(28)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$sisa lagi', style: isi(15, warna: const Color(0xFFCFE3DA))),
                      Text(w.nama(t), style: judul(36, warna: Colors.white, tebal: 800)),
                    ],
                  ),
                ),
                Text(jam(t), style: judul(36, warna: Warna.kuning, tebal: 800)),
              ],
            ),
          ),
          SizedBox(
            height: 136,
            width: double.infinity,
            child: CustomPaint(painter: _Matahari(p.jadwal(p.hariIni)!, p.sekarang())),
          ),
        ],
      ),
    );
  }
}

/// Lengkung perjalanan hari dari Subuh sampai Isya, dengan posisi sekarang.
class _Matahari extends CustomPainter {
  _Matahari(this.j, this.kini);
  final JadwalHari j;
  final DateTime kini;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 350, s.height / 136);
    const a = Offset(30, 110), k = Offset(175, -50), b = Offset(320, 110);
    Offset titik(double t) => a * ((1 - t) * (1 - t)) + k * (2 * t * (1 - t)) + b * (t * t);
    final mulai = j.masuk[Waktu.subuh]!, akhir = j.masuk[Waktu.isya]!;
    double posisi(DateTime t) =>
        (t.difference(mulai).inSeconds / akhir.difference(mulai).inSeconds).clamp(0, 1);

    Path jalur(double sampai) {
      final p = Path()..moveTo(a.dx, a.dy);
      for (var i = 1; i <= 60; i++) {
        final o = titik(sampai * i / 60);
        p.lineTo(o.dx, o.dy);
      }
      return p;
    }

    final garis = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawPath(jalur(1), garis..color = const Color(0xFF3A8A70));
    final t = posisi(kini);
    if (t > 0) c.drawPath(jalur(t), garis..color = Warna.kuning);
    for (final m in j.masuk.values) {
      c.drawCircle(
        titik(posisi(m)),
        5,
        Paint()..color = m.isAfter(kini) ? Colors.white : Warna.kuning,
      );
    }
    c.drawCircle(titik(t), 15, Paint()..color = Warna.hijauTua);
    c.drawCircle(titik(t), 11, Paint()..color = Warna.kuning);
  }

  @override
  bool shouldRepaint(_Matahari l) => l.kini != kini || l.j != j;
}
