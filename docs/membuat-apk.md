# Membuat APK

1. Tiap push ke `main` menjalankan workflow **APK**: tes, mencoba alarm di emulator, lalu
   menaruh APK tanpa tanda tangan di draf rilis `hasil-bangun`.
2. APK itu ditandatangani dengan kunci tetap Sobat Setapak, lalu bisa dipasang di HP.

Kuncinya tidak boleh masuk repo dan tidak boleh hilang. Android menolak pembaruan yang
kuncinya berbeda, sehingga aplikasi harus dihapus dulu dan datanya ikut hilang.

Naikkan angka setelah `+` di `version` pada `pubspec.yaml` tiap membuat APK baru.
