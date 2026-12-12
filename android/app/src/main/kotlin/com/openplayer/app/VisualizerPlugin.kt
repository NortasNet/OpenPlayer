package com.openplayer.app

import android.media.audiofx.Visualizer
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.log10
import kotlin.math.min
import kotlin.math.pow

class VisualizerPlugin : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private var visualizer: Visualizer? = null
    private var eventSink: EventChannel.EventSink? = null
    private var currentSessionId: Int = -1
    private val mainHandler = Handler(Looper.getMainLooper())
    private val bandCount = 48
    private var runningPeak = 80.0

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        release()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val sid = call.argument<Int>("sessionId") ?: -1
                if (sid <= 0) {
                    result.success(false)
                    return
                }
                if (sid == currentSessionId && visualizer != null) {
                    try {
                        visualizer?.enabled = true
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                    return
                }
                release()
                val ok = startSession(sid)
                result.success(ok)
            }
            "stop" -> {
                try {
                    visualizer?.enabled = false
                } catch (_: Exception) {}
                result.success(null)
            }
            "release" -> {
                release()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startSession(sid: Int): Boolean {
        return try {
            val vis = Visualizer(sid)
            val sizes = Visualizer.getCaptureSizeRange()
            val captureSize = min(1024, sizes[1]).coerceAtLeast(sizes[0])
            vis.captureSize = captureSize
            vis.scalingMode = Visualizer.SCALING_MODE_NORMALIZED
            val rate = Visualizer.getMaxCaptureRate()

            vis.setDataCaptureListener(
                object : Visualizer.OnDataCaptureListener {
                    override fun onWaveFormDataCapture(
                        visualizer: Visualizer?,
                        waveform: ByteArray?,
                        samplingRate: Int
                    ) {}

                    override fun onFftDataCapture(
                        visualizer: Visualizer?,
                        fft: ByteArray?,
                        samplingRate: Int
                    ) {
                        if (fft == null || fft.size < 4 || eventSink == null) return
                        val bars = computeNormalizedBands(fft)
                        mainHandler.post {
                            eventSink?.success(bars)
                        }
                    }
                },
                rate,
                false,
                true,
            )
            vis.enabled = true
            visualizer = vis
            currentSessionId = sid
            true
        } catch (_: Exception) {
            release()
            false
        }
    }

    private fun computeNormalizedBands(fft: ByteArray): List<Double> {
        val bins = fft.size / 2
        if (bins < 4) return List(bandCount) { 0.0 }

        val mags = DoubleArray(bins)
        var frameMax = 0.0
        for (k in 1 until bins) {
            val re = fft[2 * k].toDouble()
            val im = fft[2 * k + 1].toDouble()
            val m = hypot(re, im)
            mags[k] = m
            if (m > frameMax) frameMax = m
        }

        // Pure silence gate
        if (frameMax < 1.2) {
            runningPeak = (runningPeak * 0.96).coerceAtLeast(48.0)
            return List(bandCount) { 0.0 }
        }

        // Smooth AGC reference peak so both loud compressed tracks and quiet tracks stay dynamic
        runningPeak = if (frameMax > runningPeak) {
            runningPeak * 0.72 + frameMax * 0.28
        } else {
            runningPeak * 0.985 + frameMax * 0.015
        }.coerceIn(48.0, 178.0)

        // Logarithmic bin mapping across audible spectrum
        val out = ArrayList<Double>(bandCount)
        val minBin = 1.0
        val maxBin = (bins * 0.56).coerceAtLeast(bandCount.toDouble())
        val logRatio = ln(maxBin / minBin)

        for (b in 0 until bandCount) {
            val t0 = b.toDouble() / bandCount
            val t1 = (b + 1).toDouble() / bandCount
            val start = (minBin * exp(logRatio * t0)).toInt().coerceIn(1, bins - 1)
            val end = (minBin * exp(logRatio * t1)).toInt().coerceIn(start + 1, bins)

            var peak = 0.0
            var sum = 0.0
            for (k in start until end) {
                val m = mags[k]
                sum += m
                if (m > peak) peak = m
            }
            val avg = sum / (end - start).coerceAtLeast(1)
            val energy = avg * 0.55 + peak * 0.45

            // Mild spectral tilt so mids & treble dance alongside bass without clipping
            val freqTilt = 1.0 + t0 * 1.15
            val scaled = energy * freqTilt
            if (scaled < 1.3) {
                out.add(0.0)
            } else {
                val ratio = (scaled / runningPeak).coerceIn(1e-4, 1.4)
                val db = 20.0 * log10(ratio)
                // Map [-32 dB .. 0 dB] -> [0.0 .. 1.0], then expand peaks with pow(1.55)
                val norm = ((db + 32.0) / 32.0).coerceIn(0.0, 1.0)
                val dynamic = norm.pow(1.55)
                out.add(dynamic)
            }
        }
        return out
    }

    fun release() {
        try {
            visualizer?.enabled = false
            visualizer?.release()
        } catch (_: Exception) {}
        visualizer = null
        currentSessionId = -1
        runningPeak = 80.0
    }
}
