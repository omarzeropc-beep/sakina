package com.omarhussein.sakina

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

fun updateAllWidgets(context: Context) {
    val manager = AppWidgetManager.getInstance(context)
    listOf(
        PrayerWidget::class.java, NextPrayerWidget::class.java,
        DateWidget::class.java, HadithWidget::class.java, RadioWidget::class.java
    ).forEach {
        val ids = manager.getAppWidgetIds(ComponentName(context, it))
        context.sendBroadcast(
            Intent(context, it)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        )
    }
}

class Prayer(val name: String, val time: String, val at: Long)

class Day(val city: String, val today: JSONObject, private val tomorrow: JSONObject?) {
    fun prayers(source: JSONObject = today): List<Prayer> {
        val list = source.getJSONArray("prayers")
        return (0 until list.length()).map {
            val p = list.getJSONArray(it)
            Prayer(p.getString(0), p.getString(1), p.getLong(2))
        }
    }

    val next: Prayer?
        get() = (prayers() + (tomorrow?.let { prayers(it) } ?: emptyList()))
            .firstOrNull { it.name != "الشروق" && it.at > System.currentTimeMillis() }
}

private fun load(context: Context): Day? {
    val raw = context
        .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        .getString("flutter.widget_data", null) ?: return null
    val data = JSONObject(raw)
    val days = data.getJSONObject("days")
    val calendar = Calendar.getInstance()
    fun key() = "${calendar.get(Calendar.YEAR)}-" +
        "${calendar.get(Calendar.MONTH) + 1}-${calendar.get(Calendar.DAY_OF_MONTH)}"
    val today = days.optJSONObject(key()) ?: return null
    calendar.add(Calendar.DAY_OF_MONTH, 1)
    return Day(data.getString("city"), today, days.optJSONObject(key()))
}

abstract class SakinaWidget(private val layout: Int) : AppWidgetProvider() {
    abstract fun bind(views: RemoteViews, day: Day)

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val day = load(context)
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        for (id in ids) {
            val views = RemoteViews(context.packageName, layout)
            if (day != null) bind(views, day)
            val backgrounds = intArrayOf(
                R.drawable.widget_bg_0, R.drawable.widget_bg_1, R.drawable.widget_bg_2,
                R.drawable.widget_bg_3, R.drawable.widget_bg_4
            )
            val color = context
                .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getLong("flutter.widget_color", 0L).toInt()
            views.setInt(R.id.root, "setBackgroundResource", backgrounds[color.coerceIn(0, 4)])
            views.setOnClickPendingIntent(R.id.root, open)
            manager.updateAppWidget(id, views)
        }
    }
}

private fun countdown(views: RemoteViews, at: Long) {
    val base = SystemClock.elapsedRealtime() + (at - System.currentTimeMillis())
    views.setChronometer(R.id.countdown, base, null, true)
    views.setChronometerCountDown(R.id.countdown, true)
}

class PrayerWidget : SakinaWidget(R.layout.widget_prayer) {
    override fun bind(views: RemoteViews, day: Day) {
        val next = day.next
        views.setTextViewText(R.id.city, day.city)
        views.setTextViewText(R.id.date, day.today.getString("hijri"))
        if (next != null) {
            views.setTextViewText(R.id.title, "${next.name}  ${next.time}")
            countdown(views, next.at)
        }
        val cells = listOf(R.id.p0, R.id.p1, R.id.p2, R.id.p3, R.id.p4)
        day.prayers().filter { it.name != "الشروق" }.zip(cells).forEach { (p, cell) ->
            views.setTextViewText(cell, "${p.name}\n${p.time}")
            views.setInt(
                cell, "setBackgroundResource",
                if (p.name == next?.name) R.drawable.widget_active else 0
            )
        }
    }
}

class NextPrayerWidget : SakinaWidget(R.layout.widget_next) {
    override fun bind(views: RemoteViews, day: Day) {
        val next = day.next ?: return
        views.setTextViewText(R.id.title, next.name)
        views.setTextViewText(R.id.body, next.time)
        countdown(views, next.at)
    }
}

class DateWidget : SakinaWidget(R.layout.widget_date) {
    override fun bind(views: RemoteViews, day: Day) {
        views.setTextViewText(R.id.title, day.today.getString("weekday"))
        views.setTextViewText(R.id.body, day.today.getString("hijri"))
        views.setTextViewText(R.id.date, day.today.getString("greg"))
    }
}

class HadithWidget : SakinaWidget(R.layout.widget_hadith) {
    override fun bind(views: RemoteViews, day: Day) {
        views.setTextViewText(R.id.body, day.today.getString("hadith"))
    }
}

class RadioWidget : SakinaWidget(R.layout.widget_radio) {
    override fun bind(views: RemoteViews, day: Day) {}
}
