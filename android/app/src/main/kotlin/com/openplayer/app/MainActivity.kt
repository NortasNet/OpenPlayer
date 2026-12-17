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

    private var shakePlugin: ShakeDetectorPlugin? = null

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

        val shake = ShakeDetectorPlugin(applicationContext)
        shakePlugin = shake
        MethodChannel(messenger, "openplayer/shake_cmd")
            .setMethodCallHandler(shake)
        EventChannel(messenger, "openplayer/shake")
            .setStreamHandler(shake)

        val widgetCmdChannel = MethodChannel(messenger, "openplayer/widget_cmd")
        WidgetActionBridge.attachChannel(widgetCmdChannel)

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
        // Release UI sensor/visualizer listeners on destroy, keep AudioFx & AudioService alive
        visualizerPlugin.release()
        shakePlugin?.release()
        super.onDestroy()
    }
}
