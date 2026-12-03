package com.omarhussein.sakina

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.ContentValues
import android.content.Intent
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/sounds")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                val name = call.argument<String>("name")
                if (call.method != "register" || path == null || name == null) {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.error("unsupported", "Android 10+", null)
                } else {
                    try {
                        result.success(register(File(path), name))
                    } catch (e: Exception) {
                        result.error("failed", e.message, null)
                    }
                }
            }
    }

    // يضع الملف في مكتبة أصوات الإشعارات حتى يقرأه النظام.
    private fun register(file: File, name: String): String {
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, name)
            put(MediaStore.Audio.Media.MIME_TYPE, "audio/mpeg")
            put(MediaStore.Audio.Media.RELATIVE_PATH, "Notifications/Sakina")
            put(MediaStore.Audio.Media.IS_NOTIFICATION, 1)
        }
        val uri = contentResolver.insert(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values)
            ?: error("insert failed")
        contentResolver.openOutputStream(uri)!!.use { out ->
            file.inputStream().use { it.copyTo(out) }
        }
        return uri.toString()
    }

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
