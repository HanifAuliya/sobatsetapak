package id.sobatsetapak.sobat_setapak

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tungguAzan: MethodChannel.Result? = null
    private var tungguBerkas: MethodChannel.Result? = null
    private var isiBerkas: ByteArray? = null

    override fun configureFlutterEngine(e: FlutterEngine) {
        super.configureFlutterEngine(e)
        Notif.saluran(this)
        MethodChannel(e.dartExecutor.binaryMessenger, "sobat/alarm").setMethodCallHandler { m, r ->
            when (m.method) {
                "pasang" -> {
                    Jadwal.ganti(applicationContext, m.arguments as String)
                    r.success(null)
                }
                "batalTunda" -> {
                    Jadwal.batalTunda(
                        applicationContext, m.argument<String>("tanggal")!!, m.argument<Int>("waktu")!!,
                    )
                    r.success(null)
                }
                "ambilCatatan" -> r.success(Jadwal.ambilCatatan(this))
                "izin" -> r.success(izin())
                "bukaIzin" -> {
                    bukaIzin(m.arguments as String)
                    r.success(null)
                }
                "coba" -> {
                    val a = Alarm(
                        System.currentTimeMillis() + (m.argument<Int>("detik")!! * 1000L), "", m.argument<Int>("waktu")!!,
                        m.argument<String>("nama")!!, m.argument<String>("jam")!!, "masuk",
                        m.argument<String>("suara")!!, "Ini alarm percobaan",
                    )
                    Jadwal.tambah(applicationContext, a)
                    r.success(null)
                }
                "namaAzan" -> r.success(Jadwal.namaAzan(this))
                "azanBawaan" -> {
                    Jadwal.hapusAzan(this)
                    r.success(null)
                }
                "pilihAzan" -> {
                    tungguAzan?.success(null)
                    tungguAzan = r
                    startActivityForResult(
                        Intent(Intent.ACTION_OPEN_DOCUMENT).setType("audio/*")
                            .addCategory(Intent.CATEGORY_OPENABLE),
                        PILIH_AZAN,
                    )
                }
                "simpanBerkas" -> {
                    tungguBerkas?.success(null)
                    tungguBerkas = r
                    isiBerkas = m.argument<ByteArray>("isi")
                    startActivityForResult(
                        Intent(Intent.ACTION_CREATE_DOCUMENT).setType(m.argument<String>("mime"))
                            .addCategory(Intent.CATEGORY_OPENABLE)
                            .putExtra(Intent.EXTRA_TITLE, m.argument<String>("nama")),
                        SIMPAN_BERKAS,
                    )
                }
                "bukaBerkas" -> {
                    tungguBerkas?.success(null)
                    tungguBerkas = r
                    startActivityForResult(
                        Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*")
                            .addCategory(Intent.CATEGORY_OPENABLE),
                        BUKA_BERKAS,
                    )
                }
                "kunciHp" -> kunciHp(m.arguments as Boolean, r)
                else -> r.notImplemented()
            }
        }
    }

    private fun izin(): Map<String, Any> {
        val nm = getSystemService(NotificationManager::class.java)
        val am = getSystemService(AlarmManager::class.java)
        return mapOf(
            "notif" to nm.areNotificationsEnabled(),
            "tepat" to (Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()),
            "layar" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
            "baterai" to getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName),
            "merek" to Build.MANUFACTURER.lowercase(),
        )
    }

    private fun bukaIzin(jenis: String) {
        val paket = Uri.parse("package:$packageName")
        val detail = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, paket)
        val tujuan = when (jenis) {
            "notif" -> {
                if (Build.VERSION.SDK_INT >= 33 && !sudahTanyaNotif() &&
                    checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                ) {
                    getPreferences(MODE_PRIVATE).edit().putBoolean("tanyaNotif", true).apply()
                    requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7)
                    return
                }
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
            "tepat" -> if (Build.VERSION.SDK_INT >= 31) {
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, paket)
            } else detail
            "layar" -> if (Build.VERSION.SDK_INT >= 34) {
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, paket)
            } else detail
            "baterai" -> Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, paket)
            "autostart" -> Intent().setComponent(
                ComponentName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.autostart.AutoStartManagementActivity",
                ),
            )
            "kunciXiaomi" -> Intent("miui.intent.action.APP_PERM_EDITOR")
                .setPackage("com.miui.securitycenter").putExtra("extra_pkgname", packageName)
            else -> detail
        }
        // Halaman khusus merek bisa berbeda tiap versi, jadi mundur ke halaman info aplikasi.
        try {
            startActivity(tujuan)
        } catch (e: Exception) {
            startActivity(detail)
        }
    }

    private fun sudahTanyaNotif() = getPreferences(MODE_PRIVATE).getBoolean("tanyaNotif", false)

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(kode: Int, hasil: Int, data: Intent?) {
        super.onActivityResult(kode, hasil, data)
        if (kode == SIMPAN_BERKAS || kode == BUKA_BERKAS) return berkas(kode, hasil, data?.data)
        if (kode != PILIH_AZAN) return
        val r = tungguAzan ?: return
        tungguAzan = null
        val uri = data?.data
        if (hasil != Activity.RESULT_OK || uri == null) return r.success(null)
        try {
            contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            val nama = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null } ?: "Azan"
            Jadwal.simpanAzan(this, uri.toString(), nama)
            r.success(nama)
        } catch (e: Exception) {
            r.error("azan", e.message, null)
        }
    }

    private fun berkas(kode: Int, hasil: Int, uri: Uri?) {
        val r = tungguBerkas ?: return
        val isi = isiBerkas
        tungguBerkas = null
        isiBerkas = null
        if (hasil != Activity.RESULT_OK || uri == null) return r.success(null)
        try {
            if (kode == BUKA_BERKAS) {
                r.success(contentResolver.openInputStream(uri)!!.use { it.readBytes() })
            } else {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(isi!!) }
                r.success(true)
            }
        } catch (e: Exception) {
            r.error("berkas", e.message, null)
        }
    }

    /** Memakai sidik jari atau kunci layar HP, jadi lupa PIN aplikasi masih bisa masuk. */
    private fun kunciHp(cek: Boolean, r: MethodChannel.Result) {
        val km = getSystemService(KeyguardManager::class.java)
        if (cek || Build.VERSION.SDK_INT < 30 || !km.isDeviceSecure) {
            return r.success(cek && Build.VERSION.SDK_INT >= 30 && km.isDeviceSecure)
        }
        BiometricPrompt.Builder(this)
            .setTitle("Buka Sobat Setapak")
            .setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_WEAK or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL,
            )
            .build()
            .authenticate(
                CancellationSignal(), mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(h: BiometricPrompt.AuthenticationResult?) =
                        r.success(true)

                    override fun onAuthenticationError(kode: Int, pesan: CharSequence?) =
                        r.success(false)
                },
            )
    }

    companion object {
        private const val PILIH_AZAN = 41
        private const val SIMPAN_BERKAS = 42
        private const val BUKA_BERKAS = 43
    }
}
