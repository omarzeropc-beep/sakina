package com.omarhussein.sakina

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity() {
    // تحديث الودجيت عند الخروج من التطبيق.
    override fun onStop() {
        super.onStop()
        val manager = AppWidgetManager.getInstance(this)
        listOf(
            PrayerWidget::class.java, NextPrayerWidget::class.java,
            DateWidget::class.java, HadithWidget::class.java, RadioWidget::class.java
        ).forEach {
            val ids = manager.getAppWidgetIds(ComponentName(this, it))
            sendBroadcast(
                Intent(this, it)
                    .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                    .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            )
        }
    }
}
