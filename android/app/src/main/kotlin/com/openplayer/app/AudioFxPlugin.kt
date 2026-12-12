package com.openplayer.app

import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.LoudnessEnhancer
import android.media.audiofx.Virtualizer
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class AudioFxPlugin : MethodChannel.MethodCallHandler {
    private data class FxHolder(
        val equalizer: Equalizer?,
        val bassBoost: BassBoost?,
        val loudness: LoudnessEnhancer?,
        val virtualizer: Virtualizer?,
    )

    private val holders = mutableMapOf<Int, FxHolder>()
    private var enabled = false
    private val bandLevels = mutableMapOf<Int, Short>()
    private var bassStrength: Short = 0
    private var loudnessMb: Int = 0
    private var virtualizerStrength: Short = 0

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "attach" -> {
                val sid = call.argument<Int>("sessionId") ?: 0
                if (sid <= 0) {
                    result.success(emptyInfo())
                    return
                }
                val holder = holders.getOrPut(sid) { createHolder(sid) }
                applyStateToHolder(holder)
                result.success(buildInfo(holder))
            }
            "release" -> {
                val sid = call.argument<Int>("sessionId") ?: 0
                holders.remove(sid)?.let { releaseHolder(it) }
                result.success(null)
            }
            "getEqInfo" -> {
                val sid = call.argument<Int>("sessionId")
                val holder = if (sid != null) holders[sid] else holders.values.firstOrNull()
                result.success(if (holder != null) buildInfo(holder) else emptyInfo())
            }
            "setEnabled" -> {
                enabled = call.argument<Boolean>("enabled") ?: false
                holders.values.forEach { applyStateToHolder(it) }
                result.success(null)
            }
            "setBandLevel" -> {
                val band = call.argument<Int>("band") ?: 0
                val level = (call.argument<Int>("levelMb") ?: 0).toShort()
                bandLevels[band] = level
                holders.values.forEach { holder ->
                    try {
                        holder.equalizer?.let { eq ->
                            if (band in 0 until eq.numberOfBands) {
                                eq.setBandLevel(band.toShort(), level)
                            }
                        }
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            "useSystemPreset" -> {
                val presetIndex = (call.argument<Int>("presetIndex") ?: 0).toShort()
                val levels = mutableListOf<Int>()
                holders.values.forEach { holder ->
                    try {
                        holder.equalizer?.let { eq ->
                            if (presetIndex in 0 until eq.numberOfPresets) {
                                eq.usePreset(presetIndex)
                                if (levels.isEmpty()) {
                                    for (b in 0 until eq.numberOfBands) {
                                        val lvl = eq.getBandLevel(b.toShort())
                                        bandLevels[b] = lvl
                                        levels.add(lvl.toInt())
                                    }
                                }
                            }
                        }
                    } catch (_: Exception) {}
                }
                result.success(levels)
            }
            "setBassBoost" -> {
                bassStrength = (call.argument<Int>("strength") ?: 0).coerceIn(0, 1000).toShort()
                holders.values.forEach { holder ->
                    try {
                        holder.bassBoost?.setStrength(bassStrength)
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            "setLoudness" -> {
                loudnessMb = (call.argument<Int>("gainMb") ?: 0).coerceIn(0, 3000)
                holders.values.forEach { holder ->
                    try {
                        holder.loudness?.setTargetGain(loudnessMb)
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            "setVirtualizer" -> {
                virtualizerStrength = (call.argument<Int>("strength") ?: 0).coerceIn(0, 1000).toShort()
                holders.values.forEach { holder ->
                    try {
                        holder.virtualizer?.setStrength(virtualizerStrength)
                    } catch (_: Exception) {}
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun createHolder(sid: Int): FxHolder {
        val eq = try {
            Equalizer(0, sid)
        } catch (_: Exception) {
            null
        }
        val bass = try {
            BassBoost(0, sid)
        } catch (_: Exception) {
            null
        }
        val loud = try {
            LoudnessEnhancer(sid)
        } catch (_: Exception) {
            null
        }
        val virt = try {
            Virtualizer(0, sid)
        } catch (_: Exception) {
            null
        }
        return FxHolder(eq, bass, loud, virt)
    }

    private fun applyStateToHolder(holder: FxHolder) {
        try {
            holder.equalizer?.let { eq ->
                eq.enabled = enabled
                for ((band, lvl) in bandLevels) {
                    if (band in 0 until eq.numberOfBands) {
                        eq.setBandLevel(band.toShort(), lvl)
                    }
                }
            }
        } catch (_: Exception) {}

        try {
            holder.bassBoost?.let { b ->
                b.enabled = enabled && bassStrength > 0
                if (b.strengthSupported) {
                    b.setStrength(bassStrength)
                }
            }
        } catch (_: Exception) {}

        try {
            holder.loudness?.let { l ->
                l.enabled = enabled && loudnessMb > 0
                l.setTargetGain(loudnessMb)
            }
        } catch (_: Exception) {}

        try {
            holder.virtualizer?.let { v ->
                v.enabled = enabled && virtualizerStrength > 0
                if (v.strengthSupported) {
                    v.setStrength(virtualizerStrength)
                }
            }
        } catch (_: Exception) {}
    }

    private fun releaseHolder(holder: FxHolder) {
        try { holder.equalizer?.release() } catch (_: Exception) {}
        try { holder.bassBoost?.release() } catch (_: Exception) {}
        try { holder.loudness?.release() } catch (_: Exception) {}
        try { holder.virtualizer?.release() } catch (_: Exception) {}
    }

    fun releaseAll() {
        holders.values.forEach { releaseHolder(it) }
        holders.clear()
    }

    private fun buildInfo(holder: FxHolder): Map<String, Any> {
        val eq = holder.equalizer
        val bands = eq?.numberOfBands?.toInt() ?: 0
        val range = try {
            eq?.bandLevelRange ?: shortArrayOf(-1500, 1500)
        } catch (_: Exception) {
            shortArrayOf(-1500, 1500)
        }
        val freqs = mutableListOf<Int>()
        val currentLevels = mutableListOf<Int>()
        if (eq != null) {
            for (i in 0 until bands) {
                freqs.add(
                    try { eq.getCenterFreq(i.toShort()) / 1000 } catch (_: Exception) { 0 }
                )
                currentLevels.add(
                    bandLevels[i]?.toInt() ?: try { eq.getBandLevel(i.toShort()).toInt() } catch (_: Exception) { 0 }
                )
            }
        }
        val presets = mutableListOf<String>()
        if (eq != null) {
            val count = try { eq.numberOfPresets.toInt() } catch (_: Exception) { 0 }
            for (p in 0 until count) {
                presets.add(try { eq.getPresetName(p.toShort()) } catch (_: Exception) { "Preset $p" })
            }
        }

        return mapOf(
            "eqAvailable" to (eq != null),
            "bassAvailable" to (holder.bassBoost != null),
            "loudnessAvailable" to (holder.loudness != null),
            "virtualizerAvailable" to (holder.virtualizer != null),
            "bands" to bands,
            "minLevel" to (range.getOrNull(0)?.toInt() ?: -1500),
            "maxLevel" to (range.getOrNull(1)?.toInt() ?: 1500),
            "centerFreqsHz" to freqs,
            "bandLevels" to currentLevels,
            "presets" to presets,
        )
    }

    private fun emptyInfo(): Map<String, Any> = mapOf(
        "eqAvailable" to false,
        "bassAvailable" to false,
        "loudnessAvailable" to false,
        "virtualizerAvailable" to false,
        "bands" to 0,
        "minLevel" to -1500,
        "maxLevel" to 1500,
        "centerFreqsHz" to emptyList<Int>(),
        "bandLevels" to emptyList<Int>(),
        "presets" to emptyList<String>(),
    )
}
