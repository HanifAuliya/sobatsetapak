package id.sobatsetapak.sobat_setapak

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Satu alarm. [jenis]: "awal" (sebelum masuk), "masuk", "ulang" (hampir habis), atau "kebiasaan".
 * Hanya "masuk" yang berbunyi terus, sisanya notifikasi biasa.
 */
data class Alarm(
    val at: Long,
    val tanggal: String,
    val waktu: Int,
    val nama: String,
    val jam: String,
    val jenis: String,
    val suara: String,
    val isi: String,
) {
    fun json(): JSONObject = JSONObject()
        .put("at", at).put("tanggal", tanggal).put("waktu", waktu).put("nama", nama)
        .put("jam", jam).put("jenis", jenis).put("suara", suara).put("isi", isi)

    companion object {
        fun dari(o: JSONObject) = Alarm(
            o.getLong("at"), o.getString("tanggal"), o.getInt("waktu"), o.getString("nama"),
            o.getString("jam"), o.getString("jenis"), o.getString("suara"), o.getString("isi"),
        )

        fun dari(i: Intent?): Alarm? = i?.getStringExtra("alarm")?.let { dari(JSONObject(it)) }
    }
}

/**
 * Jadwal dihitung di Dart lalu disimpan di sini, supaya alarm tetap bisa dipasang ulang
 * setelah HP dinyalakan ulang tanpa perlu membuka aplikasi.
 */
object Jadwal {
    private const val PREF = "alarm_sholat"

    /** Yang dipasang ke Android sekaligus. Diisi lagi tiap ada alarm yang berbunyi. */
    private const val SLOT = 45

    private fun pref(c: Context) = c.getSharedPreferences(PREF, Context.MODE_PRIVATE)

    /** Dihitung Dart, diganti seluruhnya tiap aplikasi dibuka. */
    private const val DAFTAR = "daftar"

    /** Alarm yang ditunda dan alarm percobaan. Dipisah supaya tidak ikut terganti. */
    private const val TAMBAHAN = "tambahan"

    private fun baca(c: Context, kunci: String): List<Alarm> {
        val a = JSONArray(pref(c).getString(kunci, "[]"))
        return (0 until a.length()).map { Alarm.dari(a.getJSONObject(it)) }
    }

    /** Menyimpan ulang satu daftar dengan hanya alarm yang memenuhi [syarat]. */
    private fun saring(c: Context, kunci: String, syarat: (Alarm) -> Boolean): List<Alarm> {
        val sisa = baca(c, kunci).filter(syarat)
        simpan(c, kunci, sisa)
        return sisa
    }

    private fun simpan(c: Context, kunci: String, daftar: List<Alarm>) {
        val a = JSONArray()
        daftar.forEach { a.put(it.json()) }
        pref(c).edit().putString(kunci, a.toString()).commit()
    }

    fun ganti(c: Context, json: String) {
        pref(c).edit().putString(DAFTAR, json).commit()
        pasang(c)
    }

    fun tambah(c: Context, a: Alarm) {
        simpan(c, TAMBAHAN, baca(c, TAMBAHAN) + a)
        pasang(c)
    }

    @Synchronized
    fun pasang(c: Context) {
        val am = c.getSystemService(AlarmManager::class.java)
        val kini = System.currentTimeMillis()
        val sisa = (saring(c, DAFTAR) { it.at > kini } + saring(c, TAMBAHAN) { it.at > kini })
            .sortedBy { it.at }
        for (i in 0 until SLOT) {
            val a = sisa.getOrNull(i)
            val intent = Intent(c, AlarmReceiver::class.java).setAction("alarm.$i")
            if (a != null) intent.putExtra("alarm", a.json().toString())
            val pi = PendingIntent.getBroadcast(
                c, i, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            if (a == null) {
                am.cancel(pi)
                continue
            }
            if (Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()) {
                val buka = PendingIntent.getActivity(
                    c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
                )
                am.setAlarmClock(AlarmManager.AlarmClockInfo(a.at, buka), pi)
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, a.at, pi)
            }
        }
    }

    /** Dipanggil tombol "Sudah sholat" di alarm. Dart membacanya saat aplikasi dibuka. */
    fun catat(c: Context, a: Alarm) {
        val status = if (a.jenis == "ulang") "dalam" else "awal"
        val p = pref(c)
        synchronized(this) {
            val arr = JSONArray(p.getString("catatan", "[]"))
            arr.put(JSONObject().put("tanggal", a.tanggal).put("waktu", a.waktu).put("status", status))
            p.edit().putString("catatan", arr.toString()).commit()
        }
        saring(c, DAFTAR) { it.tanggal != a.tanggal || it.waktu != a.waktu }
        batalTunda(c, a.tanggal, a.waktu)
    }

    /** Sholatnya sudah dicatat, jadi alarm yang ditunda untuk waktu itu tidak perlu bunyi. */
    fun batalTunda(c: Context, tanggal: String, waktu: Int) {
        saring(c, TAMBAHAN) { it.tanggal != tanggal || it.waktu != waktu }
        pasang(c)
    }

    fun ambilCatatan(c: Context): String = synchronized(this) {
        val s = pref(c).getString("catatan", "[]")!!
        pref(c).edit().remove("catatan").commit()
        s
    }

    fun azanUri(c: Context): String? = pref(c).getString("azan", null)

    fun simpanAzan(c: Context, uri: String, nama: String) =
        pref(c).edit().putString("azan", uri).putString("azanNama", nama).commit()

    /** Kembali ke azan bawaan. */
    fun hapusAzan(c: Context) = pref(c).edit().remove("azan").remove("azanNama").commit()

    fun namaAzan(c: Context): String? = pref(c).getString("azanNama", null)
}

object Notif {
    const val ALARM = "alarm"
    const val PENGINGAT = "pengingat"
    const val ID_ALARM = 1
    const val ID_PENGINGAT = 2

    fun saluran(c: Context) {
        val nm = c.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(ALARM, "Alarm sholat", NotificationManager.IMPORTANCE_HIGH).apply {
                // Suara dan getarnya diputar AlarmService, bukan notifikasinya.
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            },
        )
        nm.createNotificationChannel(
            NotificationChannel(PENGINGAT, "Pengingat", NotificationManager.IMPORTANCE_HIGH),
        )
    }

    fun aksi(c: Context, a: Alarm, aksi: String): PendingIntent = PendingIntent.getBroadcast(
        // Kode beda tiap alarm, supaya tombol notifikasi lama tidak mencatat waktu yang baru.
        c, "${a.tanggal}/${a.waktu}/${a.jenis}".hashCode(),
        Intent(c, AksiReceiver::class.java).setAction(aksi).putExtra("alarm", a.json().toString()),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
