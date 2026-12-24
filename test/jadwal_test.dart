import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_setapak/data/jadwal.dart';

const makassar = Lokasi('Makassar', -5.1477, 119.4327);
const jakarta = Lokasi('Jakarta', -6.2088, 106.8456);

void main() {
  // Jalankan dengan TZ=Asia/Makassar atau zona Indonesia lain.
  final geser = DateTime(2026, 12, 24).timeZoneOffset;

  test('jam Jakarta masuk akal untuk akhir Desember', () {
    final j = hitungJadwal(DateTime(2026, 12, 24), jakarta);
    String wib(DateTime t) => jam(t.toUtc().add(const Duration(hours: 7)));
    final hasil = j.masuk.values.map(wib).toList();
    printOnFailure('$hasil terbit ${wib(j.terbit)}');
    int menit(String s) => int.parse(s.substring(0, 2)) * 60 + int.parse(s.substring(3));
    // Pembanding dari jam contoh di rancangan, toleransi 3 menit.
    for (final (i, x) in ['04.13', '11.57', '15.23', '18.11', '19.27'].indexed) {
      expect(menit(hasil[i]), closeTo(menit(x), 3), reason: '$i: ${hasil[i]}');
    }
  });

  test('semua waktu jatuh di tanggal yang diminta dan berurutan, setahun penuh', () {
    for (var i = 0; i < 366; i++) {
      final h = tambahHari(DateTime(2026, 12, 24), i);
      final j = hitungJadwal(h, makassar);
      final urut = [
        j.masuk[Waktu.subuh]!,
        j.terbit,
        for (final w in Waktu.values.skip(1)) j.masuk[w]!,
      ];
      for (var k = 0; k < urut.length; k++) {
        expect(tanggalSaja(urut[k]), h, reason: 'urutan $k');
        if (k > 0) expect(urut[k].isAfter(urut[k - 1]), isTrue);
      }
    }
  }, skip: geser.inHours < 7 || geser.inHours > 9 ? 'butuh zona waktu Indonesia' : false);

  test('koreksi menit menggeser jam', () {
    final h = DateTime(2026, 12, 24);
    final a = hitungJadwal(h, makassar).masuk;
    final b = hitungJadwal(h, makassar, {Waktu.subuh: const AturAlarm(koreksi: 3)}).masuk;
    expect(b[Waktu.subuh]!.difference(a[Waktu.subuh]!).inMinutes, 3);
    expect(b[Waktu.isya], a[Waktu.isya]);
  });

  group('susunan alarm', () {
    final kini = DateTime(2026, 12, 25);
    List<Map<String, Object>> susun({
      Map<Waktu, AturAlarm> atur = const {},
      Set<String> tercatat = const {},
      int hari = 1,
    }) => susunAlarm(kini: kini, lokasi: makassar, atur: atur, tercatat: tercatat, hari: hari);

    test('tiap waktu punya tiga alarm dan urut', () {
      final a = susun(hari: 60);
      expect(a.length, 60 * 15);
      for (var i = 1; i < a.length; i++) {
        expect(a[i]['at']! as int, greaterThanOrEqualTo(a[i - 1]['at']! as int));
      }
    });
    test('yang sudah dicatat tidak diingatkan', () {
      final a = susun(tercatat: {'2026-12-25/1'});
      expect(a.where((x) => x['waktu'] == 1), isEmpty);
      expect(a.length, 12);
    });
    test('mati tetap boleh diingatkan sebelum habis', () {
      final a = susun(atur: {Waktu.ashar: const AturAlarm(suara: Suara.mati)});
      expect(a.where((x) => x['waktu'] == 2).map((x) => x['jenis']), ['ulang']);
    });
    test('hari Jumat memakai nama Jumat', () {
      expect(susun().firstWhere((x) => x['waktu'] == 1 && x['jenis'] == 'masuk')['nama'], 'Jumat');
    });
    test('yang sudah lewat tidak ikut', () {
      final a = susunAlarm(
        kini: DateTime(2026, 12, 25, 13),
        lokasi: makassar,
        atur: const {},
        tercatat: const {},
        hari: 1,
      );
      expect(a.any((x) => x['waktu'] == 0), isFalse);
    });
  }, skip: geser.inHours < 7 || geser.inHours > 9 ? 'butuh zona waktu Indonesia' : false);
}
