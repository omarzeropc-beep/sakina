package com.omarhussein.sakina

import android.annotation.SuppressLint
import android.app.NotificationManager
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Handler
import android.os.Looper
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
import java.io.ByteArrayOutputStream
import android.graphics.Bitmap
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
                                for (key in listOf("adhan", "screen", "quiet", "vibrate", "silent", "salawat")) {
                                    putBoolean(key, call.argument<Boolean>(key) ?: false)
                                }
                            })
                            result.success(null)
                        }
                        "location" -> location(result)
                        "apkPath" -> result.success(
                            if (applicationInfo.splitSourceDirs.isNullOrEmpty())
                                applicationInfo.sourceDir else ""
                        )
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
                        "previewWidget" -> result.success(
                            png(renderWidget(this, arg("name")))
                        )
                        "previewAdhan" -> {
                            val view = adhanView(
                                this,
                                call.argument<Int>("style") ?: 0,
                                call.argument<Int>("color") ?: 0,
                                "حان الآن موعد أذان المغرب", "القاهرة"
                            ) {}
                            val d = resources.displayMetrics.density
                            result.success(png(snapshot(view, (360 * d).toInt(), (700 * d).toInt())))
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
    }

    private fun png(bitmap: Bitmap): ByteArray = ByteArrayOutputStream().also {
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)
    }.toByteArray()

    private var locationResult: MethodChannel.Result? = null

    private fun location(result: MethodChannel.Result) {
        locationResult = result
        val coarse = "android.permission.ACCESS_COARSE_LOCATION"
        val fine = "android.permission.ACCESS_FINE_LOCATION"
        if (checkSelfPermission(coarse) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(coarse, fine), 7)
        } else {
            readLocation()
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 7) return
        if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
            readLocation()
        } else {
            answer(null, "denied")
        }
    }

    private fun answer(location: Location?, error: String) {
        val result = locationResult ?: return
        locationResult = null
        if (location == null) {
            result.error(error, null, null)
        } else {
            result.success(mapOf("lat" to location.latitude, "lng" to location.longitude))
        }
    }

    @SuppressLint("MissingPermission")
    private fun readLocation() {
        val manager = getSystemService(LocationManager::class.java)
        val providers = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)
            .filter { manager.allProviders.contains(it) && manager.isProviderEnabled(it) }
        if (providers.isEmpty()) return answer(null, "disabled")
        val handler = Handler(Looper.getMainLooper())
        val listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                manager.removeUpdates(this)
                handler.removeCallbacksAndMessages(null)
                answer(location, "")
            }

            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}

            @Deprecated("Deprecated in Java")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
        }
        try {
            for (p in providers) manager.requestLocationUpdates(p, 0L, 0f, listener)
        } catch (e: SecurityException) {
            return answer(null, "denied")
        }
        // بعد 20 ثانية نكتفي بآخر موقع معروف.
        handler.postDelayed({
            manager.removeUpdates(listener)
            answer(providers.firstNotNullOfOrNull { manager.getLastKnownLocation(it) }, "unavailable")
        }, 20_000)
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
