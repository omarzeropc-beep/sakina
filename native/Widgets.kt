package com.omarhussein.sakina

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

abstract class SakinaWidget(private val layout: Int) : AppWidgetProvider() {
    abstract fun text(city: String, day: JSONObject, tomorrow: JSONObject?): Pair<String, String>

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val raw = context
            .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.widget_data", null)
        var content = "سكينة" to "افتح التطبيق لتحديث البيانات"
        if (raw != null) {
            val data = JSONObject(raw)
            val days = data.getJSONObject("days")
            val calendar = Calendar.getInstance()
            fun key() = "${calendar.get(Calendar.YEAR)}-" +
                "${calendar.get(Calendar.MONTH) + 1}-${calendar.get(Calendar.DAY_OF_MONTH)}"
            val today = days.optJSONObject(key())
            calendar.add(Calendar.DAY_OF_MONTH, 1)
            if (today != null) {
                content = text(data.getString("city"), today, days.optJSONObject(key()))
            }
        }
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        for (id in ids) {
            val views = RemoteViews(context.packageName, layout)
            views.setTextViewText(R.id.title, content.first)
            views.setTextViewText(R.id.body, content.second)
            views.setOnClickPendingIntent(R.id.root, open)
            manager.updateAppWidget(id, views)
        }
    }
}

private fun nextPrayer(day: JSONObject, tomorrow: JSONObject?): String {
    val now = System.currentTimeMillis()
    for (source in listOfNotNull(day, tomorrow)) {
        val prayers = source.getJSONArray("prayers")
        for (i in 0 until prayers.length()) {
            val p = prayers.getJSONArray(i)
            if (p.getString(0) != "الشروق" && p.getLong(2) > now) {
                return "${p.getString(0)} ${p.getString(1)}"
            }
        }
    }
    return ""
}

class PrayerWidget : SakinaWidget(R.layout.widget_prayer) {
    override fun text(city: String, day: JSONObject, tomorrow: JSONObject?): Pair<String, String> {
        val prayers = day.getJSONArray("prayers")
        val lines = (0 until prayers.length()).joinToString("\n") {
            val p = prayers.getJSONArray(it)
            "${p.getString(0)}   ${p.getString(1)}"
        }
        return "$city • القادمة: ${nextPrayer(day, tomorrow)}" to lines
    }
}

class NextPrayerWidget : SakinaWidget(R.layout.widget_next) {
    override fun text(city: String, day: JSONObject, tomorrow: JSONObject?) =
        nextPrayer(day, tomorrow) to city
}

class DateWidget : SakinaWidget(R.layout.widget_date) {
    override fun text(city: String, day: JSONObject, tomorrow: JSONObject?) =
        day.getString("hijri") to "${day.getString("weekday")} • ${day.getString("greg")}"
}

class HadithWidget : SakinaWidget(R.layout.widget_hadith) {
    override fun text(city: String, day: JSONObject, tomorrow: JSONObject?) =
        "حديث اليوم" to day.getString("hadith")
}

class RadioWidget : SakinaWidget(R.layout.widget_radio) {
    override fun text(city: String, day: JSONObject, tomorrow: JSONObject?) =
        "إذاعة القرآن الكريم" to "اضغط لفتح التطبيق"
}
