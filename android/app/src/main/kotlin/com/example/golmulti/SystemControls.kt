package com.example.golmulti

import android.app.Activity
import android.content.Intent
import android.media.AudioManager
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Quick controls for the notch: media volume, screen brightness (for this
 * app's window only, no special permission) and opening installed apps.
 */
class SystemControls(private val activity: Activity, messenger: BinaryMessenger) {
    private val audio = activity.getSystemService(AudioManager::class.java)

    init {
        MethodChannel(messenger, "g5os/system").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "volume" -> result.success(volume())
                    "changeVolume" -> {
                        val up = call.argument<Boolean>("up") ?: true
                        audio.adjustStreamVolume(
                            AudioManager.STREAM_MUSIC,
                            if (up) AudioManager.ADJUST_RAISE else AudioManager.ADJUST_LOWER,
                            AudioManager.FLAG_SHOW_UI,
                        )
                        result.success(volume())
                    }
                    "brightness" -> result.success(brightness())
                    "setBrightness" -> {
                        val v = (call.argument<Double>("value") ?: 1.0).coerceIn(0.05, 1.0)
                        val attrs = activity.window.attributes
                        attrs.screenBrightness = v.toFloat()
                        activity.window.attributes = attrs
                        result.success(v)
                    }
                    "installedApps" -> {
                        val wanted = call.argument<List<String>>("packages") ?: emptyList()
                        val pm = activity.packageManager
                        result.success(wanted.filter { pm.getLaunchIntentForPackage(it) != null })
                    }
                    "launchApp" -> {
                        val pkg = call.argument<String>("package") ?: ""
                        val intent = activity.packageManager.getLaunchIntentForPackage(pkg)
                        if (intent == null) {
                            result.success(false)
                        } else {
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            activity.startActivity(intent)
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("system", e.message, null)
            }
        }
    }

    private fun volume(): Map<String, Int> = mapOf(
        "current" to audio.getStreamVolume(AudioManager.STREAM_MUSIC),
        "max" to audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC),
    )

    /** The window's own brightness, or the system's when not overridden. */
    private fun brightness(): Double {
        val own = activity.window.attributes.screenBrightness
        if (own >= 0) return own.toDouble()
        return try {
            Settings.System.getInt(activity.contentResolver, Settings.System.SCREEN_BRIGHTNESS) / 255.0
        } catch (e: Exception) {
            1.0
        }
    }
}
