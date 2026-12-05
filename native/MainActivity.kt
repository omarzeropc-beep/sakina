package com.omarhussein.sakina

import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/native")
            .setMethodCallHandler { call, result ->
                fun arg(name: String) = call.argument<String>(name) ?: ""
                try {
                    when (call.method) {
                        "register" -> if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                            result.error("unsupported", "Android 10+", null)
                        } else {
                            result.success(register(File(arg("path")), arg("name")))
                        }
                        "schedule" -> {
                            Alarms.schedule(this, arg("items"))
                            result.success(null)
                        }
                        "play" -> {
                            Alarms.play(this, Bundle().apply {
                                putString("title", arg("title"))
                                putString("body", arg("body"))
                                putString("sound", arg("sound"))
                                for (key in listOf("adhan", "screen", "quiet")) {
                                    putBoolean(key, call.argument<Boolean>(key) ?: false)
                                }
                            })
                            result.success(null)
                        }
                        "openUrl" -> {
                            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(arg("url"))))
                            result.success(null)
                        }
                        "fullScreenAllowed" -> result.success(
                            Build.VERSION.SDK_INT < 34 ||
                                getSystemService(NotificationManager::class.java)
                                    .canUseFullScreenIntent()
                        )
                        "fullScreenSettings" -> {
                            if (Build.VERSION.SDK_INT >= 34) {
                                startActivity(
                                    Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                                        .setData(Uri.parse("package:$packageName"))
                                )
                            }
                            result.success(null)
                        }
                        "stop" -> {
                            stopService(Intent(this, AdhanService::class.java))
                            result.success(null)
                        }
                        "permission" -> {
                            if (Build.VERSION.SDK_INT >= 33) {
                                requestPermissions(arrayOf("android.permission.POST_NOTIFICATIONS"), 1)
                            }
                            result.success(null)
                        }
                        "updateWidgets" -> {
                            updateAllWidgets(this)
                            result.success(null)
                        }
                        "pinWidget" -> result.success(pinWidget(arg("name")))
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
    }

    private fun pinWidget(name: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val manager = AppWidgetManager.getInstance(this)
        if (!manager.isRequestPinAppWidgetSupported) return false
        val provider = ComponentName(packageName, "$packageName.$name")
        return manager.requestPinAppWidget(provider, null, null)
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
        updateAllWidgets(this)
    }
}
