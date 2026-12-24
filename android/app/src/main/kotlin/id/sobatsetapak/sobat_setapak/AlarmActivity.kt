package id.sobatsetapak.sobat_setapak

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView

/** Layar penuh saat alarm berbunyi. Dibuat tanpa Flutter supaya langsung muncul. */
class AlarmActivity : Activity() {
    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        tampilkan(intent)
    }

    override fun onNewIntent(i: Intent) {
        super.onNewIntent(i)
        tampilkan(i)
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    private fun tampilkan(i: Intent) {
        val a = Alarm.dari(i) ?: return finish()
        val akar = FrameLayout(this)
        akar.addView(Bukit(this))

        val atas = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(84), dp(24), 0)
        }
        atas.addView(teks("Waktunya sholat", 18f, 0xFFCFE3DA.toInt(), false))
        atas.addView(teks(a.nama, if (a.nama.length > 8) 42f else 60f, Color.WHITE, true))
        atas.addView(teks(a.jam, 40f, 0xFFFFC845.toInt(), true))
        akar.addView(atas)

        val bawah = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(24), 0, dp(24), dp(48))
        }
        bawah.addView(tombol("Sudah sholat", 0xFFFFC845.toInt(), 0xFF12332B.toInt(), a, "sudah"))
        val baris = LinearLayout(this).apply { isBaselineAligned = false }
        baris.addView(tombol("Ingatkan 10 menit", Color.WHITE, 0xFF12332B.toInt(), a, "tunda"), sel(0))
        baris.addView(tombol("Matikan suara", null, Color.WHITE, a, "matikan"), sel(dp(10)))
        bawah.addView(baris, LinearLayout.LayoutParams(-1, -2).apply { topMargin = dp(10) })
        akar.addView(bawah, FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM))
        setContentView(akar)
    }

    private fun sel(kiri: Int) = LinearLayout.LayoutParams(0, dp(56), 1f).apply { leftMargin = kiri }

    private fun teks(t: String, sp: Float, warna: Int, tebal: Boolean) = TextView(this).apply {
        text = t
        textSize = sp
        setTextColor(warna)
        gravity = Gravity.CENTER
        if (tebal) typeface = Typeface.DEFAULT_BOLD
    }

    private fun tombol(t: String, latar: Int?, warna: Int, a: Alarm, aksi: String) = Button(this).apply {
        text = t
        isAllCaps = false
        textSize = if (aksi == "sudah") 17f else 15f
        typeface = Typeface.DEFAULT_BOLD
        setTextColor(warna)
        stateListAnimator = null
        minHeight = dp(56)
        setPadding(dp(8), 0, dp(8), 0)
        background = GradientDrawable().apply {
            cornerRadius = dp(28).toFloat()
            if (latar != null) setColor(latar) else setStroke(dp(2), 0xFFCFE3DA.toInt())
        }
        setOnClickListener {
            AksiReceiver.jalankan(this@AlarmActivity, a, aksi)
            finish()
        }
    }

    private class Bukit(c: Context) : View(c) {
        private val cat = Paint(Paint.ANTI_ALIAS_FLAG)

        override fun onDraw(k: Canvas) {
            k.drawColor(0xFF0F3D33.toInt())
            k.scale(width / 390f, height / 844f)
            cat.color = 0xFFF2805A.toInt()
            k.drawCircle(195f, 452f, 86f, cat)
            cat.color = 0xFF1B5C4A.toInt()
            k.drawPath(Path().apply {
                moveTo(0f, 470f); cubicTo(90f, 450f, 170f, 430f, 250f, 434f)
                cubicTo(310f, 438f, 350f, 460f, 390f, 470f); lineTo(390f, 844f); lineTo(0f, 844f); close()
            }, cat)
            cat.color = 0xFF0F3D33.toInt()
            k.drawPath(Path().apply {
                moveTo(0f, 610f); cubicTo(120f, 570f, 260f, 590f, 390f, 550f)
                lineTo(390f, 844f); lineTo(0f, 844f); close()
            }, cat)
        }
    }
}
