package com.openplayer.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    companion object {
        // Shared across activity recreations because AudioServiceActivity reuses one FlutterEngine
        private val fxPlugin = AudioFxPlugin()
        private val visualizerPlugin = VisualizerPlugin()
        // Static reference so R8 resource shrinker never strips the notification icon
        @Suppress("unused")
        val keptNotificationIconRes: Int = R.drawable.ic_notification
        const val MEDIA_CHANNEL_ID = "com.openplayer.app.media"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensurePublicMediaChannel()
    }

    private fun ensurePublicMediaChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(NotificationManager::class.java) ?: return
        if (nm.getNotificationChannel(MEDIA_CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            MEDIA_CHANNEL_ID,
            "OpenPlayer",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Управление воспроизведением музыки"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(false)
            setSound(null, null)
            enableVibration(false)
        }
        nm.createNotificationChannel(channel)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "openplayer/scanner")
            .setMethodCallHandler(MediaScannerPlugin(applicationContext))
        MethodChannel(messenger, "openplayer/fx")
            .setMethodCallHandler(fxPlugin)
        MethodChannel(messenger, "openplayer/visualizer_cmd")
            .setMethodCallHandler(visualizerPlugin)
        EventChannel(messenger, "openplayer/visualizer")
            .setStreamHandler(visualizerPlugin)
        val lockscreenChannel = MethodChannel(messenger, "openplayer/lockscreen")
        LockscreenBridge.attachChannel(applicationContext, lockscreenChannel)
        lockscreenChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateState" -> {
                    val state = LockscreenState(
                        enabled = call.argument<Boolean>("enabled") ?: true,
                        playing = call.argument<Boolean>("playing") ?: false,
                        hasTrack = call.argument<Boolean>("hasTrack") ?: false,
                        title = call.argument<String>("title") ?: "OpenPlayer",
                        artist = call.argument<String>("artist") ?: "",
                        durationMs = (call.argument<Number>("durationMs")?.toLong()) ?: 0L,
                        positionMs = (call.argument<Number>("positionMs")?.toLong()) ?: 0L,
                        positionUpdatedAtMs = System.currentTimeMillis(),
                        speed = (call.argument<Number>("speed")?.toFloat()) ?: 1.0f,
                        mediaPath = call.argument<String>("mediaPath"),
                        mediaFit = call.argument<String>("mediaFit") ?: "cover",
                        seedColor = (call.argument<Number>("seedColor")?.toLong() ?: 0xFF00E5A3L).toInt(),
                        accentColor = (call.argument<Number>("accentColor")?.toLong() ?: 0xFF38BDF8L).toInt(),
                    )
                    LockscreenBridge.updateState(state)
                    result.success(true)
                }
                "hasOverlayPermission" -> {
                    result.success(LockscreenBridge.canDrawOverlays(applicationContext))
                }
                "requestOverlayPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                        !Settings.canDrawOverlays(applicationContext)
                    ) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        try {
                            startActivity(intent)
                        } catch (_: Exception) {}
                    }
                    result.success(true)
                }
                "openPreview" -> {
                    LockscreenBridge.launchLockscreenActivity(this, preview = true)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(messenger, "openplayer/app")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "moveToBack" -> {
                        moveTaskToBack(true)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        // Release visualizer UI capture on destroy, but keep AudioFx & AudioService alive for background playback
        visualizerPlugin.release()
        super.onDestroy()
    }
}
