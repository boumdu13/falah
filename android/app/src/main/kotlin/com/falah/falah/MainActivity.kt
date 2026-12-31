package com.falah.falah

import android.content.Context
import android.location.Geocoder
import android.media.MediaPlayer
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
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
                "playMuezzin" -> {
                    val muezzin = call.argument<String>("muezzin") ?: "aqsa"
                    val resId = resources.getIdentifier("falah_$muezzin", "raw", packageName)
                    if (resId == 0) {
                        result.success("NOT_FOUND: falah_$muezzin")
                    } else {
                        stopAdhan()
                        mediaPlayer = MediaPlayer.create(this, resId)?.apply {
                            setOnCompletionListener {
                                audioChannel.invokeMethod("onAdhanFinished", null)
                            }
                            start()
                        }
                        result.success(if (mediaPlayer != null) "OK" else "PLAY_FALSE")
                    }
                }
                "stopMuezzin" -> {
                    stopAdhan()
                    result.success("OK")
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "falah/haptics")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "qiblaLock" -> { vibrate(longArrayOf(0, 40, 50, 60, 50, 40)); result.success(null) }
                    "tasbihTap" -> { vibrate(longArrayOf(0, 25)); result.success(null) }
                    "tasbihMilestone" -> { vibrate(longArrayOf(0, 60, 60, 60)); result.success(null) }
                    "qiblaTick" -> { vibrate(longArrayOf(0, 12)); result.success(null) }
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

    private fun stopAdhan() {
        mediaPlayer?.release()
        mediaPlayer = null
    }

    private fun vibrate(pattern: LongArray) {
        @Suppress("DEPRECATION")
        val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, -1)
        }
    }

    override fun onDestroy() {
        mediaPlayer?.release()
        mediaPlayer = null
        super.onDestroy()
    }
}
