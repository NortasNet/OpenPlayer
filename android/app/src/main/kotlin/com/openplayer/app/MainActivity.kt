package com.openplayer.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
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
