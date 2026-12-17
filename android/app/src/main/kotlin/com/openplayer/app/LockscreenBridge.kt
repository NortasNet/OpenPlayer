package com.openplayer.app

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CopyOnWriteArraySet

data class LockscreenState(
    val enabled: Boolean = true,
    val playing: Boolean = false,
    val hasTrack: Boolean = false,
    val title: String = "OpenPlayer",
    val artist: String = "",
    val durationMs: Long = 0L,
    val positionMs: Long = 0L,
    val positionUpdatedAtMs: Long = System.currentTimeMillis(),
    val speed: Float = 1.0f,
    val mediaPath: String? = null,
    val mediaFit: String = "cover",
    val seedColor: Int = 0xFF00E5A3.toInt(),
    val accentColor: Int = 0xFF38BDF8.toInt(),
) {
    fun currentPositionMs(): Long {
        if (!playing || durationMs <= 0L) return positionMs.coerceIn(0L, durationMs.coerceAtLeast(0L))
        val elapsed = ((System.currentTimeMillis() - positionUpdatedAtMs) * speed).toLong()
        return (positionMs + elapsed).coerceIn(0L, durationMs)
    }
}

object LockscreenBridge {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val listeners = CopyOnWriteArraySet<(LockscreenState) -> Unit>()

    @Volatile
    var state: LockscreenState = LockscreenState()
        private set

    @Volatile
    var isLockscreenVisible: Boolean = false

    @Volatile
    private var channel: MethodChannel? = null

    private var receiverRegistered = false
    private var appContext: Context? = null

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent?) {
            val action = intent?.action ?: return
            val s = state
            if (!s.enabled || !s.hasTrack) return

            when (action) {
                Intent.ACTION_SCREEN_OFF -> {
                    if (s.playing) {
                        launchLockscreenActivity(context, preview = false)
                    }
                }
                Intent.ACTION_SCREEN_ON -> {
                    if (s.playing && !isLockscreenVisible && isDeviceLocked(context)) {
                        launchLockscreenActivity(context, preview = false)
                    }
                }
            }
        }
    }

    fun attachChannel(context: Context, methodChannel: MethodChannel) {
        appContext = context.applicationContext
        channel = methodChannel
        ensureReceiverRegistered(context.applicationContext)
    }

    private fun ensureReceiverRegistered(context: Context) {
        if (receiverRegistered) return
        receiverRegistered = true
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(screenReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("DEPRECATION")
                context.registerReceiver(screenReceiver, filter)
            }
        } catch (_: Exception) {
            receiverRegistered = false
        }
    }

    fun updateState(next: LockscreenState) {
        state = next
        mainHandler.post {
            for (listener in listeners) {
                listener(next)
            }
        }
    }

    fun addListener(listener: (LockscreenState) -> Unit) {
        listeners.add(listener)
    }

    fun removeListener(listener: (LockscreenState) -> Unit) {
        listeners.remove(listener)
    }

    fun canDrawOverlays(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }

    fun isDeviceLocked(context: Context): Boolean {
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        return km?.isKeyguardLocked == true
    }

    fun launchLockscreenActivity(context: Context, preview: Boolean) {
        try {
            val intent = Intent(context, LockscreenPlayerActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_NO_ANIMATION,
                )
                putExtra(LockscreenPlayerActivity.EXTRA_PREVIEW, preview)
            }
            context.startActivity(intent)
        } catch (_: Exception) {
            // Android 10+ BAL may block if overlay permission is not granted yet while minimized.
        }
    }

    fun sendCommand(command: String, positionMs: Long? = null) {
        mainHandler.post {
            val ch = channel
            if (ch != null) {
                val args = HashMap<String, Any>()
                args["command"] = command
                if (positionMs != null) {
                    args["positionMs"] = positionMs
                }
                try {
                    ch.invokeMethod("command", args)
                } catch (_: Exception) {}
            }
        }
    }
}
