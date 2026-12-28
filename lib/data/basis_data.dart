import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'jadwal.dart';
import 'kebiasaan.dart';

enum Status {
  awal('Awal waktu'),
  dalam('Dalam waktu'),
  qadha('Qadha');

  const Status(this.nama);
  final String nama;
}

class Sunnah {
  const Sunnah(this.id, this.nama);
  final int id;
  final String nama;
}

/// Tabel yang sudah ada baru yang dipakai. Rencana lengkapnya di docs/struktur-data.md.
class BasisData {
  BasisData(this._db);
  final Database _db;
  static const versi = 6;

  static Future<BasisData> buka({DatabaseFactory? pabrik, String? lokasi}) async {
    final f = pabrik ?? databaseFactory;
    final jalur = lokasi ?? p.join(await f.getDatabasesPath(), 'sobat_setapak.db');
    return BasisData(
      await f.openDatabase(
        jalur,
        options: OpenDatabaseOptions(
          version: versi,
          // Database di memori selalu berdiri sendiri, jangan sampai menumpang ke yang lain.
          singleInstance: jalur != inMemoryDatabasePath,
          onCreate: (db, versi) => _naik(db, 0, versi),
          onUpgrade: _naik,
        ),
      ),
    );
  }

  /// Langkah yang sudah pernah dirilis jangan diubah, tambahkan langkah baru saja.
  static Future<void> _naik(Database db, int dari, int ke) async {
    if (dari < 1) await _versi1(db);
    if (dari < 2) await _versi2(db);
    if (dari < 3) await _versi3(db);
    if (dari < 4) await _versi4(db);
    if (dari < 5) await _versi5(db);
    if (dari < 6) await _versi6(db);
  }

  /// Dulu nada biasa itu bawaannya. Sejak ada azan bawaan, sholat wajib berbunyi azan.
  static Future<void> _versi6(DatabaseExecutor db) =>
      db.update('atur_alarm', {'suara': Suara.azan.name}, where: "suara = 'nada'");

  static Future<void> _versi5(Database db) async {
    await db.execute('''
      CREATE TABLE haid (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mulai TEXT NOT NULL,
        mulai_waktu INTEGER,
        selesai TEXT,
        selesai_waktu INTEGER
      )''');
    await db.execute('''
      CREATE TABLE haid_harian (
        tanggal TEXT PRIMARY KEY,
        deras TEXT,
        keluhan TEXT NOT NULL,
        suasana INTEGER,
        isi TEXT NOT NULL
      )''');
    await db.execute('CREATE TABLE puasa_ganti (tanggal TEXT PRIMARY KEY)');
    await db.execute(
      'CREATE TABLE amalan (tanggal TEXT NOT NULL, nama TEXT NOT NULL, PRIMARY KEY (tanggal, nama))',
    );
  }

  static Future<void> _versi4(Database db) => db.execute('''
      CREATE TABLE foto_nota (
        transaksi_id INTEGER PRIMARY KEY REFERENCES transaksi(id),
        isi TEXT NOT NULL
      )''');

  static Future<void> _versi3(Database db) async {
    await db.execute('ALTER TABLE transaksi ADD COLUMN dari_impian_id INTEGER');
    await db.execute('''
      CREATE TABLE foto (
        impian_id INTEGER PRIMARY KEY REFERENCES impian(id),
        pada INTEGER NOT NULL,
        isi TEXT NOT NULL
      )''');
  }

  static Future<void> _versi2(Database db) async {
    await db.execute('''
      CREATE TABLE kebiasaan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        ukuran TEXT NOT NULL CHECK (ukuran IN ('centang','durasi','jumlah')),
        target INTEGER NOT NULL,
        satuan TEXT NOT NULL,
        hari INTEGER NOT NULL,
        habis INTEGER NOT NULL,
        menit INTEGER,
        ringan TEXT NOT NULL,
        ingatkan INTEGER NOT NULL,
        aktif INTEGER NOT NULL,
        impian_id INTEGER REFERENCES impian(id),
        belajar INTEGER NOT NULL DEFAULT 0
      )''');
    await db.execute('''
      CREATE TABLE kebiasaan_catatan (
        tanggal TEXT NOT NULL,
        kebiasaan_id INTEGER NOT NULL REFERENCES kebiasaan(id),
        nilai INTEGER NOT NULL,
        ringan INTEGER NOT NULL,
        PRIMARY KEY (tanggal, kebiasaan_id)
      )''');
    for (final t in _tabelVersi2) {
      await db.execute('CREATE TABLE $t');
    }
    for (final n in ['Tunai', 'Bank', 'E-wallet']) {
      await db.insert('dompet', {'nama': n});
    }
  }

  static const _tabelVersi2 = [
    'rawatib (tanggal TEXT NOT NULL, bagian INTEGER NOT NULL, PRIMARY KEY (tanggal, bagian))',
    'qadha (waktu INTEGER PRIMARY KEY, jumlah INTEGER NOT NULL)',
    '''impian (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, alasan TEXT NOT NULL DEFAULT '',
      biaya INTEGER NOT NULL DEFAULT 0, target TEXT, setoran INTEGER NOT NULL DEFAULT 0,
      utama INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'aktif' CHECK (status IN ('aktif','nanti','tercapai')))''',
    '''tahapan (id INTEGER PRIMARY KEY AUTOINCREMENT, impian_id INTEGER NOT NULL REFERENCES impian(id),
      nama TEXT NOT NULL, selesai INTEGER NOT NULL DEFAULT 0)''',
    '''kegiatan (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, tanggal TEXT NOT NULL,
      menit INTEGER, selesai INTEGER NOT NULL DEFAULT 0)''',
    'dompet (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, awal INTEGER NOT NULL DEFAULT 0)',
    '''transaksi (id INTEGER PRIMARY KEY AUTOINCREMENT, pada INTEGER NOT NULL, jenis TEXT NOT NULL,
      jumlah INTEGER NOT NULL, kategori TEXT NOT NULL, catatan TEXT NOT NULL DEFAULT '',
      pos INTEGER, bagi TEXT, dompet_id INTEGER NOT NULL REFERENCES dompet(id),
      ke_dompet_id INTEGER, impian_id INTEGER, tetap_id INTEGER, talangan_id INTEGER)''',
    '''tetap (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, jumlah INTEGER NOT NULL,
      tanggal INTEGER NOT NULL, ingat INTEGER NOT NULL DEFAULT 3, mulai TEXT NOT NULL)''',
    '''talangan (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, jumlah INTEGER NOT NULL,
      untuk TEXT NOT NULL DEFAULT '', tanggal TEXT NOT NULL, lunas TEXT)''',
    '''belanja (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, perkiraan INTEGER NOT NULL,
      harga INTEGER, jadi INTEGER NOT NULL DEFAULT 1, tunda INTEGER)''',
    '''gerakan (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, satuan TEXT NOT NULL,
      target INTEGER NOT NULL, babak INTEGER NOT NULL DEFAULT 2, aktif INTEGER NOT NULL DEFAULT 1)''',
    '''latihan (id INTEGER PRIMARY KEY AUTOINCREMENT, tanggal TEXT NOT NULL, gerakan_id INTEGER,
      jumlah INTEGER NOT NULL, terbaik INTEGER NOT NULL, ringan INTEGER NOT NULL DEFAULT 0)''',
    'libur (tanggal TEXT PRIMARY KEY)',
    'berat (tanggal TEXT PRIMARY KEY, gram INTEGER NOT NULL)',
    '''curah (tanggal TEXT PRIMARY KEY, suasana INTEGER NOT NULL, isi TEXT NOT NULL,
      semat INTEGER NOT NULL DEFAULT 0, semat_sampai TEXT)''',
    'fokus (bulan TEXT PRIMARY KEY, isi TEXT NOT NULL)',
  ];

  /// Urutannya dipakai saat memulihkan cadangan.
  static const tabel = [
    'pengaturan', 'sholat_wajib', 'atur_alarm', 'sunnah', 'sunnah_catatan', 'rawatib', 'qadha', //
    'impian', 'tahapan', 'kebiasaan', 'kebiasaan_catatan', 'kegiatan', 'dompet', 'transaksi', //
    'tetap', 'talangan', 'belanja', 'gerakan', 'latihan', 'libur', 'berat', 'curah', 'fokus', //
    'foto', 'foto_nota', 'haid', 'haid_harian', 'puasa_ganti', 'amalan',
  ];

  static Future<void> _versi1(Database db) async {
    await db.execute('CREATE TABLE pengaturan (kunci TEXT PRIMARY KEY, isi TEXT NOT NULL)');
    await db.execute('''
      CREATE TABLE sholat_wajib (
        tanggal TEXT NOT NULL,
        waktu INTEGER NOT NULL CHECK (waktu BETWEEN 0 AND 4),
        status TEXT NOT NULL CHECK (status IN ('awal','dalam','qadha')),
        dicatat_pada INTEGER NOT NULL,
        PRIMARY KEY (tanggal, waktu)
      )''');
    await db.execute('''
      CREATE TABLE atur_alarm (
        waktu INTEGER PRIMARY KEY CHECK (waktu BETWEEN 0 AND 4),
        suara TEXT NOT NULL,
        awal INTEGER NOT NULL,
        ulang INTEGER NOT NULL,
        koreksi INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE sunnah (
        id INTEGER PRIMARY KEY,
        nama TEXT NOT NULL,
        aktif INTEGER NOT NULL DEFAULT 1
      )''');
    await db.execute('''
      CREATE TABLE sunnah_catatan (
        tanggal TEXT NOT NULL,
        sunnah_id INTEGER NOT NULL REFERENCES sunnah(id),
        PRIMARY KEY (tanggal, sunnah_id)
      )''');
    for (final n in ['Rawatib', 'Dhuha', 'Witir']) {
      await db.insert('sunnah', {'nama': n});
    }
  }

  Future<void> tutup() => _db.close();

  Future<Map<String, String>> pengaturan() async => {
    for (final b in await _db.query('pengaturan')) b['kunci']! as String: b['isi']! as String,
  };

  /// Isi null menghapus pengaturannya.
  Future<void> simpanPengaturan(String kunci, String? isi) async {
    if (isi == null) {
      await _db.delete('pengaturan', where: 'kunci = ?', whereArgs: [kunci]);
    } else {
      await taruh('pengaturan', {'kunci': kunci, 'isi': isi});
    }
  }

  Future<List<Map<String, Object?>>> semua(String tabel, {String? urut}) =>
      _db.query(tabel, orderBy: urut);

  /// Menambah baris, atau mengganti yang kuncinya sama.
  Future<int> taruh(String tabel, Map<String, Object?> b) =>
      _db.insert(tabel, b, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> ubah(String tabel, int id, Map<String, Object?> b) =>
      _db.update(tabel, b, where: 'id = ?', whereArgs: [id]);

  Future<void> hapus(String tabel, Map<String, Object> syarat) => _db.delete(
    tabel,
    where: syarat.keys.map((k) => '$k = ?').join(' AND '),
    whereArgs: syarat.values.toList(),
  );

  /// Beberapa perubahan yang harus jadi semua atau tidak sama sekali.
  Future<T> sekaligus<T>(Future<T> Function(BasisDataTransaksi t) f) =>
      _db.transaction((t) => f(BasisDataTransaksi(t)));

  Future<Map<String, Object?>> ekspor() async => {
    'versi': versi,
    'tabel': {for (final t in tabel) t: await _db.query(t)},
  };

  /// Mengganti seluruh isi. Kalau ada yang gagal, data lama tetap utuh.
  Future<void> impor(Map<String, Object?> data) async {
    // Cadangan lama cuma belum punya tabel yang baru. Isinya tetap cocok.
    final v = data['versi'];
    if (v is! int || v < 2 || v > versi) {
      throw const FormatException('Versi cadangan tidak dikenal');
    }
    final isi = (data['tabel']! as Map).cast<String, Object?>();
    await _db.transaction((t) async {
      for (final n in tabel.reversed) {
        await t.delete(n);
      }
      for (final n in tabel) {
        for (final b in (isi[n] as List? ?? const [])) {
          await t.insert(n, (b as Map).cast<String, Object?>());
        }
      }
      if (v < 6) await _versi6(t);
    });
  }

  /// Kapan foto tiap impian disimpan, supaya yang tidak berubah tidak dibaca ulang.
  Future<Map<int, int>> waktuFoto() async => {
    for (final b in await _db.query('foto', columns: ['impian_id', 'pada']))
      b['impian_id']! as int: b['pada']! as int,
  };

  Future<Uint8List> foto(int impian) async {
    final b = await _db.query('foto', where: 'impian_id = ?', whereArgs: [impian]);
    return base64Decode(b.single['isi']! as String);
  }

  Future<void> simpanFoto(int impian, int pada, Uint8List isi) =>
      taruh('foto', {'impian_id': impian, 'pada': pada, 'isi': base64Encode(isi)});

  Future<Set<int>> adaFotoNota() async => {
    for (final b in await _db.query('foto_nota', columns: ['transaksi_id']))
      b['transaksi_id']! as int,
  };

  Future<Uint8List?> fotoNota(int transaksi) async {
    final b = await _db.query('foto_nota', where: 'transaksi_id = ?', whereArgs: [transaksi]);
    return b.isEmpty ? null : base64Decode(b.single['isi']! as String);
  }

  /// Foto yang catatannya sudah dihapus tidak perlu disimpan.
  Future<void> bersihkanFotoNota() =>
      _db.delete('foto_nota', where: 'transaksi_id NOT IN (SELECT id FROM transaksi)');

  Future<void> kosongkan() => _db.transaction((t) async {
    for (final n in tabel.reversed) {
      await t.delete(n);
    }
    for (final n in ['Rawatib', 'Dhuha', 'Witir']) {
      await t.insert('sunnah', {'nama': n});
    }
    for (final n in ['Tunai', 'Bank', 'E-wallet']) {
      await t.insert('dompet', {'nama': n});
    }
  });

  Future<List<Kebiasaan>> kebiasaan() async => [
    for (final b in await _db.query('kebiasaan', orderBy: 'id')) Kebiasaan.dari(b),
  ];

  Future<void> simpanKebiasaan(Kebiasaan k) async {
    if (k.id == null) {
      await _db.insert('kebiasaan', k.baris());
    } else {
      await _db.update('kebiasaan', k.baris(), where: 'id = ?', whereArgs: [k.id]);
    }
  }

  /// Kunci hasil: tanggal.
  Future<Map<String, Hasil>> hasilKebiasaan(int id, DateTime dari, DateTime sampai) async => {
    for (final b in await _db.query(
      'kebiasaan_catatan',
      where: 'kebiasaan_id = ? AND tanggal BETWEEN ? AND ?',
      whereArgs: [id, kunciTanggal(dari), kunciTanggal(sampai)],
    ))
      b['tanggal']! as String: Hasil(b['nilai']! as int, ringan: b['ringan'] == 1),
  };

  /// Kunci hasil: id kebiasaan.
  Future<Map<int, Hasil>> hasilHari(String tanggal) async => {
    for (final b in await _db.query(
      'kebiasaan_catatan',
      where: 'tanggal = ?',
      whereArgs: [tanggal],
    ))
      b['kebiasaan_id']! as int: Hasil(b['nilai']! as int, ringan: b['ringan'] == 1),
  };

  Future<void> catatKebiasaan(String tanggal, int id, Hasil? h) async {
    if (h == null) {
      await _db.delete(
        'kebiasaan_catatan',
        where: 'tanggal = ? AND kebiasaan_id = ?',
        whereArgs: [tanggal, id],
      );
      return;
    }
    await _db.insert('kebiasaan_catatan', {
      'tanggal': tanggal,
      'kebiasaan_id': id,
      'nilai': h.nilai,
      'ringan': h.ringan ? 1 : 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Lokasi?> lokasi() async {
    final r = {
      for (final b in await _db.query('pengaturan', where: "kunci LIKE 'lokasi_%'"))
        b['kunci']! as String: b['isi']! as String,
    };
    if (r.length < 3) return null;
    return Lokasi(
      r['lokasi_nama']!,
      double.parse(r['lokasi_lintang']!),
      double.parse(r['lokasi_bujur']!),
    );
  }

  Future<void> simpanLokasi(Lokasi l) => _db.transaction((t) async {
    for (final e in {
      'lokasi_nama': l.nama,
      'lokasi_lintang': '${l.lintang}',
      'lokasi_bujur': '${l.bujur}',
    }.entries) {
      await t.insert('pengaturan', {
        'kunci': e.key,
        'isi': e.value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  });

  Future<Map<Waktu, AturAlarm>> aturAlarm() async => {
    for (final w in Waktu.values) w: const AturAlarm(),
    for (final b in await _db.query('atur_alarm'))
      Waktu.values[b['waktu']! as int]: AturAlarm(
        suara: Suara.values.byName(b['suara']! as String),
        awal: b['awal']! as int,
        ulang: b['ulang'] == 1,
        koreksi: b['koreksi']! as int,
      ),
  };

  Future<void> simpanAturAlarm(Map<Waktu, AturAlarm> m) => _db.transaction((t) async {
    for (final e in m.entries) {
      await t.insert('atur_alarm', {
        'waktu': e.key.index,
        'suara': e.value.suara.name,
        'awal': e.value.awal,
        'ulang': e.value.ulang ? 1 : 0,
        'koreksi': e.value.koreksi,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  });

  /// Kunci hasil: `tanggal/indeks waktu`.
  Future<Map<String, Status>> sholat(DateTime dari, DateTime sampai) async => {
    for (final b in await _db.query(
      'sholat_wajib',
      where: 'tanggal BETWEEN ? AND ?',
      whereArgs: [kunciTanggal(dari), kunciTanggal(sampai)],
    ))
      '${b['tanggal']}/${b['waktu']}': Status.values.byName(b['status']! as String),
  };

  Future<void> catat(String tanggal, Waktu w, Status? s) async {
    if (s == null) {
      await _db.delete(
        'sholat_wajib',
        where: 'tanggal = ? AND waktu = ?',
        whereArgs: [tanggal, w.index],
      );
      return;
    }
    await _db.insert('sholat_wajib', {
      'tanggal': tanggal,
      'waktu': w.index,
      'status': s.name,
      'dicatat_pada': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Sunnah>> sunnah() async => [
    for (final b in await _db.query('sunnah', where: 'aktif = 1', orderBy: 'id'))
      Sunnah(b['id']! as int, b['nama']! as String),
  ];

  Future<Map<String, Set<int>>> _perTanggal(String tabel, String kolom) async {
    final h = <String, Set<int>>{};
    for (final b in await _db.query(tabel)) {
      (h[b['tanggal']! as String] ??= {}).add(b[kolom]! as int);
    }
    return h;
  }

  Future<Map<String, Set<int>>> semuaSunnah() => _perTanggal('sunnah_catatan', 'sunnah_id');
  Future<Map<String, Set<int>>> semuaRawatib() => _perTanggal('rawatib', 'bagian');

  /// Kunci luar: tanggal. Kunci dalam: id kebiasaan.
  Future<Map<String, Map<int, Hasil>>> semuaHasil() async {
    final h = <String, Map<int, Hasil>>{};
    for (final b in await _db.query('kebiasaan_catatan')) {
      (h[b['tanggal']! as String] ??= {})[b['kebiasaan_id']! as int] = Hasil(
        b['nilai']! as int,
        ringan: b['ringan'] == 1,
      );
    }
    return h;
  }

  Future<Set<int>> sunnahTercatat(String tanggal) async => {
    for (final b in await _db.query('sunnah_catatan', where: 'tanggal = ?', whereArgs: [tanggal]))
      b['sunnah_id']! as int,
  };

  Future<void> catatSunnah(String tanggal, int id, bool sudah) async {
    if (sudah) {
      await _db.insert('sunnah_catatan', {
        'tanggal': tanggal,
        'sunnah_id': id,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await _db.delete(
        'sunnah_catatan',
        where: 'tanggal = ? AND sunnah_id = ?',
        whereArgs: [tanggal, id],
      );
    }
  }
}

/// Bagian [BasisData] yang boleh dipakai di dalam [BasisData.sekaligus].
class BasisDataTransaksi {
  BasisDataTransaksi(this._t);
  final Transaction _t;

  Future<int> taruh(String tabel, Map<String, Object?> b) => _t.insert(tabel, b);

  Future<void> ubah(String tabel, int id, Map<String, Object?> b) =>
      _t.update(tabel, b, where: 'id = ?', whereArgs: [id]);

  Future<void> hapus(String tabel, String kolom, Object nilai) =>
      _t.delete(tabel, where: '$kolom = ?', whereArgs: [nilai]);
}
