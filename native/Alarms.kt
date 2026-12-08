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
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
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
                .putExtra("adhan", item.optBoolean("adhan"))
                .putExtra("screen", item.optBoolean("screen"))
                .putExtra("quiet", item.optBoolean("quiet"))
                .putExtra("silent", item.optBoolean("silent"))
                .putExtra("salawat", item.optBoolean("salawat"))
                .putExtra("notify", item.optBoolean("notify"))
                .putExtra("vibrate", item.optBoolean("vibrate"))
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

    fun play(context: Context, extras: Bundle) {
        val intent = Intent(context, AdhanService::class.java).putExtras(extras)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent)
        } else {
            context.startService(intent)
        }
    }
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val extras = intent.extras ?: Bundle()
        // «إشعار فقط» لا يحتاج خدمة تشغيل.
        if (extras.getBoolean("notify")) {
            notifyOnly(context, extras)
        } else {
            Alarms.play(context, extras)
        }
        updateAllWidgets(context)
    }
}

private fun openApp(context: Context) = PendingIntent.getActivity(
    context, 2, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE
)

fun vibrate(context: Context) {
    @Suppress("DEPRECATION")
    val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
    val pattern = longArrayOf(0, 500, 250, 500)
    val alarm = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build()
    @Suppress("DEPRECATION")
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1), alarm)
    } else {
        vibrator.vibrate(pattern, -1, alarm)
    }
}

fun notifyOnly(context: Context, extras: Bundle) {
    val manager = context.getSystemService(NotificationManager::class.java)
    val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        manager.createNotificationChannel(
            NotificationChannel("sakina_notify", "إشعارات بدون صوت التطبيق", NotificationManager.IMPORTANCE_HIGH)
        )
        Notification.Builder(context, "sakina_notify")
    } else {
        @Suppress("DEPRECATION")
        Notification.Builder(context).setSound(
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        )
    }
    builder.setSmallIcon(context.applicationInfo.icon)
        .setContentTitle(extras.getString("title"))
        .setContentText(extras.getString("body"))
        .setContentIntent(openApp(context))
        .setAutoCancel(true)
    manager.notify(4, builder.build())
    if (extras.getBoolean("vibrate")) vibrate(context)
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
    private var title = "سكينة"
    private var body = ""
    private var adhan = false
    private var screen = false
    private var quiet = false
    private var listening = false
    private var usage = AudioAttributes.USAGE_MEDIA

    // زر رفع أو خفض الصوت يسكت الأذان.
    private val volumeKeys = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (!isInitialStickyBroadcast) stopSelf()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == "stop") {
            stopSelf()
            return START_NOT_STICKY
        }
        // أي تذكير يأتي أثناء الأذان لا يقطعه.
        if (adhan && player?.isPlaying == true && !intent.getBooleanExtra("adhan", false)) {
            return START_NOT_STICKY
        }
        title = intent.getStringExtra("title") ?: "سكينة"
        body = intent.getStringExtra("body") ?: ""
        adhan = intent.getBooleanExtra("adhan", false)
        screen = intent.getBooleanExtra("screen", false)
        quiet = intent.getBooleanExtra("quiet", false)
        val notification = notification(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(1, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(1, notification)
        }
        // التذكير على صوت الإشعارات. في الصامت يعمل على صوت المنبه لو اختار المستخدم ذلك.
        val muted = getSystemService(AudioManager::class.java).ringerMode !=
            AudioManager.RINGER_MODE_NORMAL
        usage = when {
            adhan -> AudioAttributes.USAGE_MEDIA
            muted && intent.getBooleanExtra("silent", false) -> AudioAttributes.USAGE_ALARM
            else -> AudioAttributes.USAGE_NOTIFICATION
        }
        if (muted && usage == AudioAttributes.USAGE_NOTIFICATION &&
            intent.getBooleanExtra("salawat", false)
        ) {
            finish()
        } else {
            // الأذان يوقف الإذاعة والتلاوة مؤقتاً ثم تعود بعده.
            if (adhan) holdFocus()
            start(intent.getStringExtra("sound") ?: "")
        }
        if (intent.getBooleanExtra("vibrate", false)) vibrate(this)
        listen(adhan)
        return START_NOT_STICKY
    }

    private var focus: AudioFocusRequest? = null

    private fun holdFocus() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || focus != null) return
        focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).build()
            .also { getSystemService(AudioManager::class.java).requestAudioFocus(it) }
    }

    private fun listen(enable: Boolean) {
        if (enable == listening) return
        if (enable) {
            val filter = IntentFilter("android.media.VOLUME_CHANGED_ACTION")
            if (Build.VERSION.SDK_INT >= 33) {
                registerReceiver(volumeKeys, filter, Context.RECEIVER_EXPORTED)
            } else {
                registerReceiver(volumeKeys, filter)
            }
        } else {
            unregisterReceiver(volumeKeys)
        }
        listening = enable
    }

    private fun uri(sound: String): Uri? {
        if (sound.startsWith("content:")) return Uri.parse(sound)
        if (sound.isEmpty()) return null
        val id = resources.getIdentifier(sound, "raw", packageName)
        return if (id == 0) null else Uri.parse("android.resource://$packageName/$id")
    }

    private fun start(sound: String) {
        player?.release()
        player = null
        val custom = uri(sound)
        val source = custom ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(usage)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                )
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(applicationContext, source)
                setOnCompletionListener { finish() }
                prepare()
                start()
            }
        } catch (e: Exception) {
            finish()
        }
    }

    private fun finish() {
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (!quiet) {
            getSystemService(NotificationManager::class.java).notify(2, notification(false))
        }
        stopSelf()
    }

    private fun notification(playing: Boolean): Notification {
        val id = if (quiet) "sakina_quiet" else "sakina_adhan"
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                id,
                if (quiet) "تذكير بالصوت فقط" else "الأذان والتذكيرات",
                if (quiet) NotificationManager.IMPORTANCE_MIN else NotificationManager.IMPORTANCE_HIGH
            )
            channel.setSound(null, null)
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
            Notification.Builder(this, id)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val stop = PendingIntent.getService(
            this, 0, Intent(this, AdhanService::class.java).setAction("stop"),
            PendingIntent.FLAG_IMMUTABLE
        )
        builder.setSmallIcon(applicationInfo.icon)
            .setContentIntent(openApp(this))
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
        if (playing) {
            builder.setDeleteIntent(stop)
            @Suppress("DEPRECATION")
            builder.addAction(0, "إيقاف", stop)
            if (screen) {
                val full = PendingIntent.getActivity(
                    this, 1,
                    Intent(this, AdhanActivity::class.java)
                        .putExtra("title", title)
                        .putExtra("body", body),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                )
                builder.setCategory(Notification.CATEGORY_ALARM)
                builder.setFullScreenIntent(full, true)
                builder.setContentIntent(full)
            }
        }
        return builder.build()
    }

    override fun onDestroy() {
        listen(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focus?.let { getSystemService(AudioManager::class.java).abandonAudioFocusRequest(it) }
        }
        player?.release()
        player = null
        super.onDestroy()
    }
}
