package com.openplayer.app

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
