import 'package:material_ui/material_ui.dart';

import '../data/jadwal.dart';
import '../data/pengingat.dart';
import '../data/uang.dart';
import '../pengendali.dart';
import '../tema.dart';
import 'kebiasaan.dart';
import 'latihan.dart';
import 'lembar.dart';
import 'sholat.dart';
import 'sholat_bulan.dart';
import 'uang.dart';
import 'umum.dart';

class Notif {
  const Notif(this.pada, this.judul, this.isi, this.tap);
  final DateTime pada;
  final String judul, isi;
  final void Function(BuildContext) tap;
}

/// Hal yang masih perlu dilihat hari ini dan kemarin, terbaru di depan. Dihitung dari catatan,
/// jadi yang sudah dibereskan hilang sendiri.
List<Notif> daftarNotif(Pengendali p) {
  final kini = p.sekarang(), hari = p.hariIni, kemarin = tambahHari(hari, -1);
  final aktif = p.pengingatAktif, u = p.uang;
  final hasil = <Notif>[];
  DateTime pukul(DateTime h, int menit) =>
      DateTime(h.year, h.month, h.day, menit ~/ 60, menit % 60);

  /// Yang berlaku sejak [mulai] muncul lagi tiap hari pada jam itu sampai dibereskan.
  DateTime? sejak(DateTime mulai, int menit) {
    for (final h in [hari, kemarin]) {
      if (!h.isBefore(mulai) && !pukul(h, menit).isAfter(kini)) return pukul(h, menit);
    }
    return null;
  }

  void isiHari(BuildContext c, DateTime h) =>
      bukaLembar<void>(c, tanggalPanjang(h), IsiHari(p, h)).ignore();

  final jadwal = p.jadwal(hari);
  if (jadwal != null) {
    for (final w in Waktu.values) {
      final masuk = jadwal.masuk[w]!;
      if (masuk.isAfter(kini) ||
          p.haid.libur(hari, w) ||
          p.catatan.containsKey('${kunciTanggal(hari)}/${w.index}')) {
        continue;
      }
      final habis = jadwal.habis(w);
      hasil.add(
        Notif(
          masuk,
          '${w.nama(hari)} belum dicatat',
          habis.isAfter(kini)
              ? w == Waktu.isya
                    ? 'Waktunya masih ada.'
                    : 'Waktunya masih ada sampai ${jam(habis)}.'
              : 'Masih bisa dicatat kalau lupa.',
          (c) => isiHari(c, hari),
        ),
      );
    }
  }
  // Hari sebelum aplikasinya dipakai tidak dianggap terlewat.
  final tgl = kunciTanggal(kemarin);
  if (p.catatan.keys.any((k) => k.compareTo('$tgl/9') < 0)) {
    final kosong = [
      for (final w in Waktu.values)
        if (!p.haid.libur(kemarin, w) && !p.catatan.containsKey('$tgl/${w.index}')) w,
    ];
    if (kosong.isNotEmpty) {
      hasil.add(
        Notif(
          p.jadwal(kemarin)?.masuk[kosong.last] ?? pukul(kemarin, 20 * 60),
          kosong.length == 1
              ? '${kosong.single.nama(kemarin)} kemarin belum diisi'
              : '${kosong.length} sholat kemarin belum diisi',
          'Masih bisa dicatat kalau lupa.',
          (c) => isiHari(c, kemarin),
        ),
      );
    }
  }

  if (aktif.contains(Pengingat.bolong)) {
    for (final k in kebiasaanBolong(p.kebiasaan, p.semuaHasil, kemarin)) {
      final at = sejak(hari, 8 * 60);
      if (at == null || p.hasil.containsKey(k.id)) continue;
      hasil.add(
        Notif(
          at,
          'Kemarin ${k.nama} bolong',
          ajakanRingan(k),
          (c) => buka(c, LayarKebiasaan(p, k.id!)),
        ),
      );
    }
  }
  if (aktif.contains(Pengingat.latihan) &&
      p.diri.jadwalLatihan(hari) &&
      !p.diri.sudahLatihan(hari)) {
    if (sejak(hari, 16 * 60 + 30) case final at?) {
      hasil.add(
        Notif(
          at,
          'Workout belum dikerjakan',
          'Lagi capek? Versi 5 menit juga dihitung.',
          (c) => buka(c, SesiLatihan(p)),
        ),
      );
    }
  }
  if (aktif.contains(Pengingat.infaq) && u.targetInfaq > 0 && !u.infaqMingguIni) {
    final jumat = tambahHari(hari, DateTime.friday - hari.weekday);
    if (sejak(jumat, 10 * 60) case final at?) {
      final sisa = u.adaJatah ? u.sisaPos(3) : 0;
      hasil.add(
        Notif(
          at,
          'Belum ada infaq minggu ini',
          sisa > 0 ? 'Sisa jatah sedekahmu ${rupiah(sisa)}.' : 'Targetmu ${rupiah(u.targetInfaq)}.',
          (c) => buka(c, LayarInfaq(p)),
        ),
      );
    }
  }
  if (aktif.contains(Pengingat.tagihan)) {
    for (final t in u.belumBayar) {
      final tempo = u.jatuhTempo(t)!;
      final at = sejak(tambahHari(tempo, -t.ingat), 9 * 60);
      if (at == null) continue;
      final n = selisihHari(hari, tempo);
      hasil.add(
        Notif(
          at,
          n == 0
              ? '${t.nama} jatuh tempo hari ini'
              : n < 0
              ? '${t.nama} lewat ${-n} hari'
              : '${t.nama} $n hari lagi',
          '${rupiah(t.jumlah)} sudah dipisahkan.',
          (c) => buka(c, LayarTetap(p)),
        ),
      );
    }
  }
  if (aktif.contains(Pengingat.talangan)) {
    for (final t in u.belumDiganti) {
      if (sejak(tambahHari(t.tanggal, 3), 10 * 60) case final at?) {
        hasil.add(
          Notif(
            at,
            '${t.nama} belum mengganti',
            '${rupiah(t.jumlah)}${t.untuk.isEmpty ? '' : ' untuk ${kecil(t.untuk)}'}.',
            (c) => buka(c, LayarTalangan(p)),
          ),
        );
      }
    }
  }
  return hasil..sort((a, b) => b.pada.compareTo(a.pada));
}

/// Dihitung dari tanggalnya saja, jadi pergantian jam tidak berpengaruh.
int selisihHari(DateTime dari, DateTime ke) => DateTime.utc(
  ke.year,
  ke.month,
  ke.day,
).difference(DateTime.utc(dari.year, dari.month, dari.day)).inDays;

const _dibaca = 'notif_dibaca';

bool adaNotifBaru(Pengendali p) {
  final batas = int.parse(p.pengaturan[_dibaca] ?? '0');
  return daftarNotif(p).any((n) => n.pada.millisecondsSinceEpoch > batas);
}

class LayarNotifikasi extends StatefulWidget {
  const LayarNotifikasi(this.p, {super.key});
  final Pengendali p;

  @override
  State<LayarNotifikasi> createState() => _LayarNotifikasiState();
}

class _LayarNotifikasiState extends State<LayarNotifikasi> {
  Pengendali get p => widget.p;

  /// Titiknya tetap terlihat selama layar ini terbuka.
  late final _batas = int.parse(p.pengaturan[_dibaca] ?? '0');

  @override
  void initState() {
    super.initState();
    _batas;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => p.simpanPengaturan(_dibaca, '${p.sekarang().millisecondsSinceEpoch}'),
    );
  }

  @override
  Widget build(BuildContext context) => Halaman(p, 'Notifikasi', (context) {
    final semua = daftarNotif(p);
    if (semua.isEmpty) {
      return [
        Kotak(
          Text(
            'Belum ada yang perlu dilihat. Semuanya sudah beres.',
            style: isi(16, warna: Warna.teksRedup),
          ),
        ),
      ];
    }
    return [
      for (final (nama, h) in [('Hari ini', p.hariIni), ('Kemarin', tambahHari(p.hariIni, -1))])
        if (semua.where((n) => tanggalSaja(n.pada) == h).toList() case final isinya
            when isinya.isNotEmpty) ...[
          SubJudul(nama),
          Kartu([for (final n in isinya) _baris(context, n)]),
        ],
    ];
  });

  Widget _baris(BuildContext context, Notif n) {
    final baru = n.pada.millisecondsSinceEpoch > _batas;
    return InkWell(
      onTap: () => n.tap(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: baru ? 'Baru' : null,
              child: Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 6, right: 12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: baru ? Warna.oranye : Colors.transparent,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.judul, style: isi(16, tebal: 700)),
                  const SizedBox(height: 2),
                  Text(n.isi, style: isi(15, warna: Warna.teksRedup)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(jam(n.pada), style: isi(13, warna: Warna.teksRedup)),
          ],
        ),
      ),
    );
  }
}
