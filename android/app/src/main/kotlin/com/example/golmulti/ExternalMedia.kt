package com.example.golmulti

import android.app.Activity
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * What other apps are playing: the head unit's Bluetooth music app (phone
 * audio), Spotify, radio apps... and their transport controls.
 *
 * Methods (channel "g5os/media"): hasAccess, openAccessSettings, refresh,
 * command(action, positionMs?).
 * Events (channel "g5os/media/events"): a map with "access" and, when
 * something is playing, the track fields (see [publish]).
 */
class ExternalMedia(
    activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val ctx: Context = activity.applicationContext
    private val activity = activity
    private val component = ComponentName(ctx, MediaListenerService::class.java)
    private val sessions = ctx.getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
    private val main = Handler(Looper.getMainLooper())

    private var events: EventChannel.EventSink? = null
    private var listening = false
    private var controllers: List<MediaController> = emptyList()
    private val callbacks = mutableListOf<Pair<MediaController, MediaController.Callback>>()
    private var current: MediaController? = null
    private var lastArtKey: String? = null

    private val sessionsChanged = MediaSessionManager.OnActiveSessionsChangedListener { list ->
        main.post { setControllers(list ?: emptyList()) }
    }

    init {
        MethodChannel(messenger, "g5os/media").setMethodCallHandler(this)
        EventChannel(messenger, "g5os/media/events").setStreamHandler(this)
    }

    fun hasAccess(): Boolean {
        val enabled = Settings.Secure.getString(ctx.contentResolver, "enabled_notification_listeners")
            ?: return false
        return enabled.split(":").any { ComponentName.unflattenFromString(it) == component }
    }

    /** Starts listening if allowed. Safe to call repeatedly (e.g. on resume). */
    fun start() {
        if (events == null) return
        if (!hasAccess()) {
            stop()
            emit(mapOf("access" to false))
            return
        }
        if (listening) return
        try {
            sessions.addOnActiveSessionsChangedListener(sessionsChanged, component, main)
            listening = true
            setControllers(sessions.getActiveSessions(component))
        } catch (e: SecurityException) {
            emit(mapOf("access" to false))
        }
    }

    fun stop() {
        if (listening) {
            try { sessions.removeOnActiveSessionsChangedListener(sessionsChanged) } catch (_: Exception) {}
        }
        listening = false
        clearCallbacks()
        controllers = emptyList()
        current = null
    }

    private fun clearCallbacks() {
        for ((c, cb) in callbacks) {
            try { c.unregisterCallback(cb) } catch (_: Exception) {}
        }
        callbacks.clear()
    }

    private fun setControllers(list: List<MediaController>) {
        clearCallbacks()
        controllers = list.filter { it.packageName != ctx.packageName }
        for (c in controllers) {
            val cb = object : MediaController.Callback() {
                override fun onPlaybackStateChanged(state: PlaybackState?) = publish()
                override fun onMetadataChanged(metadata: MediaMetadata?) = publish()
                override fun onSessionDestroyed() = publish()
            }
            c.registerCallback(cb, main)
            callbacks.add(c to cb)
        }
        publish()
    }

    /** The session to show: the one playing, else the latest with a track. */
    private fun pick(): MediaController? =
        controllers.firstOrNull { it.playbackState?.state == PlaybackState.STATE_PLAYING }
            ?: controllers.firstOrNull { it.metadata?.getString(MediaMetadata.METADATA_KEY_TITLE) != null }

    private fun appName(pkg: String): String = try {
        val pm = ctx.packageManager
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (_: Exception) {
        pkg
    }

    private fun publish() {
        val c = pick()
        current = c
        val md = c?.metadata
        val title = md?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: md?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
        if (c == null || md == null || title == null) {
            emit(mapOf("access" to true))
            return
        }
        val state = c.playbackState
        val playing = state?.state == PlaybackState.STATE_PLAYING
        var position = state?.position ?: 0L
        if (playing && state != null && state.lastPositionUpdateTime > 0) {
            position += ((SystemClock.elapsedRealtime() - state.lastPositionUpdateTime) * state.playbackSpeed).toLong()
        }
        val artist = md.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: md.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
            ?: md.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE)
        val album = md.getString(MediaMetadata.METADATA_KEY_ALBUM)
        val event = mutableMapOf<String, Any?>(
            "access" to true,
            "package" to c.packageName,
            "app" to appName(c.packageName),
            "title" to title,
            "artist" to artist,
            "album" to album,
            "durationMs" to md.getLong(MediaMetadata.METADATA_KEY_DURATION),
            "positionMs" to position,
            "playing" to playing,
            "actions" to (state?.actions ?: 0L),
        )
        // Album art only when the track changes, to keep events small.
        val artKey = "${c.packageName}|$title|$album"
        event["artKey"] = artKey
        if (artKey != lastArtKey) {
            lastArtKey = artKey
            val bitmap = md.getBitmap(MediaMetadata.METADATA_KEY_ART)
                ?: md.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
                ?: md.getBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON)
            if (bitmap != null) event["art"] = encode(bitmap)
        }
        emit(event)
    }

    private fun encode(bitmap: Bitmap): ByteArray {
        val max = 300
        val scaled = if (bitmap.width > max || bitmap.height > max) {
            val f = max.toFloat() / maxOf(bitmap.width, bitmap.height)
            Bitmap.createScaledBitmap(bitmap, (bitmap.width * f).toInt(), (bitmap.height * f).toInt(), true)
        } else bitmap
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 85, out)
        return out.toByteArray()
    }

    private fun emit(event: Map<String, Any?>) {
        main.post { events?.success(event) }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasAccess" -> result.success(hasAccess())
            "openAccessSettings" -> {
                activity.startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                result.success(null)
            }
            "refresh" -> {
                start()
                result.success(null)
            }
            "command" -> {
                val controls = current?.transportControls ?: return result.success(false)
                when (call.argument<String>("action")) {
                    "play" -> controls.play()
                    "pause" -> controls.pause()
                    "next" -> controls.skipToNext()
                    "previous" -> controls.skipToPrevious()
                    "seek" -> controls.seekTo((call.argument<Number>("positionMs") ?: 0).toLong())
                    else -> return result.notImplemented()
                }
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
        events = sink
        lastArtKey = null
        start()
    }

    override fun onCancel(arguments: Any?) {
        events = null
        stop()
    }
}
