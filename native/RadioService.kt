package com.omarhussein.sakina

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import org.json.JSONArray

/** مشغّل الإذاعة الخاص بالودجيت، يعمل والتطبيق مغلق. */
class RadioService : Service() {
    companion object {
        private const val CAIRO = "إذاعة القرآن الكريم من القاهرة"
        private const val CAIRO_URL = "https://stream.radiojar.com/8s5u5tpdtwzuv"

        var active = false
            private set
        private var state = "اضغط للاستماع"

        fun status(context: Context) = state

        private fun prefs(context: Context) =
            context.getSharedPreferences("sakina_radio", Context.MODE_PRIVATE)

        private fun stations(context: Context): List<Pair<String, String>> {
            val raw = context
                .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getString("flutter.widget_stations", null)
            val list = mutableListOf(CAIRO to CAIRO_URL)
            if (raw != null) {
                val array = JSONArray(raw)
                for (i in 0 until array.length()) {
                    val item = array.getJSONArray(i)
                    list.add(item.getString(0) to item.getString(1))
                }
            }
            return list
        }

        fun station(context: Context): Pair<String, String> {
            val list = stations(context)
            return list[Math.floorMod(prefs(context).getInt("index", 0), list.size)]
        }

        fun pending(context: Context, action: String): PendingIntent {
            val intent = Intent(context, RadioService::class.java).setAction(action)
            val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            val code = action.hashCode()
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                PendingIntent.getForegroundService(context, code, intent, flags)
            } else {
                PendingIntent.getService(context, code, intent, flags)
            }
        }
    }

    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()

    // مشغل آخر يوقف البث. أما الأذان والمكالمات والإشعارات فتكتمه مؤقتاً فقط.
    private val onFocus = AudioManager.OnAudioFocusChangeListener {
        when (it) {
            AudioManager.AUDIOFOCUS_LOSS -> end()
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> player?.setVolume(0f, 0f)
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> player?.setVolume(0.3f, 0.3f)
            AudioManager.AUDIOFOCUS_GAIN -> player?.setVolume(1f, 1f)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        show()
        when (intent?.action) {
            "toggle" -> if (active) end() else play()
            "next", "prev" -> {
                val step = if (intent.action == "next") 1 else -1
                prefs(this).edit().putInt("index", prefs(this).getInt("index", 0) + step).apply()
                play()
            }
            else -> end()
        }
        return START_NOT_STICKY
    }

    private fun requestFocus(): Boolean {
        val manager = getSystemService(AudioManager::class.java)
        val result = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = focus ?: AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(attributes)
                .setOnAudioFocusChangeListener(onFocus)
                .build().also { focus = it }
            manager.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            manager.requestAudioFocus(onFocus, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        }
        return result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    private fun play() {
        player?.release()
        player = null
        if (!requestFocus()) return end()
        active = true
        update("جارٍ الاتصال…")
        try {
            player = MediaPlayer().apply {
                setAudioAttributes(attributes)
                setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                setDataSource(applicationContext, Uri.parse(station(this@RadioService).second))
                setOnPreparedListener {
                    it.start()
                    update("● بث مباشر")
                }
                setOnErrorListener { _, _, _ ->
                    end("تعذر التشغيل، تأكد من الإنترنت")
                    true
                }
                prepareAsync()
            }
        } catch (e: Exception) {
            end("تعذر التشغيل")
        }
    }

    private fun update(value: String) {
        state = value
        show()
        updateAllWidgets(this)
    }

    private fun end(message: String = "اضغط للاستماع") {
        player?.release()
        player = null
        active = false
        state = message
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focus?.let { getSystemService(AudioManager::class.java).abandonAudioFocusRequest(it) }
        }
        updateAllWidgets(this)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun show() {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("sakina_radio", "الإذاعة", NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(this, "sakina_radio")
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        @Suppress("DEPRECATION")
        builder.setSmallIcon(applicationInfo.icon)
            .setContentTitle(station(this).first)
            .setContentText(state)
            .setOngoing(true)
            .addAction(R.drawable.ic_prev, "السابق", pending(this, "prev"))
            .addAction(
                if (active) R.drawable.ic_pause else R.drawable.ic_play,
                "تشغيل", pending(this, "toggle")
            )
            .addAction(R.drawable.ic_next, "التالي", pending(this, "next"))
            .setStyle(Notification.MediaStyle().setShowActionsInCompactView(0, 1, 2))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(3, builder.build(), ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(3, builder.build())
        }
    }

    override fun onDestroy() {
        player?.release()
        player = null
        active = false
        super.onDestroy()
    }
}
