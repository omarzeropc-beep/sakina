package com.omarhussein.sakina

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import org.json.JSONArray

/** جدولة التنبيهات بمنبه النظام. */
object Alarms {
    private const val PREFS = "sakina_alarms"

    private fun pending(context: Context, id: Int, intent: Intent) =
        PendingIntent.getBroadcast(
            context, id, intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

    fun schedule(context: Context, json: String) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val manager = context.getSystemService(AlarmManager::class.java)
        val old = JSONArray(prefs.getString("items", "[]"))
        for (i in 0 until old.length()) {
            manager.cancel(pending(context, i, Intent(context, AlarmReceiver::class.java)))
        }
        prefs.edit().putString("items", json).apply()
        apply(context)
    }

    fun apply(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val manager = context.getSystemService(AlarmManager::class.java)
        val items = JSONArray(prefs.getString("items", "[]"))
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        for (i in 0 until items.length()) {
            val item = items.getJSONObject(i)
            val at = item.getLong("at")
            if (at <= System.currentTimeMillis()) continue
            val intent = Intent(context, AlarmReceiver::class.java)
                .putExtra("title", item.getString("title"))
                .putExtra("body", item.getString("body"))
                .putExtra("sound", item.optString("sound"))
            val operation = pending(context, i, intent)
            if (!exact) {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, operation)
            } else if (item.optBoolean("adhan")) {
                val open = PendingIntent.getActivity(
                    context, 0, Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_IMMUTABLE
                )
                manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, open), operation)
            } else {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, operation)
            }
        }
    }

    fun play(context: Context, title: String, body: String, sound: String) {
        val intent = Intent(context, AdhanService::class.java)
            .putExtra("title", title)
            .putExtra("body", body)
            .putExtra("sound", sound)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
    }
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Alarms.play(
            context,
            intent.getStringExtra("title") ?: "سكينة",
            intent.getStringExtra("body") ?: "",
            intent.getStringExtra("sound") ?: ""
        )
        updateAllWidgets(context)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Alarms.apply(context)
        updateAllWidgets(context)
    }
}

/** يشغل الأذان كاملاً حتى والتطبيق مغلق. */
class AdhanService : Service() {
    private var player: MediaPlayer? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == "stop") {
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent.getStringExtra("title") ?: "سكينة"
        val body = intent.getStringExtra("body") ?: ""
        val sound = intent.getStringExtra("sound") ?: ""
        val notification = notification(title, body, true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(1, notification)
        }
        start(sound, title, body)
        return START_NOT_STICKY
    }

    private fun uri(sound: String): Uri? {
        if (sound.startsWith("content:")) return Uri.parse(sound)
        if (sound.isEmpty()) return null
        val id = resources.getIdentifier(sound, "raw", packageName)
        return if (id == 0) null else Uri.parse("android.resource://$packageName/$id")
    }

    private fun start(sound: String, title: String, body: String) {
        player?.release()
        player = null
        val custom = uri(sound)
        val source = custom ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(
                            if (custom == null) AudioAttributes.USAGE_NOTIFICATION
                            else AudioAttributes.USAGE_ALARM
                        )
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(applicationContext, source)
                setOnCompletionListener { finish(title, body) }
                prepare()
                start()
            }
        } catch (e: Exception) {
            finish(title, "$body • تعذر تشغيل الصوت")
        }
    }

    private fun finish(title: String, body: String) {
        stopForeground(STOP_FOREGROUND_REMOVE)
        getSystemService(NotificationManager::class.java)
            .notify(2, notification(title, body, false))
        stopSelf()
    }

    private fun notification(title: String, body: String, playing: Boolean): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "sakina_adhan", "الأذان والتذكيرات", NotificationManager.IMPORTANCE_HIGH
            )
            channel.setSound(null, null)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
            Notification.Builder(this, "sakina_adhan")
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val stop = PendingIntent.getService(
            this, 0, Intent(this, AdhanService::class.java).setAction("stop"),
            PendingIntent.FLAG_IMMUTABLE
        )
        builder.setSmallIcon(applicationInfo.icon)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
        if (playing) {
            // سحب الإشعار أو زر الإيقاف يوقف الصوت.
            builder.setDeleteIntent(stop)
            @Suppress("DEPRECATION")
            builder.addAction(0, "إيقاف", stop)
        }
        return builder.build()
    }

    override fun onDestroy() {
        player?.release()
        player = null
        super.onDestroy()
    }
}
