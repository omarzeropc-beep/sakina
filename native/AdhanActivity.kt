package com.omarhussein.sakina

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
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

/** شاشة وقت الصلاة. */
class AdhanActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val gold = Color.parseColor("#E8C77A")
        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        fun label(value: String, size: Float, color: Int) = TextView(this).apply {
            text = value
            textSize = size
            setTextColor(color)
            gravity = Gravity.CENTER
            setPadding(0, dp(10), 0, dp(10))
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(dp(32), dp(32), dp(32), dp(32))
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#12604F"), Color.parseColor("#041A1C"))
            )
        }
        root.addView(ImageView(this).apply { setImageResource(applicationInfo.icon) },
            LinearLayout.LayoutParams(dp(130), dp(130)))
        root.addView(label(intent.getStringExtra("title") ?: "", 28f, Color.WHITE))
        root.addView(label(intent.getStringExtra("body") ?: "", 18f, gold))
        root.addView(Button(this).apply {
            text = "إيقاف الصوت وإغلاق"
            textSize = 18f
            setOnClickListener {
                silence()
                finish()
            }
        })
        setContentView(root)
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
