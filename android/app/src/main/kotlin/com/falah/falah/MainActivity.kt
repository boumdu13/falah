package com.falah.falah

import android.location.Geocoder
import android.media.MediaPlayer
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var mediaPlayer: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val audioChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.falah/audio")
        audioChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "playAdhan" -> {
                    val assetPath = call.argument<String>("asset") ?: "assets/audio/adhan_aqsa.mp3"
                    val resName = assetPath.substringAfterLast("/").substringBeforeLast(".")
                    val resId = resources.getIdentifier(resName, "raw", packageName)
                    if (resId != 0) {
                        mediaPlayer?.stop()
                        mediaPlayer?.release()
                        mediaPlayer = MediaPlayer.create(this, resId)?.apply {
                            setOnCompletionListener {
                                audioChannel.invokeMethod("onAdhanFinished", null)
                            }
                            start()
                        }
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "stopAdhan" -> {
                    mediaPlayer?.stop()
                    mediaPlayer?.release()
                    mediaPlayer = null
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.falah/geocoder")
            .setMethodCallHandler { call, result ->
                if (call.method == "reverseGeocode") {
                    val lat = call.argument<Double>("lat") ?: 0.0
                    val lon = call.argument<Double>("lon") ?: 0.0
                    val lang = call.argument<String>("lang") ?: "ar"
                    val locale = Locale(lang)
                    val geocoder = Geocoder(this, locale)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        geocoder.getFromLocation(lat, lon, 1) { addresses ->
                            val addr = addresses.firstOrNull()
                            val city = addr?.locality ?: addr?.subAdminArea ?: addr?.adminArea
                            val country = addr?.countryName
                            val formatted = listOfNotNull(city, country).joinToString(", ")
                            runOnUiThread { result.success(formatted) }
                        }
                    } else {
                        try {
                            @Suppress("DEPRECATION")
                            val addresses = geocoder.getFromLocation(lat, lon, 1)
                            val addr = addresses?.firstOrNull()
                            val city = addr?.locality ?: addr?.subAdminArea ?: addr?.adminArea
                            val country = addr?.countryName
                            val formatted = listOfNotNull(city, country).joinToString(", ")
                            result.success(formatted)
                        } catch (e: Exception) {
                            result.success("")
                        }
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        mediaPlayer?.release()
        mediaPlayer = null
        super.onDestroy()
    }
}
