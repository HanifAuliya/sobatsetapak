import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/basis_data.dart';
import '../data/jadwal.dart';
import '../data/kebiasaan.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'atur_alarm.dart';
import 'gambar.dart';
import 'haid.dart';
import 'izin.dart';
import 'lembar.dart';
import 'lokasi.dart';
import 'sholat_bulan.dart';
import 'umum.dart';

const warnaStatus = {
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

class _LayarSholatState extends State<LayarSholat> {
  Waktu? _buka;
  Timer? _detak;

  Pengendali get p => widget.p;

  @override
  void initState() {
    super.initState();
    _detak = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _detak?.cancel();
    super.dispose();
  }

  void _atur([Waktu w = Waktu.subuh]) =>
      bukaLembar<void>(context, 'Atur alarm', LembarAturAlarm(p, mulai: w));
  void _lokasi() => bukaLembar<void>(context, 'Lokasi', PilihLokasi(p));
  void _izin() => bukaLembar<void>(context, 'Izin alarm', LembarIzin(p));

  @override
  Widget build(BuildContext context) => SafeArea(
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
            Sambutan(_lokasi)
          else if (p.haid.sedang)
            ...SholatLibur(p).isinya(context)
          else ...[
            if (p.izin?.lengkap == false) ...[PeringatanIzin(_izin), const SizedBox(height: 12)],
            if (!p.alarmSholat) ...[AlarmMati(p), const SizedBox(height: 12)],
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
            if (p.sunnahHariIni.isNotEmpty && p.dipilih == p.hariIni)
              const Keterangan('Sudah ada sunnah hari ini, jadi pengingatnya tidak muncul.'),
            const SizedBox(height: 18),
            _menu(),
          ],
        ],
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: aktif ? BorderSide.none : garisTepi,
        ),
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
                  namaHariPendek[h.weekday - 1],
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
                              warnaStatus[p.catatan['$tgl/${w.index}']] ??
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
    return Kartu([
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
                    backgroundColor: warnaStatus[s] ?? Warna.hijauTua,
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
          PilihStatus(s, (o) {
            setState(() => _buka = null);
            p.catat(w, o);
          }),
      ],
    );
  }

  Widget _sunnah() => GridView.count(
    crossAxisCount: 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    childAspectRatio: 1.15,
    children: [
      for (final s in p.sunnah)
        Semantics(
          button: true,
          selected: p.sunnahHariIni.contains(s.id),
          child: Material(
            color: p.sunnahHariIni.contains(s.id) ? Warna.kuning : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: garisTepi),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () =>
                  s.nama == 'Rawatib' ? buka(context, LayarRawatib(p)) : p.catatSunnah(s.id),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Ikon(
                      Bentuk.centang,
                      size: 20,
                      color: Warna.teks.withValues(
                        alpha: p.sunnahHariIni.contains(s.id) ? 1 : 0.25,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      s.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: isi(16, tebal: 700),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _menu() => Kartu([
    if (p.sunnah.any((s) => s.nama == 'Rawatib'))
      BarisMenu(
        'Kalender rawatib',
        '5 waktu, 12 rakaat sehari',
        () => buka(context, LayarRawatib(p)),
        lambang: const (Gambar.kal, Warna.ubinHijau),
      ),
    BarisMenu(
      'Kalender sunnah',
      'Kelihatan hari yang kosong',
      () => buka(context, LayarSunnah(p)),
      lambang: const (Gambar.bulan, Warna.ubinKuning),
    ),
    BarisMenu(
      'Tracker bulanan',
      'Dibanding bulan lalu',
      () => buka(context, LayarTracker(p)),
      lambang: const (Gambar.grafik, Warna.ubinAbu),
    ),
    BarisMenu(
      'Qadha',
      'Yang belum diganti',
      () => buka(context, LayarQadha(p)),
      kanan: '${p.qadha.values.fold(0, (a, b) => a + b)}',
      lambang: const (Gambar.ulang, Warna.ubinOranye),
    ),
    BarisMenu('Lokasi', p.lokasi!.nama, _lokasi, lambang: const (Gambar.lokasi, Warna.ubinHijau)),
    BarisMenu(
      'Izin alarm',
      p.izin?.lengkap == true ? 'Semua izin utama sudah aktif' : 'Ada yang belum aktif',
      _izin,
      lambang: const (Gambar.bel, Warna.ubinKuning),
    ),
  ]);
}

class BarisMenu extends StatelessWidget {
  const BarisMenu(
    this.nama,
    this.ket,
    this.tap, {
    super.key,
    this.kanan = '',
    this.samping = '',
    this.lambang,
  });
  final Lambang? lambang;
  final String nama, ket, kanan;

  /// Keterangan di kanan, satu baris dengan namanya.
  final String samping;
  final VoidCallback tap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: tap,
    child: samping.isEmpty
        ? _baris(double.infinity)
        : LayoutBuilder(builder: (_, b) => _baris(b.maxWidth * (lambang == null ? 0.62 : 0.52))),
  );

  /// [lebar] membatasi namanya, supaya sisanya dipakai keterangan di kanan.
  Widget _baris(double lebar) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: samping.isEmpty ? 68 : 54),
    child: Row(
      children: [
        if (lambang case (final g, final w)) ...[
          UbinGambar(g, w, ukuran: samping.isEmpty ? 40 : 34),
          SizedBox(width: samping.isEmpty ? 12 : 10),
        ],
        Flexible(
          flex: samping.isEmpty ? 1 : 0,
          fit: samping.isEmpty ? FlexFit.tight : FlexFit.loose,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: lebar),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: isi(16, tebal: 700)),
                if (ket.isNotEmpty) Text(ket, style: isi(14, warna: Warna.teksRedup)),
              ],
            ),
          ),
        ),
        if (samping.isNotEmpty) ...[
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              samping,
              textAlign: TextAlign.end,
              style: isi(14, warna: Warna.teksRedup),
            ),
          ),
        ],
        if (kanan.isNotEmpty) Text(kanan, style: isi(16, tebal: 700)),
        const SizedBox(width: 8),
        const Ikon(Bentuk.kanan, size: 18, color: Warna.teks),
      ],
    ),
  );
}

class PilihStatus extends StatelessWidget {
  const PilihStatus(this.kini, this.pilih, {super.key, this.latar = Warna.dasar});
  final Color latar;
  final Status? kini;

  /// Null berarti pilihannya dibatalkan.
  final ValueChanged<Status?> pilih;

  @override
  Widget build(BuildContext context) => TigaPilihan([
    for (final o in Status.values)
      (o.nama, kini == o ? warnaStatus[o]! : latar, () => pilih(kini == o ? null : o)),
  ]);
}

class TigaPilihan extends StatelessWidget {
  const TigaPilihan(this.isinya, {super.key});
  final List<(String, Color, VoidCallback)> isinya;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        for (final (i, (nama, warna, tap)) in isinya.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: FilledButton(
              onPressed: tap,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                backgroundColor: warna,
                foregroundColor: Warna.teks,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: garisTepi,
                ),
              ),
              child: Text(nama, textAlign: TextAlign.center, style: isi(14, tebal: 700)),
            ),
          ),
        ],
      ],
    ),
  );
}

class Kartu extends StatelessWidget {
  const Kartu(this.baris, {super.key});
  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => Bayang(_isi());

  Widget _isi() => Material(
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

class Sambutan extends StatelessWidget {
  const Sambutan(this.tap, {super.key});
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

class AlarmMati extends StatelessWidget {
  const AlarmMati(this.p, {super.key});
  final Pengendali p;

  @override
  Widget build(BuildContext context) => Material(
    color: Warna.oranye,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => p.aturAlarmSholat(true),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Alarm sholat dimatikan', style: isi(16, tebal: 700)),
            Text('Ketuk untuk menyalakan lagi.', style: isi(15)),
          ],
        ),
      ),
    ),
  );
}

class PeringatanIzin extends StatelessWidget {
  const PeringatanIzin(this.tap, {super.key});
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
            const Ikon(Bentuk.kanan, color: Warna.teks),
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
