package com.omarhussein.sakina

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import java.io.File

/** يرسم كل الودجيت في صورة واحدة لمراجعة التصميم. */
class WidgetPreviewActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setBackgroundColor(Color.parseColor("#B0B0B0"))
        }
        val prefs = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        fun add(bitmap: Bitmap) = column.addView(
            ImageView(this).apply { setImageBitmap(bitmap) },
            LinearLayout.LayoutParams(bitmap.width, bitmap.height).apply { topMargin = dp(10) }
        )
        for (type in widgetClasses) add(renderWidget(this, type.simpleName))
        prefs.edit().putBoolean("flutter.widget_hindi", true).commit()
        for (name in listOf("GridPrayerWidget", "SidePrayerWidget")) add(renderWidget(this, name))
        prefs.edit().remove("flutter.widget_hindi").commit()
        setContentView(ScrollView(this).apply { addView(column) })
        column.postDelayed({
            val bitmap = Bitmap.createBitmap(column.width, column.height, Bitmap.Config.ARGB_8888)
            column.draw(Canvas(bitmap))
            File(filesDir, "widgets.png").outputStream().use {
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)
            }
        }, 4000)
    }
}
