package id.sobatsetapak.sobat_setapak

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val a = Alarm.dari(i)
        // Pasang yang berikutnya dulu, supaya rangkaiannya tidak putus kalau yang ini gagal.
        Jadwal.pasang(c)
        if (a == null) return
        // Alarm yang telat jauh (misalnya HP sempat mati) tidak dibunyikan.
        if (System.currentTimeMillis() - a.at > 15 * 60_000) return
        Notif.saluran(c)
        if (a.jenis == "masuk") {
            c.getSystemService(NotificationManager::class.java).cancel(Notif.ID_PENGINGAT)
            c.startForegroundService(
                Intent(c, AlarmService::class.java).putExtra("alarm", a.json().toString()),
            )
            return
        }
        val buka = PendingIntent.getActivity(
            c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        val n = Notification.Builder(c, Notif.PENGINGAT)
            .setSmallIcon(R.drawable.ic_notif)
            .setColor(0xFF0F3D33.toInt())
            .setContentTitle(a.nama)
            .setContentText(a.isi)
            .setContentIntent(buka)
            .setAutoCancel(true)
        if (a.jenis == "ulang") {
            n.addAction(Notification.Action.Builder(null, "Sudah sholat", Notif.aksi(c, a, "sudah")).build())
        }
        c.getSystemService(NotificationManager::class.java).notify(
            if (a.jenis == "kebiasaan") 1000 + a.waktu else Notif.ID_PENGINGAT, n.build(),
        )
    }
}

/** Tombol di notifikasi dan di layar alarm. */
class AksiReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val a = Alarm.dari(i) ?: return
        jalankan(c, a, i.action ?: return)
    }

    companion object {
        fun jalankan(c: Context, a: Alarm, aksi: String) {
            c.stopService(Intent(c, AlarmService::class.java))
            c.getSystemService(NotificationManager::class.java).cancel(Notif.ID_PENGINGAT)
            // Alarm percobaan tidak mengubah catatan sholat.
            val coba = a.tanggal.isEmpty()
            when (aksi) {
                "sudah" -> if (!coba) Jadwal.catat(c, a)
                "tunda" -> Jadwal.tambah(c, a.copy(at = System.currentTimeMillis() + 10 * 60_000))
            }
        }
    }
}

/** Alarm Android hilang saat HP dimatikan atau aplikasi diperbarui, jadi dipasang lagi. */
class PulihReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) = Jadwal.pasang(c)
}
