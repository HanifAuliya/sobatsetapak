import 'package:flutter/services.dart';

import 'alarm_android.dart';
import 'basis_data.dart';
import 'jadwal.dart';
import 'kebiasaan.dart';
import 'uang.dart';

/// Tidak memasang alarm dan tidak mengambil catatan dari tombol alarm, karena itu milik data asli.
class AlarmContoh extends AlarmAndroid {
  @override
  Future<void> pasang(List<Map<String, Object>> alarm) async {}

  @override
  Future<void> batalTunda(String tanggal, Waktu w) async {}

  @override
  Future<List<(String, Waktu, Status)>> ambilCatatan() async => [];

  @override
  Future<void> azanBawaan() async {}

  @override
  Future<String?> pilihAzan() async => null;

  @override
  Future<bool> simpanBerkas(String nama, String mime, Uint8List isi) async => false;

  @override
  Future<Uint8List?> bukaBerkas() async => null;
}

/// Mengisi database kosong dengan dua bulan catatan karangan, supaya semua layar ada isinya.
Future<void> isiContoh(BasisData db, DateTime kini, Lokasi? lokasi) async {
  final hariIni = tanggalSaja(kini);
  final bulanIni = DateTime(hariIni.year, hariIni.month);
  final bulanLalu = DateTime(hariIni.year, hariIni.month - 1);
  final dompet = {for (final d in await db.semua('dompet')) d['nama']! as String: d['id']! as int};
  final sunnah = await db.sunnah();
  await db.simpanLokasi(lokasi ?? const Lokasi('Jakarta', -6.2, 106.8167));

  await db.sekaligus((d) async {
    for (final e in {
      'nama': 'Sobat',
      'awal_selesai': '1',
      'gaji': '3500000',
      'gajian_tanggal': '1',
      'latihan_hari': '42',
      'haid_nyala': '1',
      'puasa_hutang': '7',
    }.entries) {
      await d.taruh('pengaturan', {'kunci': e.key, 'isi': e.value});
    }

    // Impian dan kebiasaan
    Future<int> impian(String nama, String alasan, int biaya, int tahun, int setoran, int utama) =>
        d.taruh('impian', {
          'nama': nama,
          'alasan': alasan,
          'biaya': biaya,
          'target': kunciTanggal(DateTime(hariIni.year + tahun, hariIni.month)),
          'setoran': setoran,
          'utama': utama,
        });
    final umrah = await impian(
      'Umrah',
      'Mau berangkat bareng ibu dan bapak.',
      30000000,
      2,
      400000,
      1,
    );
    final s2 = await impian('Lanjut S2', 'Supaya bisa mengajar.', 12000000, 3, 200000, 0);
    for (final (i, n) in ['Cari tahu biaya', 'Buat paspor', 'Pilih travel'].indexed) {
      await d.taruh('tahapan', {'impian_id': umrah, 'nama': n, 'selesai': i == 0 ? 1 : 0});
    }
    await d.taruh('tahapan', {'impian_id': s2, 'nama': 'Tes bahasa'});
    final kebiasaan = [
      Kebiasaan(
        nama: 'Belajar',
        ukuran: Ukuran.durasi,
        target: 30,
        satuan: 'menit',
        ringan: 'Buka catatan 5 menit',
        impian: s2,
        belajar: true,
        habis: Waktu.isya,
      ),
      Kebiasaan(
        nama: 'Hafalan doa',
        ukuran: Ukuran.jumlah,
        target: 1,
        satuan: 'doa',
        ringan: 'Ulangi yang lama',
        impian: umrah,
        habis: Waktu.maghrib,
      ),
    ];
    final idKebiasaan = [for (final k in kebiasaan) await d.taruh('kebiasaan', k.baris())];

    // Uang
    for (final (n, awal) in [('Tunai', 600000), ('Bank', 4000000)]) {
      await d.ubah('dompet', dompet[n]!, {'awal': awal});
    }
    Future<void> uang(
      DateTime pada,
      Jenis jenis,
      int jumlah,
      String kategori, {
      String catatan = '',
      int? pos,
      String dari = 'Tunai',
      int? untuk,
      int? talangan,
    }) => d.taruh(
      'transaksi',
      Transaksi(
        // Tanggal satu dini hari pun tidak boleh ada catatan dari masa depan.
        pada: pada.isAfter(kini) ? kini : pada,
        jenis: jenis,
        jumlah: jumlah,
        kategori: kategori,
        catatan: catatan,
        pos: pos,
        bagi: jenis == Jenis.masuk ? const [50, 20, 20, 10] : null,
        dompet: dompet[dari] ?? dompet.values.first,
        impian: untuk,
        talangan: talangan,
        keDompet: jenis == Jenis.pindah ? dompet['Tunai'] : null,
      ).baris(),
    );
    await d.taruh('tetap', {
      'nama': 'Internet',
      'jumlah': 250000,
      'tanggal': 28,
      'mulai': kunciTanggal(bulanLalu),
    });
    for (final b in [bulanLalu, bulanIni]) {
      DateTime tgl(int n, int j) => DateTime(b.year, b.month, n, j);
      final lalu = b == bulanLalu;
      await uang(tgl(1, 8), Jenis.masuk, 3500000, 'Gaji', dari: 'Bank');
      for (final (id, nama, n) in [(umrah, 'Umrah', 400000), (s2, 'Lanjut S2', 200000)]) {
        await uang(
          tgl(1, 9),
          Jenis.setor,
          lalu ? n * 6 : n,
          'Tabungan',
          catatan: 'Setor ke $nama',
          dari: 'Bank',
          untuk: id,
        );
      }
      await uang(tgl(1, 10), Jenis.pindah, 1200000, 'Pindah uang', dari: 'Bank');
      for (var i = 1; i <= 28; i++) {
        final h = tgl(i, 12);
        if (h.isAfter(kini)) break;
        await uang(h, Jenis.keluar, 18000 + i * 370 ~/ 100 * 100, 'Makan', pos: 0);
        if (i % 3 == 0) {
          await uang(h, Jenis.keluar, lalu ? 22000 : 15000, 'Jajan', catatan: 'Es kopi', pos: 1);
        }
        if (i % 7 == 2) {
          await uang(h, Jenis.keluar, 85000, 'Belanja', catatan: 'Beras dan sabun', pos: 0);
          await uang(h, Jenis.keluar, 20000, 'Infaq Jumat', pos: 3);
        }
      }
    }
    await uang(kini, Jenis.keluar, 12000, 'Transportasi', catatan: 'Ojek', pos: 0);
    final pinjam = await d.taruh('talangan', {
      'nama': 'Raka',
      'jumlah': 45000,
      'untuk': 'Makan siang',
      'tanggal': kunciTanggal(hariIni),
    });
    await uang(kini, Jenis.talangan, 45000, 'Talangan', catatan: 'Bagian Raka', talangan: pinjam);
    for (final (n, h, t) in [('Beras 5 kg', 75000, false), ('Headset', 150000, true)]) {
      await d.taruh('belanja', {
        'nama': n,
        'perkiraan': h,
        'tunda': t ? kini.add(const Duration(days: 1)).millisecondsSinceEpoch : null,
      });
    }

    // Ibadah, latihan, dan tulisan tiap hari
    final gerakan = await d.taruh('gerakan', {'nama': 'Push-up', 'satuan': 'kali', 'target': 5});
    await d.taruh('gerakan', {'nama': 'Squat', 'satuan': 'kali', 'target': 5});
    const tulisan = [
      'Hari ini capek, tapi semua sholat kena. Besok pelan-pelan lagi.',
      'Sempat malas belajar, akhirnya jalan juga lima menit.',
      'Bersyukur bisa makan bareng keluarga.',
      'Pengeluaran agak banyak. Besok bawa bekal.',
    ];
    // Haid terakhir sudah selesai, supaya layar Sholat contohnya tetap terisi.
    const haid = [(20, 7), (48, 6), (77, 7), (105, 7)];
    bool libur(DateTime h) => haid.any((x) {
      final awal = tambahHari(hariIni, -x.$1);
      return !h.isBefore(awal) && h.isBefore(tambahHari(awal, x.$2));
    });
    var n = 0;
    for (var h = bulanLalu; h.isBefore(hariIni); h = tambahHari(h, 1)) {
      n++;
      final t = kunciTanggal(h);
      for (final w in Waktu.values) {
        if (libur(h)) break;
        if ((n + w.index * 2) % 9 == 0) continue;
        await d.taruh('sholat_wajib', {
          'tanggal': t,
          'waktu': w.index,
          'status': ((n * 3 + w.index) % 5 < 3 ? Status.awal : Status.dalam).name,
          'dicatat_pada': h.millisecondsSinceEpoch,
        });
      }
      for (final (j, s) in sunnah.indexed) {
        if (!libur(h) && s.nama != 'Rawatib' && n % (j + 2) != 0) {
          await d.taruh('sunnah_catatan', {'tanggal': t, 'sunnah_id': s.id});
        }
      }
      for (var b = 0; !libur(h) && b < n % 6; b++) {
        await d.taruh('rawatib', {'tanggal': t, 'bagian': b});
      }
      for (final (j, id) in idKebiasaan.indexed) {
        if (n % (j + 3) != 0) {
          await d.taruh('kebiasaan_catatan', {
            'tanggal': t,
            'kebiasaan_id': id,
            'nilai': kebiasaan[j].target,
            'ringan': 0,
          });
        }
      }
      if (42 & (1 << (h.weekday - 1)) != 0 && n % 8 != 0) {
        await d.taruh('latihan', {
          'tanggal': t,
          'gerakan_id': gerakan,
          'jumlah': 8 + n ~/ 6,
          'terbaik': 4 + n ~/ 12,
        });
      }
      if (n % 3 == 0 || h == tambahHari(hariIni, -1)) {
        final terakhir = h == tambahHari(hariIni, -1);
        await d.taruh('curah', {
          'tanggal': t,
          'suasana': 1 + n % 4,
          'isi': tulisan[n % 4],
          'semat': terakhir ? 1 : 0,
        });
      }
    }
    for (final (mulai, lama) in haid) {
      final m = tambahHari(hariIni, -mulai);
      await d.taruh('haid', {
        'mulai': kunciTanggal(m),
        'mulai_waktu': Waktu.ashar.index,
        'selesai': kunciTanggal(tambahHari(m, lama - 1)),
        'selesai_waktu': Waktu.dzuhur.index,
      });
      for (final (i, deras, keluhan) in [
        (0, 'sedang', 'Kram'),
        (1, 'banyak', 'Kram,Pegal'),
        (2, 'sedang', 'Lemas'),
      ]) {
        await d.taruh('haid_harian', {
          'tanggal': kunciTanggal(tambahHari(m, i)),
          'deras': deras,
          'keluhan': keluhan,
          'suasana': 1,
          'isi': '',
        });
      }
    }
    for (final h in [10, 14, 17]) {
      await d.taruh('puasa_ganti', {'tanggal': kunciTanggal(tambahHari(hariIni, -h))});
    }
    await d.taruh('berat', {'tanggal': kunciTanggal(tambahHari(hariIni, -2)), 'gram': 65500});
    await d.taruh('kegiatan', {
      'nama': 'Kerja kelompok',
      'tanggal': kunciTanggal(hariIni),
      'menit': 16 * 60,
    });
  });
}
