# Struktur data

Semua data ada di satu berkas SQLite di HP (`sobat_setapak.db`). Tanggal disimpan sebagai
teks `YYYY-MM-DD` menurut jam HP. Uang nanti disimpan sebagai bilangan bulat rupiah.

## Sudah dibuat (versi 1)

| Tabel | Isi |
|---|---|
| `pengaturan` | Pasangan kunci dan isi, misalnya lokasi |
| `sholat_wajib` | Satu baris per tanggal dan waktu, status `awal`, `dalam`, atau `qadha` |
| `atur_alarm` | Suara, pengingat, dan koreksi menit tiap waktu |
| `sunnah` | Daftar sunnah yang dilacak |
| `sunnah_catatan` | Sunnah yang dikerjakan per tanggal |

Sholat yang belum dicatat tidak punya baris, jadi "belum" tidak pernah tersimpan sebagai status.

## Rencana

| Tabel | Isi | Terhubung ke |
|---|---|---|
| `pos` | Kebutuhan, Keinginan, Tabungan, Sedekah, dan persennya | |
| `dompet` | Tunai, bank, e-wallet | |
| `transaksi` | Masuk, keluar, uang kembali, setor tabungan | `pos`, `dompet`, `impian`, `talangan` |
| `pengeluaran_tetap` | Nama, nominal, tanggal jatuh tempo | `pos` |
| `talangan` | Nama teman, nominal, lunas atau belum | `transaksi` |
| `impian` | Nama, alasan, target biaya, target tanggal | |
| `tahapan` | Langkah tiap impian | `impian` |
| `kebiasaan` | Nama, ukuran, hari, patokan waktu | `impian` (boleh kosong) |
| `kebiasaan_catatan` | Hasil per tanggal | `kebiasaan` |

- Saldo, sisa aman hari ini, dan kemajuan tabungan dihitung dari `transaksi`, tidak disimpan terpisah.
- Uang kembali dari teman menambah saldo, tapi bukan pemasukan baru dan tidak dibagi ke pos.
- Tiap perubahan tabel menaikkan versi database dengan langkah pindah data, supaya catatan lama tetap ada.
