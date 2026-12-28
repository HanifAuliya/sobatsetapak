import 'package:adhan_dart/adhan_dart.dart';

import 'kebiasaan.dart';

/// Lima waktu wajib. Urutannya dipakai sebagai kunci di database, jangan diubah.
enum Waktu {
  subuh('Subuh'),
  dzuhur('Dzuhur'),
  ashar('Ashar'),
  maghrib('Maghrib'),
  isya('Isya');

  const Waktu(this._nama);
  final String _nama;

  String nama(DateTime hari) => this == dzuhur && hari.weekday == DateTime.friday ? 'Jumat' : _nama;
}

enum Suara {
  azan('Azan'),
  nada('Nada biasa'),
  getar('Getar'),
  mati('Mati');

  const Suara(this.nama);
  final String nama;
}

class AturAlarm {
  const AturAlarm({this.suara = Suara.azan, this.awal = 10, this.ulang = true, this.koreksi = 0});

  final Suara suara;

  /// Menit pengingat sebelum waktu masuk. 0 berarti tidak ada.
  final int awal;

  /// Ingatkan lagi 30 menit sebelum waktunya habis kalau belum dicatat.
  final bool ulang;

  /// Menit yang ditambahkan ke hasil hitungan supaya sama dengan masjid terdekat.
  final int koreksi;

  AturAlarm ubah({Suara? suara, int? awal, bool? ulang, int? koreksi}) => AturAlarm(
    suara: suara ?? this.suara,
    awal: awal ?? this.awal,
    ulang: ulang ?? this.ulang,
    koreksi: koreksi ?? this.koreksi,
  );
}

class Lokasi {
  const Lokasi(this.nama, this.lintang, this.bujur);
  final String nama;
  final double lintang;
  final double bujur;
}

class JadwalHari {
  JadwalHari(this.masuk, this.terbit);

  /// Jam lokal HP, sudah termasuk ihtiyat dan koreksi.
  final Map<Waktu, DateTime> masuk;
  final DateTime terbit;

  /// Batas akhir tiap waktu. Untuk Isya dipakai tengah malam sebagai patokan
  /// pengingat, bukan batas hukumnya, supaya HP tidak berbunyi menjelang Subuh.
  DateTime habis(Waktu w) => switch (w) {
    Waktu.subuh => terbit,
    Waktu.dzuhur => masuk[Waktu.ashar]!,
    Waktu.ashar => masuk[Waktu.maghrib]!,
    Waktu.maghrib => masuk[Waktu.isya]!,
    Waktu.isya => tambahHari(tanggalSaja(masuk[Waktu.isya]!), 1),
  };
}

/// Sudut Kemenag (Subuh 20°, Isya 18°) dengan ihtiyat 2 menit. Terbit dimajukan
/// 2 menit supaya batas akhir Subuh juga berhati-hati.
JadwalHari hitungJadwal(DateTime hari, Lokasi lokasi, [Map<Waktu, AturAlarm> atur = const {}]) {
  final p = CalculationMethodParameters.indonesian()
    ..madhab = Madhab.shafi
    ..methodAdjustments = {};
  final t = PrayerTimes(
    date: DateTime(hari.year, hari.month, hari.day, 12),
    coordinates: Coordinates(lokasi.lintang, lokasi.bujur),
    calculationParameters: p,
    precision: true,
  );
  DateTime bulat(DateTime utc, int menit) {
    // Dibulatkan ke atas supaya tidak pernah lebih awal dari waktu sebenarnya.
    final m = (utc.millisecondsSinceEpoch / 60000).ceil() + menit;
    return DateTime.fromMillisecondsSinceEpoch(m * 60000);
  }

  final mentah = {
    Waktu.subuh: t.fajr,
    Waktu.dzuhur: t.dhuhr,
    Waktu.ashar: t.asr,
    Waktu.maghrib: t.maghrib,
    Waktu.isya: t.isha,
  };
  return JadwalHari({
    for (final e in mentah.entries) e.key: bulat(e.value, 2 + (atur[e.key]?.koreksi ?? 0)),
  }, bulat(t.sunrise, -3));
}

DateTime tanggalSaja(DateTime t) => DateTime(t.year, t.month, t.day);
DateTime tambahHari(DateTime t, int n) => DateTime(t.year, t.month, t.day + n);

String kunciTanggal(DateTime t) =>
    '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

String jam(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';

/// Semua alarm mulai [kini] sampai [hari] hari ke depan, siap dikirim ke Android.
/// [tercatat] berisi `tanggal/indeks waktu` yang sudah diisi, jadi tidak diingatkan lagi.
List<Map<String, Object>> susunAlarm({
  required DateTime kini,
  required Lokasi? lokasi,
  required Map<Waktu, AturAlarm> atur,
  required Set<String> tercatat,
  List<Kebiasaan> kebiasaan = const [],
  Set<int> kebiasaanSelesai = const {},

  /// Hari yang alarm sholatnya didiamkan.
  bool Function(DateTime)? diam,
  int hari = 60,
}) {
  final hasil = <Map<String, Object>>[];
  for (var i = 0; i < hari; i++) {
    final h = tambahHari(kini, i);
    final jadwal = lokasi == null ? null : hitungJadwal(h, lokasi, atur);
    final tgl = kunciTanggal(h);
    for (final k in kebiasaan) {
      if (!k.aktif || !k.ingatkan || !k.pada(h)) continue;
      if (i == 0 && kebiasaanSelesai.contains(k.id)) continue;
      final at = k.jamnya(h, jadwal);
      if (at == null || !at.isAfter(kini)) continue;
      hasil.add({
        'at': at.millisecondsSinceEpoch,
        'tanggal': tgl,
        // Dijauhkan dari indeks sholat supaya tidak ikut terhapus saat sholat dicatat.
        'waktu': 100 + k.id!,
        'nama': k.judul,
        'jam': jam(at),
        'jenis': 'kebiasaan',
        'suara': Suara.mati.name,
        'isi': k.ringan.isEmpty
            ? 'Yuk, satu tapak lagi.'
            : 'Lagi sibuk? ${k.ringan} juga dihitung.',
      });
    }
    if (jadwal == null || (diam?.call(h) ?? false)) continue;
    for (final w in Waktu.values) {
      if (tercatat.contains('$tgl/${w.index}')) continue;
      final a = atur[w] ?? const AturAlarm();
      final masuk = jadwal.masuk[w]!;
      final nama = w.nama(h);
      void tambah(DateTime at, String jenis, String isi) {
        if (!at.isAfter(kini)) return;
        hasil.add({
          'at': at.millisecondsSinceEpoch,
          'tanggal': tgl,
          'waktu': w.index,
          'nama': nama,
          'jam': jam(masuk),
          'jenis': jenis,
          'suara': a.suara.name,
          'isi': isi,
        });
      }

      if (a.suara != Suara.mati) {
        if (a.awal > 0) {
          tambah(
            masuk.subtract(Duration(minutes: a.awal)),
            'awal',
            '${a.awal} menit lagi masuk waktu $nama, jam ${jam(masuk)}',
          );
        }
        tambah(masuk, 'masuk', 'Waktunya sholat $nama');
      }
      if (a.ulang) {
        final at = jadwal.habis(w).subtract(const Duration(minutes: 30));
        if (at.isAfter(masuk)) {
          tambah(at, 'ulang', 'Sholat $nama belum dicatat. Sudah sholat?');
        }
      }
    }
  }
  return hasil..sort((a, b) => (a['at']! as int).compareTo(b['at']! as int));
}
