package com.omarhussein.sakina

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.os.Bundle
import android.view.Gravity
import android.widget.FrameLayout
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
        for (type in widgetClasses) {
            val widget = type.getDeclaredConstructor().newInstance()
            val holder = FrameLayout(this)
            holder.addView(widget.build(this, null).apply(this, holder))
            column.addView(
                holder,
                LinearLayout.LayoutParams(dp(widget.width), dp(widget.height))
                    .apply { topMargin = dp(10) }
            )
        }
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
