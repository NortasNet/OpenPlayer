package com.openplayer.app

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.sqrt

class ShakeDetectorPlugin(private val context: Context) :
    EventChannel.StreamHandler,
    MethodChannel.MethodCallHandler,
    SensorEventListener {

    private var sensorManager: SensorManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastShakeAtMs = 0L

    // G-force threshold: 1.0 = low sensitivity (harder shake, ~2.85g),
    // 2.0 = medium (~2.35g), 3.0 = high (~1.95g).
    @Volatile
    private var gThreshold: Float = 2.35f

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setSensitivity" -> {
                val sens = (call.argument<Number>("sensitivity")?.toFloat() ?: 2.0f)
                    .coerceIn(1.0f, 3.0f)
                // Linear map: 1.0 -> 2.85g, 2.0 -> 2.35g, 3.0 -> 1.85g
                gThreshold = 3.35f - (sens * 0.50f)
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        val sm = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        sensorManager = sm
        val accel = sm?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        if (accel != null) {
            sm.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onCancel(arguments: Any?) {
        unregister()
        eventSink = null
    }

    fun release() {
        unregister()
        eventSink = null
    }

    private fun unregister() {
        try {
            sensorManager?.unregisterListener(this)
        } catch (_: Exception) {}
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val sink = eventSink ?: return
        val values = event?.values ?: return
        if (values.size < 3) return
        val gX = values[0] / SensorManager.GRAVITY_EARTH
        val gY = values[1] / SensorManager.GRAVITY_EARTH
        val gZ = values[2] / SensorManager.GRAVITY_EARTH
        val gForce = sqrt((gX * gX + gY * gY + gZ * gZ).toDouble()).toFloat()

        if (gForce >= gThreshold) {
            val now = System.currentTimeMillis()
            if (now - lastShakeAtMs >= 1300L) {
                lastShakeAtMs = now
                mainHandler.post {
                    try {
                        sink.success(now)
                    } catch (_: Exception) {}
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
