package com.omarhussein.sakina

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView

// ألوان الشاشة بنفس ترتيبها في صفحة الاختيار.
private val ADHAN_COLORS = listOf(
    "#12604F" to "#041A1C", "#1D4E89" to "#050F22", "#4B2E83" to "#12082A",
    "#8A5A2B" to "#231204", "#8E2746" to "#23040F", "#2B2B2B" to "#000000"
)

/** خلفية الشاشة: 0 كلاسيكي، 1 المحراب، 2 الليل، 3 الزخرفة. */
private class AdhanBackground(context: Context, val style: Int, val color: Int) : View(context) {
    override fun onDraw(canvas: Canvas) {
        val w = width.toFloat()
        val h = height.toFloat()
        val colors = ADHAN_COLORS[color.coerceIn(0, ADHAN_COLORS.size - 1)]
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.shader = LinearGradient(
            0f, 0f, 0f, h, Color.parseColor(colors.first), Color.parseColor(colors.second),
            Shader.TileMode.CLAMP
        )
        canvas.drawRect(0f, 0f, w, h, paint)
        paint.shader = null
        val gold = Color.parseColor("#E8C77A")
        paint.color = gold
        when (style) {
            1 -> {
                paint.style = Paint.Style.STROKE
                for ((inset, alpha) in listOf(0.05f to 220, 0.085f to 110)) {
                    val l = w * inset
                    val r = w - l
                    val top = h * (inset * 0.8f + 0.02f)
                    val shoulder = top + h * 0.17f
                    val path = Path()
                    path.moveTo(l, h - l)
                    path.lineTo(l, shoulder)
                    path.cubicTo(l, top + h * 0.06f, w * 0.35f, top + h * 0.05f, w / 2, top)
                    path.cubicTo(w * 0.65f, top + h * 0.05f, r, top + h * 0.06f, r, shoulder)
                    path.lineTo(r, h - l)
                    path.close()
                    paint.strokeWidth = w * 0.006f
                    paint.alpha = alpha
                    canvas.drawPath(path, paint)
                }
            }
            2 -> {
                for (i in 0 until 60) {
                    paint.alpha = 60 + (i * 37) % 180
                    canvas.drawCircle(
                        (i * 137.5f * w / 360f) % w, (i * 89.3f * h / 760f) % (h * 0.75f),
                        w * (0.002f + (i % 3) * 0.0015f), paint
                    )
                }
                paint.alpha = 255
                canvas.drawCircle(w * 0.2f, h * 0.12f, w * 0.09f, paint)
                paint.color = Color.parseColor(colors.first)
                canvas.drawCircle(w * 0.235f, h * 0.106f, w * 0.082f, paint)
                // ظل مسجد
                paint.color = Color.argb(150, 0, 0, 0)
                canvas.drawRect(0f, h * 0.92f, w, h, paint)
                canvas.drawCircle(w * 0.5f, h * 0.92f, w * 0.2f, paint)
                canvas.drawCircle(w * 0.2f, h * 0.92f, w * 0.1f, paint)
                canvas.drawCircle(w * 0.8f, h * 0.92f, w * 0.1f, paint)
                for (x in listOf(0.06f, 0.93f)) {
                    canvas.drawRect(w * x - w * 0.015f, h * 0.76f, w * x + w * 0.015f, h, paint)
                    canvas.drawCircle(w * x, h * 0.76f, w * 0.025f, paint)
                }
            }
            3 -> {
                paint.style = Paint.Style.STROKE
                paint.strokeWidth = w * 0.003f
                paint.alpha = 55
                val step = w / 5
                val half = step * 0.28f
                var y = step / 2
                while (y < h) {
                    var x = step / 2
                    while (x < w) {
                        canvas.drawRect(x - half, y - half, x + half, y + half, paint)
                        canvas.save()
                        canvas.rotate(45f, x, y)
                        canvas.drawRect(x - half, y - half, x + half, y + half, paint)
                        canvas.restore()
                        x += step
                    }
                    y += step
                }
            }
            else -> {
                paint.alpha = 28
                canvas.drawCircle(w / 2, h * 0.33f, w * 0.42f, paint)
                canvas.drawCircle(w / 2, h * 0.33f, w * 0.3f, paint)
            }
        }
    }
}

fun adhanView(
    context: Context, style: Int, color: Int, title: String, body: String, stop: () -> Unit
): View {
    val gold = Color.parseColor("#E8C77A")
    val density = context.resources.displayMetrics.density
    fun dp(value: Int) = (value * density).toInt()
    fun label(value: String, size: Float, textColor: Int) = TextView(context).apply {
        text = value
        textSize = size
        setTextColor(textColor)
        gravity = Gravity.CENTER
        setPadding(0, dp(10), 0, dp(10))
    }
    val column = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        layoutDirection = View.LAYOUT_DIRECTION_RTL
        setPadding(dp(40), dp(32), dp(40), dp(32))
    }
    column.addView(
        ImageView(context).apply { setImageResource(context.applicationInfo.icon) },
        LinearLayout.LayoutParams(dp(130), dp(130))
    )
    column.addView(label(title, 28f, Color.WHITE))
    column.addView(label(body, 18f, gold))
    column.addView(Button(context).apply {
        text = "إيقاف الصوت وإغلاق"
        textSize = 18f
        setOnClickListener { stop() }
    })
    return android.widget.FrameLayout(context).apply {
        addView(AdhanBackground(context, style, color), -1, -1)
        addView(column, -1, -1)
    }
}

/** شاشة وقت الصلاة. */
class AdhanActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        setContentView(
            adhanView(
                this,
                prefs.getLong("flutter.adhan_style", 0L).toInt(),
                prefs.getLong("flutter.adhan_color", 0L).toInt(),
                intent.getStringExtra("title") ?: "",
                intent.getStringExtra("body") ?: ""
            ) {
                silence()
                finish()
            }
        )
    }

    private fun silence() {
        stopService(Intent(this, AdhanService::class.java))
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            silence()
            return true
        }
        return super.onKeyDown(keyCode, event)
    }
}
