package com.openplayer.app

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodChannel

object WidgetActionBridge {
    private val mainHandler = Handler(Looper.getMainLooper())
    @Volatile
    private var channel: MethodChannel? = null

    fun attachChannel(methodChannel: MethodChannel) {
        channel = methodChannel
    }

    fun dispatchToggleFavorite() {
        val ch = channel ?: return
        mainHandler.post {
            try {
                ch.invokeMethod("toggleFavorite", null)
            } catch (_: Exception) {}
        }
    }
}
