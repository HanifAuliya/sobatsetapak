# Struktur data

Semua data ada di satu berkas SQLite di HP (`sobat_setapak.db`). Tanggal disimpan sebagai
teks `YYYY-MM-DD` menurut jam HP. Uang disimpan sebagai bilangan bulat rupiah.

## Sudah dibuat (versi 1)

| Tabel | Isi |
|---|---|
| `pengaturan` | Pasangan kunci dan isi, misalnya lokasi |
| `sholat_wajib` | Satu baris per tanggal dan waktu, status `awal`, `dalam`, atau `qadha` |
| `atur_alarm` | Suara, pengingat, dan koreksi menit tiap waktu |
| `sunnah` | Daftar sunnah yang dilacak |
| `sunnah_catatan` | Sunnah yang dikerjakan per tanggal |

Sholat yang belum dicatat tidak punya baris, jadi "belum" tidak pernah tersimpan sebagai status.

## Versi 2

| Tabel | Isi | Terhubung ke |
|---|---|---|
| `kebiasaan` | Nama, ukuran, hari, patokan waktu, dan tanda jadwal belajar | `impian` (boleh kosong) |
| `kebiasaan_catatan` | Hasil per tanggal | `kebiasaan` |
| `rawatib` | Rawatib yang dikerjakan per tanggal | |
| `qadha` | Jumlah sholat yang belum diganti tiap waktu | |
| `impian`, `tahapan` | Impian, alasan, biaya, target, dan langkahnya | |
| `kegiatan` | Kegiatan sekali di satu tanggal | |
| `dompet` | Tunai, bank, e-wallet | |
| `transaksi` | Masuk, keluar, talangan, uang kembali, setor tabungan, zakat | `dompet`, `impian`, `tetap`, `talangan` |
| `tetap` | Pengeluaran tetap tiap bulan | |
| `talangan` | Nama teman, nominal, tanggal lunas | |
| `belanja` | Anggaran sebelum belanja | |
| `gerakan`, `latihan`, `libur`, `berat` | Workout dan perkembangannya | |
| `curah` | Tulisan dan suasana hati per tanggal, serta cara dan batas sematnya | |
| `fokus` | Fokus tiap bulan | |

- Saldo, sisa aman hari ini, dan kemajuan tabungan dihitung dari `transaksi`, tidak disimpan terpisah.
- Uang kembali dari teman menambah saldo, tapi bukan pemasukan baru dan tidak dibagi ke pos.
- Pembagian gaji, bagian halaman utama yang dimatikan, dan PIN ada di `pengaturan`.
- Tiap perubahan tabel menaikkan versi database dengan langkah pindah data, supaya catatan lama tetap ada.

## Versi 3

| Tabel | Isi | Terhubung ke |
|---|---|---|
| `foto` | Satu foto tiap impian, ikut masuk cadangan data | `impian` |
| `transaksi.dari_impian_id` | Asal uang kalau diambil atau dipindah dari tabungan | `impian` |

- Jenis transaksi `ambil` mengembalikan uang tabungan ke dompet, `geser` memindahkan antar tabungan. Keduanya bukan pemasukan atau pengeluaran.
- Tabungan umum memakai `impian_id` 0, untuk uang yang belum ditentukan untuk apa. Kalau impian dihapus, tabungannya pindah ke sini.
- Data contoh memakai database sementara sendiri, jadi catatan asli tidak tersentuh.

## Versi 4

| Tabel | Isi | Terhubung ke |
|---|---|---|
| `foto_nota` | Foto nota yang dikecilkan, ikut masuk cadangan data | `transaksi` |

- Kotak notifikasi tidak punya tabel. Isinya dihitung dari catatan, jadi yang sudah dibereskan hilang sendiri.
- Jam tenang, batas pengingat sehari, dan saklar alarm sholat ada di `pengaturan`.
