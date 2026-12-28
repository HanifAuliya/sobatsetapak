package id.sobatsetapak.sobat_setapak

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log

/** Membunyikan alarm sampai dimatikan, azannya selesai, atau batas waktunya habis. */
class AlarmService : Service() {
    private var player: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, flags: Int, startId: Int): Int {
        val a = Alarm.dari(i)
        if (a == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        Notif.saluran(this)
        val layar = PendingIntent.getActivity(
            this, 1,
            Intent(this, AlarmActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                .putExtra("alarm", a.json().toString()),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val n = Notification.Builder(this, Notif.ALARM)
            .setSmallIcon(R.drawable.ic_notif)
            .setColor(0xFF0F3D33.toInt())
            .setContentTitle("${a.nama} ${a.jam}")
            .setContentText(a.isi)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setContentIntent(layar)
            .setFullScreenIntent(layar, true)
            .setDeleteIntent(Notif.aksi(this, a, "matikan"))
            .addAction(Notification.Action.Builder(null, "Sudah sholat", Notif.aksi(this, a, "sudah")).build())
            .addAction(Notification.Action.Builder(null, "Matikan suara", Notif.aksi(this, a, "matikan")).build())
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(Notif.ID_ALARM, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED)
        } else {
            startForeground(Notif.ID_ALARM, n)
        }
        bunyikan(a)
        return START_NOT_STICKY
    }

    private fun bunyikan(a: Alarm) {
        hentikan()
        if (a.suara == "getar") {
            getar()
            handler.postDelayed({ stopSelf() }, 60_000)
            return
        }
        if (a.suara != "azan" || !putarAzan(a.waktu)) {
            if (!putar(bawaan(R.raw.nada), true)) getar()
            handler.postDelayed({ stopSelf() }, 2 * 60_000)
        } else {
            handler.postDelayed({ stopSelf() }, 8 * 60_000)
        }
    }

    /** File pilihan pengguna bisa saja sudah dihapus dari HP, jadi azan bawaan jadi cadangannya. */
    private fun putarAzan(waktu: Int): Boolean {
        val pilihan = Jadwal.azanUri(this)
        if (pilihan != null && putar(Uri.parse(pilihan), false)) return true
        // Azan Subuh punya kalimat tambahan, jadi rekamannya sendiri.
        return putar(bawaan(if (waktu == 0) R.raw.azan_subuh else R.raw.azan), false)
    }

    private fun bawaan(id: Int): Uri = Uri.parse("android.resource://$packageName/$id")

    private fun putar(uri: Uri, ulang: Boolean): Boolean {
        val p = MediaPlayer()
        return try {
            p.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
            p.setDataSource(this, uri)
            p.isLooping = ulang
            p.setOnCompletionListener { stopSelf() }
            p.prepare()
            p.start()
            // Dibaca tool/uji_alarm.sh untuk memastikan rekaman yang benar yang bunyi.
            Log.i("SobatAlarm", "bunyi ${p.duration / 1000} detik")
            player = p
            true
        } catch (e: Exception) {
            p.release()
            false
        }
    }

    @Suppress("DEPRECATION")
    private fun getar() {
        val v = getSystemService(VIBRATOR_SERVICE) as Vibrator
        v.vibrate(
            VibrationEffect.createWaveform(longArrayOf(0, 700, 600), 0),
            AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build(),
        )
    }

    @Suppress("DEPRECATION")
    private fun hentikan() {
        handler.removeCallbacksAndMessages(null)
        player?.release()
        player = null
        (getSystemService(VIBRATOR_SERVICE) as Vibrator).cancel()
    }

    override fun onDestroy() {
        hentikan()
        super.onDestroy()
    }
}
