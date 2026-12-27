CREATE TABLE pengaturan (kunci TEXT PRIMARY KEY, isi TEXT NOT NULL);
CREATE TABLE sholat_wajib (
        tanggal TEXT NOT NULL,
        waktu INTEGER NOT NULL CHECK (waktu BETWEEN 0 AND 4),
        status TEXT NOT NULL CHECK (status IN ('awal','dalam','qadha')),
        dicatat_pada INTEGER NOT NULL,
        PRIMARY KEY (tanggal, waktu)
      );
CREATE TABLE atur_alarm (
        waktu INTEGER PRIMARY KEY CHECK (waktu BETWEEN 0 AND 4),
        suara TEXT NOT NULL,
        awal INTEGER NOT NULL,
        ulang INTEGER NOT NULL,
        koreksi INTEGER NOT NULL
      );
CREATE TABLE sunnah (
        id INTEGER PRIMARY KEY,
        nama TEXT NOT NULL,
        aktif INTEGER NOT NULL DEFAULT 1
      );
CREATE TABLE sunnah_catatan (
        tanggal TEXT NOT NULL,
        sunnah_id INTEGER NOT NULL REFERENCES sunnah(id),
        PRIMARY KEY (tanggal, sunnah_id)
      );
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
      );
CREATE TABLE kebiasaan_catatan (
        tanggal TEXT NOT NULL,
        kebiasaan_id INTEGER NOT NULL REFERENCES kebiasaan(id),
        nilai INTEGER NOT NULL,
        ringan INTEGER NOT NULL,
        PRIMARY KEY (tanggal, kebiasaan_id)
      );
CREATE TABLE rawatib (tanggal TEXT NOT NULL, bagian INTEGER NOT NULL, PRIMARY KEY (tanggal, bagian));
CREATE TABLE qadha (waktu INTEGER PRIMARY KEY, jumlah INTEGER NOT NULL);
CREATE TABLE impian (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, alasan TEXT NOT NULL DEFAULT '',
      biaya INTEGER NOT NULL DEFAULT 0, target TEXT, setoran INTEGER NOT NULL DEFAULT 0,
      utama INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'aktif' CHECK (status IN ('aktif','nanti','tercapai')));
CREATE TABLE tahapan (id INTEGER PRIMARY KEY AUTOINCREMENT, impian_id INTEGER NOT NULL REFERENCES impian(id),
      nama TEXT NOT NULL, selesai INTEGER NOT NULL DEFAULT 0);
CREATE TABLE kegiatan (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, tanggal TEXT NOT NULL,
      menit INTEGER, selesai INTEGER NOT NULL DEFAULT 0);
CREATE TABLE dompet (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, awal INTEGER NOT NULL DEFAULT 0);
CREATE TABLE transaksi (id INTEGER PRIMARY KEY AUTOINCREMENT, pada INTEGER NOT NULL, jenis TEXT NOT NULL,
      jumlah INTEGER NOT NULL, kategori TEXT NOT NULL, catatan TEXT NOT NULL DEFAULT '',
      pos INTEGER, bagi TEXT, dompet_id INTEGER NOT NULL REFERENCES dompet(id),
      ke_dompet_id INTEGER, impian_id INTEGER, tetap_id INTEGER, talangan_id INTEGER, dari_impian_id INTEGER);
CREATE TABLE tetap (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, jumlah INTEGER NOT NULL,
      tanggal INTEGER NOT NULL, ingat INTEGER NOT NULL DEFAULT 3, mulai TEXT NOT NULL);
CREATE TABLE talangan (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, jumlah INTEGER NOT NULL,
      untuk TEXT NOT NULL DEFAULT '', tanggal TEXT NOT NULL, lunas TEXT);
CREATE TABLE belanja (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, perkiraan INTEGER NOT NULL,
      harga INTEGER, jadi INTEGER NOT NULL DEFAULT 1, tunda INTEGER);
CREATE TABLE gerakan (id INTEGER PRIMARY KEY AUTOINCREMENT, nama TEXT NOT NULL, satuan TEXT NOT NULL,
      target INTEGER NOT NULL, babak INTEGER NOT NULL DEFAULT 2, aktif INTEGER NOT NULL DEFAULT 1);
CREATE TABLE latihan (id INTEGER PRIMARY KEY AUTOINCREMENT, tanggal TEXT NOT NULL, gerakan_id INTEGER,
      jumlah INTEGER NOT NULL, terbaik INTEGER NOT NULL, ringan INTEGER NOT NULL DEFAULT 0);
CREATE TABLE libur (tanggal TEXT PRIMARY KEY);
CREATE TABLE berat (tanggal TEXT PRIMARY KEY, gram INTEGER NOT NULL);
CREATE TABLE curah (tanggal TEXT PRIMARY KEY, suasana INTEGER NOT NULL, isi TEXT NOT NULL,
      semat INTEGER NOT NULL DEFAULT 0, semat_sampai TEXT);
CREATE TABLE fokus (bulan TEXT PRIMARY KEY, isi TEXT NOT NULL);
CREATE TABLE foto (
        impian_id INTEGER PRIMARY KEY REFERENCES impian(id),
        pada INTEGER NOT NULL,
        isi TEXT NOT NULL
      );
CREATE TABLE foto_nota (
        transaksi_id INTEGER PRIMARY KEY REFERENCES transaksi(id),
        isi TEXT NOT NULL
      );
