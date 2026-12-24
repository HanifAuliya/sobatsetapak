import 'package:flutter/foundation.dart';

import 'basis_data.dart';
import 'jadwal.dart';

class Impian {
  const Impian({
    required this.id,
    required this.nama,
    required this.alasan,
    required this.biaya,
    required this.target,
    required this.setoran,
    required this.utama,
    required this.status,
  });
  final int id;
  final String nama, alasan;
  final int biaya;

  /// Null berarti belum tahu kapan.
  final DateTime? target;

  /// Rencana setoran tiap gajian.
  final int setoran;
  final bool utama;

  /// `aktif`, `nanti`, atau `tercapai`.
  final String status;

  bool get aktif => status == 'aktif';

  /// Bulan sampai target, paling sedikit satu.
  int? bulanLagi(DateTime kini) {
    if (target == null) return null;
    final n = (target!.year - kini.year) * 12 + target!.month - kini.month;
    return n < 1 ? 1 : n;
  }

  int? perluSebulan(DateTime kini, int terkumpul) {
    final b = bulanLagi(kini);
    if (b == null || biaya <= terkumpul) return null;
    return ((biaya - terkumpul) / b / 1000).ceil() * 1000;
  }
}

class Tahapan {
  const Tahapan(this.id, this.impian, this.nama, this.selesai);
  final int id, impian;
  final String nama;
  final bool selesai;
}

class Kegiatan {
  const Kegiatan(this.id, this.nama, this.tanggal, this.menit, this.selesai);
  final int id;
  final String nama, tanggal;
  final int? menit;
  final bool selesai;
}

class Gerakan {
  const Gerakan(this.id, this.nama, this.satuan, this.target, this.babak, this.aktif);
  final int id;
  final String nama, satuan;
  final int target, babak;
  final bool aktif;

  bool get waktu => satuan != 'kali';
  int get naik => waktu ? target + 5 : target + (target < 10 ? 2 : 3);
}

class Latihan {
  const Latihan(this.tanggal, this.gerakan, this.jumlah, this.terbaik, this.ringan);
  final String tanggal;

  /// Null untuk versi ringan yang bukan salah satu gerakan.
  final int? gerakan;
  final int jumlah, terbaik;
  final bool ringan;
}

class Curah {
  const Curah(this.tanggal, this.suasana, this.isi, {this.semat = Semat.tidak, this.sampai});

  final Semat semat;

  /// Tanggal terakhir tersemat. Null berarti sampai dilepas.
  final String? sampai;
  final String tanggal;

  /// 0 berat sampai 4 senang.
  final int suasana;
  final String isi;

  static final _akhir = RegExp(r'(?<=[.!?])\s+|\n+');

  /// Kalimat pertama, atau suasana hatinya kalau tidak ada tulisan.
  String get kalimat => isi.isEmpty ? namaSuasana[suasana] : isi.split(_akhir).first;
  String get lanjutan => isi.isEmpty ? '' : isi.substring(kalimat.length).trim();
}

/// Cara catatan tampil di halaman utama.
enum Semat { tidak, kalimat, semua }

const namaSuasana = ['Berat', 'Lelah', 'Biasa', 'Baik', 'Senang'];

/// Impian, kegiatan sekali, latihan, dan curah pikiran.
class Diri extends ChangeNotifier {
  Diri(this.db, this.sekarang);
  final BasisData db;
  final DateTime Function() sekarang;

  List<Impian> impian = [];
  List<Tahapan> tahapan = [];
  List<Kegiatan> kegiatan = [];
  List<Gerakan> gerakan = [];
  List<Latihan> latihan = [];
  Set<String> libur = {};
  Map<String, int> berat = {};

  /// Kuncinya id impian.
  Map<int, Uint8List> foto = {};
  Map<int, int> _waktuFoto = {};

  /// Kuncinya tanggal.
  Map<String, Curah> curah = {};

  /// Kuncinya `tahun-bulan`.
  Map<String, String> fokus = {};

  /// Satu bit tiap hari latihan, Senin bit pertama.
  int hariLatihan = 0;

  String get _hariIni => kunciTanggal(sekarang());

  Future<void> muat() async {
    impian = [
      for (final b in await db.semua('impian', urut: 'utama DESC, id'))
        Impian(
          id: b['id']! as int,
          nama: b['nama']! as String,
          alasan: b['alasan']! as String,
          biaya: b['biaya']! as int,
          target: b['target'] == null ? null : DateTime.parse(b['target']! as String),
          setoran: b['setoran']! as int,
          utama: b['utama'] == 1,
          status: b['status']! as String,
        ),
    ];
    final waktu = await db.waktuFoto();
    foto = {
      for (final e in waktu.entries)
        e.key: _waktuFoto[e.key] == e.value ? foto[e.key]! : await db.foto(e.key),
    };
    _waktuFoto = waktu;
    tahapan = [
      for (final b in await db.semua('tahapan', urut: 'id'))
        Tahapan(b['id']! as int, b['impian_id']! as int, b['nama']! as String, b['selesai'] == 1),
    ];
    kegiatan = [
      for (final b in await db.semua('kegiatan', urut: 'id'))
        Kegiatan(
          b['id']! as int,
          b['nama']! as String,
          b['tanggal']! as String,
          b['menit'] as int?,
          b['selesai'] == 1,
        ),
    ];
    gerakan = [
      for (final b in await db.semua('gerakan', urut: 'id'))
        Gerakan(
          b['id']! as int,
          b['nama']! as String,
          b['satuan']! as String,
          b['target']! as int,
          b['babak']! as int,
          b['aktif'] == 1,
        ),
    ];
    latihan = [
      for (final b in await db.semua('latihan', urut: 'tanggal, id'))
        Latihan(
          b['tanggal']! as String,
          b['gerakan_id'] as int?,
          b['jumlah']! as int,
          b['terbaik']! as int,
          b['ringan'] == 1,
        ),
    ];
    libur = {for (final b in await db.semua('libur')) b['tanggal']! as String};
    berat = {
      for (final b in await db.semua('berat', urut: 'tanggal'))
        b['tanggal']! as String: b['gram']! as int,
    };
    curah = {
      for (final b in await db.semua('curah', urut: 'tanggal DESC'))
        b['tanggal']! as String: Curah(
          b['tanggal']! as String,
          b['suasana']! as int,
          b['isi']! as String,
          semat: Semat.values[b['semat']! as int],
          sampai: b['semat_sampai'] as String?,
        ),
    };
    fokus = {for (final b in await db.semua('fokus')) b['bulan']! as String: b['isi']! as String};
    hariLatihan = int.parse((await db.pengaturan())['latihan_hari'] ?? '0');
    notifyListeners();
  }

  Impian? get utama => impian.where((i) => i.utama && i.aktif).firstOrNull;
  List<Tahapan> tahapanDari(int id) => tahapan.where((t) => t.impian == id).toList();
  List<Kegiatan> kegiatanPada(DateTime h) =>
      kegiatan.where((k) => k.tanggal == kunciTanggal(h)).toList();

  List<Gerakan> get gerakanAktif => gerakan.where((g) => g.aktif).toList();
  bool jadwalLatihan(DateTime h) =>
      gerakanAktif.isNotEmpty &&
      hariLatihan & (1 << (h.weekday - 1)) != 0 &&
      !libur.contains(kunciTanggal(h));
  bool sudahLatihan(DateTime h) => latihan.any((l) => l.tanggal == kunciTanggal(h));

  /// Rekor satu babak untuk satu gerakan.
  Latihan? rekor(int gerakan) {
    Latihan? r;
    for (final l in latihan) {
      if (l.gerakan == gerakan && !l.ringan && (r == null || l.terbaik > r.terbaik)) r = l;
    }
    return r;
  }

  /// Ditawari naik kalau semua jadwal dua minggu terakhir beres dan minimal ada tiga latihan.
  bool siapNaik(Gerakan g) {
    final kini = tanggalSaja(sekarang());
    var n = 0;
    for (var i = 0; i < 14; i++) {
      final h = tambahHari(kini, -i);
      final l = latihan.where(
        (l) => l.tanggal == kunciTanggal(h) && l.gerakan == g.id && !l.ringan,
      );
      if (l.any((l) => l.terbaik >= g.target)) {
        n++;
      } else if (i > 0 && jadwalLatihan(h) && !sudahLatihan(h)) {
        return false;
      }
    }
    return n >= 3;
  }

  // Perubahan ----------------------------------------------------------------

  Future<int> simpanImpian(Map<String, Object?> b, {int? id}) async {
    if (id != null) {
      await db.ubah('impian', id, b);
    } else {
      id = await db.taruh('impian', {...b, if (utama == null) 'utama': 1});
    }
    await muat();
    return id;
  }

  /// Null menghapus fotonya.
  Future<void> simpanFoto(int impian, Uint8List? isi) async {
    isi == null
        ? await db.hapus('foto', {'impian_id': impian})
        : await db.simpanFoto(impian, sekarang().millisecondsSinceEpoch, isi);
    _waktuFoto.remove(impian);
    await muat();
  }

  /// Uang yang sudah ditabung pindah ke tabungan umum, dan kebiasaannya tetap jalan.
  /// Uang dan kebiasaan perlu dimuat ulang setelah ini.
  Future<void> hapusImpian(int id) async {
    final transaksi = await db.semua('transaksi');
    final kebiasaan = await db.semua('kebiasaan');
    final lain = impian.where((i) => i.id != id && i.aktif).firstOrNull;
    final utamanya = utama?.id == id;
    await db.sekaligus((d) async {
      for (final t in transaksi) {
        if (t['impian_id'] == id || t['dari_impian_id'] == id) {
          await d.ubah('transaksi', t['id']! as int, {
            if (t['impian_id'] == id) 'impian_id': 0,
            if (t['dari_impian_id'] == id) 'dari_impian_id': 0,
          });
        }
      }
      for (final k in kebiasaan) {
        if (k['impian_id'] == id) await d.ubah('kebiasaan', k['id']! as int, {'impian_id': null});
      }
      await d.hapus('tahapan', 'impian_id', id);
      await d.hapus('foto', 'impian_id', id);
      await d.hapus('impian', 'id', id);
      if (utamanya && lain != null) await d.ubah('impian', lain.id, {'utama': 1});
    });
  }

  Future<void> jadikanUtama(int id) async {
    await db.sekaligus((d) async {
      for (final i in impian) {
        await d.ubah('impian', i.id, {
          'utama': i.id == id ? 1 : 0,
          if (i.id == id) 'status': 'aktif',
        });
      }
    });
    await muat();
  }

  Future<void> tambahTahapan(int impian, String nama) async {
    await db.taruh('tahapan', {'impian_id': impian, 'nama': nama});
    await muat();
  }

  Future<void> ubahTahapan(Tahapan t, {bool hapus = false}) async {
    hapus
        ? await db.hapus('tahapan', {'id': t.id})
        : await db.ubah('tahapan', t.id, {'selesai': t.selesai ? 0 : 1});
    await muat();
  }

  Future<void> tambahKegiatan(String nama, DateTime hari, int? menit) async {
    await db.taruh('kegiatan', {'nama': nama, 'tanggal': kunciTanggal(hari), 'menit': menit});
    await muat();
  }

  Future<void> ubahKegiatan(Kegiatan k, Map<String, Object?> b) async {
    await db.ubah('kegiatan', k.id, b);
    await muat();
  }

  Future<void> hapusKegiatan(Kegiatan k) async {
    await db.hapus('kegiatan', {'id': k.id});
    await muat();
  }

  Future<void> simpanHariLatihan(int h) async {
    await db.simpanPengaturan('latihan_hari', '$h');
    await muat();
  }

  Future<void> simpanGerakan(Map<String, Object?> b, {int? id}) async {
    id == null ? await db.taruh('gerakan', b) : await db.ubah('gerakan', id, b);
    await muat();
  }

  Future<void> catatLatihan(int? gerakan, int jumlah, int terbaik, {bool ringan = false}) async {
    await db.taruh('latihan', {
      'tanggal': _hariIni,
      'gerakan_id': gerakan,
      'jumlah': jumlah,
      'terbaik': terbaik,
      'ringan': ringan ? 1 : 0,
    });
    await muat();
  }

  Future<void> hapusLatihan(String tanggal) async {
    await db.hapus('latihan', {'tanggal': tanggal});
    await muat();
  }

  Future<void> liburkan(int hari) async {
    for (var i = 0; i < hari; i++) {
      await db.taruh('libur', {'tanggal': kunciTanggal(tambahHari(sekarang(), i))});
    }
    await muat();
  }

  Future<void> batalLibur() async {
    for (final t in libur.where((t) => t.compareTo(_hariIni) >= 0).toList()) {
      await db.hapus('libur', {'tanggal': t});
    }
    await muat();
  }

  Future<void> simpanBerat(int gram) async {
    await db.taruh('berat', {'tanggal': _hariIni, 'gram': gram});
    await muat();
  }

  Future<void> simpanCurah(String tanggal, int suasana, String isi) async {
    final c = curah[tanggal];
    await _taruhCurah(
      Curah(tanggal, suasana, isi, semat: c?.semat ?? Semat.tidak, sampai: c?.sampai),
    );
  }

  List<Curah> get disematkan => curah.values
      .where(
        (c) => c.semat != Semat.tidak && (c.sampai == null || c.sampai!.compareTo(_hariIni) >= 0),
      )
      .toList();

  Future<void> sematkan(Curah c, Semat semat, {String? sampai}) =>
      _taruhCurah(Curah(c.tanggal, c.suasana, c.isi, semat: semat, sampai: sampai));

  Future<void> _taruhCurah(Curah c) async {
    await db.taruh('curah', {
      'tanggal': c.tanggal,
      'suasana': c.suasana,
      'isi': c.isi,
      'semat': c.semat.index,
      'semat_sampai': c.sampai,
    });
    await muat();
  }

  Future<void> hapusCurah(String tanggal) async {
    await db.hapus('curah', {'tanggal': tanggal});
    await muat();
  }

  Future<void> simpanFokus(String bulan, String isi) async {
    await db.taruh('fokus', {'bulan': bulan, 'isi': isi});
    await muat();
  }
}

String kunciBulan(DateTime t) => kunciTanggal(t).substring(0, 7);
