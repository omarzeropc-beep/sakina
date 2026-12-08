package com.omarhussein.sakina

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.os.Bundle
import android.os.SystemClock
import android.util.TypedValue
import android.text.format.DateFormat
import android.widget.FrameLayout
import java.text.DecimalFormatSymbols
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Calendar

val widgetClasses = listOf(
    PrayerWidget::class.java, NextPrayerWidget::class.java, PrayerListWidget::class.java,
    PrayerStripWidget::class.java, AnalogPrayerWidget::class.java, ArchPrayerWidget::class.java,
    GridPrayerWidget::class.java, SidePrayerWidget::class.java,
    DateWidget::class.java, HadithWidget::class.java, RadioWidget::class.java
)

private fun hindi(context: Context) =
    flutterPrefs(context).getBoolean("flutter.widget_hindi", false)

/** يحول الأرقام إلى الشكل الذي اختاره المستخدم: 123 أو ١٢٣. */
fun digits(context: Context, text: String): String {
    val toHindi = hindi(context)
    return String(CharArray(text.length) {
        val c = text[it]
        when {
            toHindi && c in '0'..'9' -> '٠' + (c - '0')
            !toHindi && c in '٠'..'٩' -> '0' + (c - '٠')
            else -> c
        }
    })
}

private fun RemoteViews.text(context: Context, id: Int, value: String) =
    setTextViewText(id, digits(context, value))

/** ساعة النظام تكتب بأرقام لغة الهاتف، فإن خالفت الاختيار نكتبها نحن. */
private fun manualDigits(context: Context) =
    DecimalFormatSymbols.getInstance(Locale.getDefault()).zeroDigit !=
        (if (hindi(context)) '٠' else '0')

private fun writeClock(context: Context, views: RemoteViews, manual: Boolean, next: Prayer?) {
    views.setViewVisibility(R.id.clock, if (manual) View.GONE else View.VISIBLE)
    views.setViewVisibility(R.id.clock_t, if (manual) View.VISIBLE else View.GONE)
    views.setViewVisibility(R.id.countdown, if (manual) View.GONE else View.VISIBLE)
    views.setViewVisibility(R.id.countdown_t, if (manual) View.VISIBLE else View.GONE)
    if (!manual) return
    val format = if (DateFormat.is24HourFormat(context)) "HH:mm" else "h:mm"
    views.text(context, R.id.clock_t, SimpleDateFormat(format, Locale.US).format(Date()))
    if (next != null) {
        val minutes = (next.at - System.currentTimeMillis() + 59_999) / 60_000
        views.text(
            context, R.id.countdown_t,
            "باقي %d:%02d".format(Locale.US, minutes / 60, minutes % 60)
        )
    }
}

/** يرسم الودجيت بشكلها الحقيقي لمعاينتها داخل التطبيق. */
fun renderWidget(context: Context, name: String): Bitmap {
    val type = widgetClasses.first { it.simpleName == name }
    val widget = type.getDeclaredConstructor().newInstance()
    val view = widget.build(context, null, true).apply(context, FrameLayout(context))
    val density = context.resources.displayMetrics.density
    return snapshot(view, (widget.width * density).toInt(), (widget.height * density).toInt())
}

fun snapshot(view: View, width: Int, height: Int): Bitmap {
    view.measure(
        View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
        View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY)
    )
    view.layout(0, 0, width, height)
    return Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        .also { view.draw(Canvas(it)) }
}

fun updateAllWidgets(context: Context) {
    val manager = AppWidgetManager.getInstance(context)
    widgetClasses.forEach {
        val ids = manager.getAppWidgetIds(ComponentName(context, it))
        context.sendBroadcast(
            Intent(context, it)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        )
    }
}

/** يحدّث الودجيت عند دخول وقت الصلاة التالية. */
class WidgetRefresh : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = updateAllWidgets(context)
}

class Prayer(val name: String, val time: String, val at: Long)

class Day(
    val city: String,
    val today: JSONObject,
    private val yesterday: JSONObject?,
    private val tomorrow: JSONObject?
) {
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

    private val passed: Prayer?
        get() = prayers().lastOrNull { it.at <= System.currentTimeMillis() }

    // قبل الفجر ما زلنا في وقت العشاء.
    val period: String get() = passed?.name ?: "العشاء"

    val progress: Int
        get() {
            val end = next?.at ?: return 0
            val start = passed?.at
                ?: yesterday?.let { prayers(it).last().at }
                ?: (prayers().last().at - 86_400_000L)
            if (end <= start) return 0
            return (1000 * (System.currentTimeMillis() - start) / (end - start))
                .toInt().coerceIn(0, 1000)
        }
}

private fun flutterPrefs(context: Context) =
    context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

fun loadDay(context: Context): Day? {
    val raw = flutterPrefs(context).getString("flutter.widget_data", null) ?: return null
    val data = JSONObject(raw)
    val days = data.getJSONObject("days")
    fun day(offset: Int): JSONObject? {
        val c = Calendar.getInstance()
        c.add(Calendar.DAY_OF_MONTH, offset)
        return days.optJSONObject(
            "${c.get(Calendar.YEAR)}-${c.get(Calendar.MONTH) + 1}-${c.get(Calendar.DAY_OF_MONTH)}"
        )
    }
    return Day(data.getString("city"), day(0) ?: return null, day(-1), day(1))
}

private val DARK = Color.parseColor("#2A1B08")

enum class Shape { ROUNDED, SQUIRCLE, LEAF, PILL, CIRCLE, ARCH }

/** ألوان الودجيت: ثابتة من اختيار المستخدم، أو تتغير مع وقت الصلاة. */
private fun palette(context: Context, day: Day?): Pair<Int, Int> {
    val prefs = flutterPrefs(context)
    val top = prefs.getLong("flutter.widget_top", 0L).toInt()
    val bottom = prefs.getLong("flutter.widget_bottom", 0L).toInt()
    if (top != 0 && bottom != 0) return top to bottom
    val colors = when (day?.period) {
        "الفجر" -> "#4B4A93" to "#15123A"
        "الشروق" -> "#D9824A" to "#6A2F57"
        "الظهر" -> "#1F83BD" to "#0A365A"
        "العصر" -> "#B9791E" to "#4A2810"
        "المغرب" -> "#B0476C" to "#28134A"
        "العشاء" -> "#1B3A5C" to "#050C1B"
        else -> "#146B5B" to "#061F1B"
    }
    return Color.parseColor(colors.first) to Color.parseColor(colors.second)
}

private fun background(
    shape: Shape, widthDp: Int, heightDp: Int, colors: Pair<Int, Int>, night: Boolean
): Bitmap {
    // حجم محدود حتى لا يتجاوز حد ذاكرة الودجيت.
    val scale = minOf(2f, 560f / maxOf(widthDp, heightDp))
    var w = (widthDp * scale).toInt().coerceAtLeast(40)
    var h = (heightDp * scale).toInt().coerceAtLeast(40)
    if (shape == Shape.CIRCLE) {
        w = minOf(w, h)
        h = w
    }
    val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val wf = w.toFloat()
    val hf = h.toFloat()
    val path = Path()
    val all = RectF(0f, 0f, wf, hf)
    val r = 26 * scale
    when (shape) {
        Shape.ROUNDED -> path.addRoundRect(all, r, r, Path.Direction.CW)
        Shape.SQUIRCLE -> {
            val c = minOf(wf, hf) * 0.32f
            path.addRoundRect(all, c, c, Path.Direction.CW)
        }
        Shape.LEAF -> {
            val big = minOf(wf, hf) * 0.28f
            val small = 8 * scale
            path.addRoundRect(
                all, floatArrayOf(big, big, small, small, big, big, small, small),
                Path.Direction.CW
            )
        }
        Shape.PILL -> path.addRoundRect(all, hf / 2, hf / 2, Path.Direction.CW)
        Shape.CIRCLE -> path.addCircle(wf / 2, hf / 2, wf / 2, Path.Direction.CW)
        Shape.ARCH -> {
            val shoulder = minOf(hf * 0.28f, wf * 0.45f)
            val corner = 20 * scale
            path.moveTo(0f, shoulder)
            path.cubicTo(0f, shoulder * 0.35f, wf * 0.35f, shoulder * 0.28f, wf / 2, 0f)
            path.cubicTo(wf * 0.65f, shoulder * 0.28f, wf, shoulder * 0.35f, wf, shoulder)
            path.lineTo(wf, hf - corner)
            path.quadTo(wf, hf, wf - corner, hf)
            path.lineTo(corner, hf)
            path.quadTo(0f, hf, 0f, hf - corner)
            path.close()
        }
    }
    val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    paint.shader = LinearGradient(0f, 0f, wf * 0.6f, hf, colors.first, colors.second, Shader.TileMode.CLAMP)
    canvas.drawPath(path, paint)

    // الزخارف داخل الشكل فقط.
    paint.shader = null
    paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_ATOP)
    paint.color = Color.argb(34, 255, 255, 255)
    if (night) {
        val points = listOf(.08f to .18f, .22f to .08f, .4f to .22f, .67f to .1f, .9f to .3f, .55f to .05f)
        for ((x, y) in points) canvas.drawCircle(wf * x, hf * y, 1.6f * scale, paint)
    } else {
        canvas.drawCircle(wf * 0.12f, hf * 0.1f, minOf(wf, hf) * 0.22f, paint)
    }
    // ظل مسجد في الأسفل
    paint.color = Color.argb(28, 255, 255, 255)
    val unit = minOf(wf, hf * 1.6f) * 0.5f
    val base = hf
    canvas.drawRect(0f, base - unit * 0.12f, unit, base, paint)
    canvas.drawCircle(unit * 0.5f, base - unit * 0.12f, unit * 0.24f, paint)
    canvas.drawCircle(unit * 0.18f, base - unit * 0.12f, unit * 0.1f, paint)
    canvas.drawCircle(unit * 0.82f, base - unit * 0.12f, unit * 0.1f, paint)
    canvas.drawRect(unit * 1.04f, base - unit * 0.55f, unit * 1.09f, base, paint)
    canvas.drawCircle(unit * 1.065f, base - unit * 0.57f, unit * 0.045f, paint)

    // توهج دافئ أعلى الركن
    val alpha = Color.alpha(colors.first)
    paint.shader = RadialGradient(
        wf * 0.88f, hf * 0.05f, maxOf(wf, hf) * 0.7f,
        Color.argb(70 * alpha / 255, 255, 226, 160), Color.TRANSPARENT, Shader.TileMode.CLAMP
    )
    canvas.drawRect(all, paint)
    paint.shader = null

    // نقش النجمة الثمانية
    paint.style = Paint.Style.STROKE
    paint.strokeWidth = 1.2f * scale
    paint.color = Color.argb(26, 255, 226, 160)
    val step = 46 * scale
    val half = 11 * scale
    var y = step / 2
    while (y < hf) {
        var x = step / 2
        while (x < wf) {
            canvas.drawRect(x - half, y - half, x + half, y + half, paint)
            canvas.save()
            canvas.rotate(45f, x, y)
            canvas.drawRect(x - half, y - half, x + half, y + half, paint)
            canvas.restore()
            x += step
        }
        y += step
    }

    // إطار ذهبي رفيع
    paint.style = Paint.Style.STROKE
    paint.strokeWidth = 3 * scale
    paint.color = Color.argb(120, 255, 226, 160)
    canvas.drawPath(path, paint)
    return bitmap
}

abstract class SakinaWidget(
    private val layout: Int,
    private val shape: Shape,
    val width: Int,
    val height: Int
) : AppWidgetProvider() {
    abstract fun bind(context: Context, views: RemoteViews, day: Day)

    open fun click(context: Context, views: RemoteViews) {}

    /** أحجام النصوص عند المقاس الأصلي، وتكبر أو تصغر مع حجم الودجيت. */
    open val texts: List<Pair<Int, Float>> = emptyList()

    /** هل في الودجيت ساعة أو عداد؟ */
    open val clocked = false

    fun build(context: Context, options: Bundle?, preview: Boolean = false): RemoteViews {
        val day = loadDay(context)
        val views = RemoteViews(context.packageName, layout)
        val w = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val h = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
        val night = day?.period in listOf("العشاء", "الفجر", "المغرب")
        views.setImageViewBitmap(
            R.id.bg,
            background(
                shape, if (w > 0) w else width, if (h > 0) h else height,
                palette(context, day), night
            )
        )
        views.setOnClickPendingIntent(
            R.id.root,
            PendingIntent.getActivity(
                context, 0, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
        )
        if (w > 0 && h > 0) {
            val factor = minOf(w.toFloat() / width, h.toFloat() / height).coerceIn(0.75f, 1.8f)
            for ((id, size) in texts) {
                views.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_SP, size * factor)
            }
        }
        if (day != null) bind(context, views, day)
        if (clocked) {
            // المعاينة ترسم خارج الشاشة فلا تعمل فيها ساعة النظام.
            writeClock(context, views, preview || manualDigits(context), day?.next)
        }
        click(context, views)
        return views
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) {
            manager.updateAppWidget(id, build(context, manager.getAppWidgetOptions(id)))
        }
        val next = loadDay(context)?.next ?: return
        if (ids.isEmpty()) return
        val alarms = context.getSystemService(AlarmManager::class.java)
        val refresh = PendingIntent.getBroadcast(
            context, 0, Intent(context, WidgetRefresh::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        if (manualDigits(context)) {
            // كل دقيقة، ولا يوقظ الهاتف وهو نائم.
            val minute = (System.currentTimeMillis() / 60_000 + 1) * 60_000
            if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) {
                alarms.setExact(AlarmManager.RTC, minute, refresh)
            } else {
                alarms.set(AlarmManager.RTC, minute, refresh)
            }
        } else {
            alarms.set(AlarmManager.RTC, next.at + 1000, refresh)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context, manager: AppWidgetManager, id: Int, options: Bundle
    ) {
        manager.updateAppWidget(id, build(context, options))
    }
}

private fun countdown(views: RemoteViews, at: Long) {
    val base = SystemClock.elapsedRealtime() + (at - System.currentTimeMillis())
    views.setChronometer(R.id.countdown, base, null, true)
    views.setChronometerCountDown(R.id.countdown, true)
}

class PrayerWidget : SakinaWidget(R.layout.widget_prayer, Shape.ROUNDED, 320, 200) {
    override val clocked = true
    override val texts get() = listOf(R.id.clock to 54f, R.id.clock_t to 54f, R.id.city to 13f, R.id.date to 13f, R.id.title to 16f, R.id.countdown to 16f, R.id.countdown_t to 16f, R.id.p0 to 12f, R.id.p1 to 12f, R.id.p2 to 12f, R.id.p3 to 12f, R.id.p4 to 12f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next
        views.text(context, R.id.city, day.city)
        views.text(context, R.id.date, day.today.getString("hijri"))
        if (next != null) {
            views.text(context, R.id.title, "${next.name}  ${next.time}")
            countdown(views, next.at)
        }
        val cells = listOf(R.id.p0, R.id.p1, R.id.p2, R.id.p3, R.id.p4)
        day.prayers().filter { it.name != "الشروق" }.zip(cells).forEach { (p, cell) ->
            views.text(context, cell, "${p.name}\n${p.time}")
            views.setTextColor(cell, if (p.name == next?.name) DARK else Color.WHITE)
            views.setInt(
                cell, "setBackgroundResource",
                if (p.name == next?.name) R.drawable.widget_active else 0
            )
        }
    }
}

class NextPrayerWidget : SakinaWidget(R.layout.widget_next, Shape.SQUIRCLE, 160, 160) {
    override val clocked = true
    override val texts get() = listOf(R.id.clock to 42f, R.id.clock_t to 42f, R.id.title to 18f, R.id.body to 14f, R.id.countdown to 15f, R.id.countdown_t to 15f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next ?: return
        views.text(context, R.id.title, next.name)
        views.text(context, R.id.body, next.time)
        countdown(views, next.at)
    }
}

class PrayerListWidget : SakinaWidget(R.layout.widget_list, Shape.LEAF, 180, 320) {
    override val clocked = true
    override val texts get() = listOf(R.id.clock to 40f, R.id.clock_t to 40f, R.id.date to 11f, R.id.n0 to 14f, R.id.n1 to 14f, R.id.n2 to 14f, R.id.n3 to 14f, R.id.n4 to 14f, R.id.n5 to 14f, R.id.t0 to 14f, R.id.t1 to 14f, R.id.t2 to 14f, R.id.t3 to 14f, R.id.t4 to 14f, R.id.t5 to 14f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next?.name
        views.text(context, R.id.date, day.today.getString("hijri"))
        val rows = listOf(R.id.r0, R.id.r1, R.id.r2, R.id.r3, R.id.r4, R.id.r5)
        val names = listOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4, R.id.n5)
        val times = listOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4, R.id.t5)
        day.prayers().take(6).forEachIndexed { i, p ->
            views.text(context, names[i], p.name)
            views.text(context, times[i], p.time)
            val color = if (p.name == next) DARK else Color.WHITE
            views.setTextColor(names[i], color)
            views.setTextColor(times[i], color)
            views.setInt(
                rows[i], "setBackgroundResource",
                if (p.name == next) R.drawable.widget_active else 0
            )
        }
    }
}

class PrayerStripWidget : SakinaWidget(R.layout.widget_strip, Shape.PILL, 340, 72) {
    override val clocked = true
    override val texts get() = listOf(R.id.clock to 34f, R.id.clock_t to 34f, R.id.title to 16f, R.id.body to 13f, R.id.countdown to 18f, R.id.countdown_t to 18f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next ?: return
        views.text(context, R.id.title, next.name)
        views.text(context, R.id.body, next.time)
        countdown(views, next.at)
    }
}

class AnalogPrayerWidget : SakinaWidget(R.layout.widget_analog, Shape.CIRCLE, 190, 190) {
    override val texts get() = listOf(R.id.title to 13f, R.id.countdown to 12f, R.id.countdown_t to 12f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next ?: return
        views.text(context, R.id.title, "${next.name} ${next.time}")
        countdown(views, next.at)
    }
}

class ArchPrayerWidget : SakinaWidget(R.layout.widget_arch, Shape.ARCH, 220, 250) {
    override val clocked = true
    override val texts get() = listOf(R.id.clock to 48f, R.id.clock_t to 48f, R.id.city to 12f, R.id.title to 23f, R.id.body to 15f, R.id.countdown to 17f, R.id.countdown_t to 17f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next ?: return
        views.text(context, R.id.city, day.city)
        views.text(context, R.id.title, next.name)
        views.text(context, R.id.body, next.time)
        views.setProgressBar(R.id.progress, 1000, day.progress, false)
        countdown(views, next.at)
    }
}

class GridPrayerWidget : SakinaWidget(R.layout.widget_grid, Shape.ROUNDED, 300, 200) {
    private val cells = listOf(R.id.p0, R.id.p1, R.id.p2, R.id.p3, R.id.p4, R.id.p5)
    override val clocked = true
    override val texts get() = listOf(
        R.id.clock to 38f, R.id.clock_t to 38f, R.id.title to 15f,
        R.id.countdown to 14f, R.id.countdown_t to 14f
    ) + cells.map { it to 13f }

    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next
        if (next != null) {
            views.text(context, R.id.title, "${next.name}  ${next.time}")
            countdown(views, next.at)
        }
        day.prayers().take(6).zip(cells).forEach { (p, cell) ->
            val active = p.name == next?.name
            views.text(context, cell, "${p.name}\n${p.time}")
            views.setTextColor(cell, if (active) DARK else Color.WHITE)
            views.setInt(
                cell, "setBackgroundResource",
                if (active) R.drawable.widget_active else R.drawable.widget_cell
            )
        }
    }
}

class SidePrayerWidget : SakinaWidget(R.layout.widget_side, Shape.SQUIRCLE, 320, 150) {
    private val names = listOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4)
    private val times = listOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4)
    override val clocked = true
    override val texts get() = listOf(
        R.id.clock to 44f, R.id.clock_t to 44f, R.id.title to 16f,
        R.id.countdown to 14f, R.id.countdown_t to 14f
    ) + (names + times).map { it to 13f }

    override fun bind(context: Context, views: RemoteViews, day: Day) {
        val next = day.next
        if (next != null) {
            views.text(context, R.id.title, next.name)
            countdown(views, next.at)
        }
        val rows = listOf(R.id.r0, R.id.r1, R.id.r2, R.id.r3, R.id.r4)
        day.prayers().filter { it.name != "الشروق" }.take(5).forEachIndexed { i, p ->
            val color = if (p.name == next?.name) DARK else Color.WHITE
            views.text(context, names[i], p.name)
            views.text(context, times[i], p.time)
            views.setTextColor(names[i], color)
            views.setTextColor(times[i], color)
            views.setInt(
                rows[i], "setBackgroundResource",
                if (p.name == next?.name) R.drawable.widget_active else 0
            )
        }
    }
}

class DateWidget : SakinaWidget(R.layout.widget_date, Shape.ROUNDED, 250, 100) {
    override val texts get() = listOf(R.id.title to 14f, R.id.body to 20f, R.id.date to 13f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        views.text(context, R.id.title, day.today.getString("weekday"))
        views.text(context, R.id.body, day.today.getString("hijri"))
        views.text(context, R.id.date, day.today.getString("greg"))
    }
}

class HadithWidget : SakinaWidget(R.layout.widget_hadith, Shape.ROUNDED, 320, 200) {
    override val texts get() = listOf(R.id.body to 14f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {
        views.text(context, R.id.body, day.today.getString("hadith"))
    }
}

class RadioWidget : SakinaWidget(R.layout.widget_radio, Shape.ROUNDED, 320, 130) {
    override val texts get() = listOf(R.id.title to 15f, R.id.status to 12f)
    override fun bind(context: Context, views: RemoteViews, day: Day) {}

    override fun click(context: Context, views: RemoteViews) {
        views.text(context, R.id.title, RadioService.station(context).first)
        views.text(context, R.id.status, RadioService.status(context))
        views.setImageViewResource(
            R.id.play, if (RadioService.active) R.drawable.ic_pause else R.drawable.ic_play
        )
        // الإيقاف المؤقت لبث مباشر يعني قطعه ثم استئنافه.
        views.setViewVisibility(R.id.stop, View.VISIBLE)
        for ((id, action) in listOf(
            R.id.prev to "prev", R.id.play to "toggle", R.id.next to "next", R.id.stop to "stop"
        )) {
            views.setOnClickPendingIntent(id, RadioService.pending(context, action))
        }
    }
}
