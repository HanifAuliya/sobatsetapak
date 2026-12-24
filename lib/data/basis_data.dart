import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'jadwal.dart';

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

  static Future<BasisData> buka({DatabaseFactory? pabrik, String? lokasi}) async {
    final f = pabrik ?? databaseFactory;
    final jalur = lokasi ?? p.join(await f.getDatabasesPath(), 'sobat_setapak.db');
    return BasisData(
      await f.openDatabase(
        jalur,
        options: OpenDatabaseOptions(version: 1, onCreate: (db, _) => _buat(db)),
      ),
    );
  }

  static Future<void> _buat(Database db) async {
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
