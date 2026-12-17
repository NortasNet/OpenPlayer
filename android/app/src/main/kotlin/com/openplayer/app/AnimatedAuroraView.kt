package com.openplayer.app

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.view.View
import android.view.animation.LinearInterpolator
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/// Lightweight 60fps animated obsidian aurora view used on the lockscreen
/// whenever the user has not uploaded a custom photo or video wallpaper.
class AnimatedAuroraView(context: Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private var seedColor: Int = 0xFF00E5A3.toInt()
    private var accentColor: Int = 0xFF38BDF8.toInt()
    private var phase: Float = 0f
    private var animator: ValueAnimator? = null

    fun setColors(seed: Int, accent: Int) {
        if (seedColor != seed || accentColor != accent) {
            seedColor = seed
            accentColor = accent
            invalidate()
        }
    }

    fun startAnimation() {
        if (animator?.isRunning == true) return
        animator = ValueAnimator.ofFloat(0f, (2.0 * PI).toFloat()).apply {
            duration = 14000L
            repeatCount = ValueAnimator.INFINITE
            interpolator = LinearInterpolator()
            addUpdateListener { anim ->
                phase = anim.animatedValue as Float
                invalidate()
            }
            start()
        }
    }

    fun stopAnimation() {
        animator?.cancel()
        animator = null
    }

    override fun onDetachedFromWindow() {
        stopAnimation()
        super.onDetachedFromWindow()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat().coerceAtLeast(1f)
        val h = height.toFloat().coerceAtLeast(1f)

        // Deep midnight base gradient
        paint.shader = LinearGradient(
            0f, 0f, w, h,
            intArrayOf(
                Color.rgb(8, 11, 20),
                Color.rgb(14, 20, 34),
                Color.rgb(6, 8, 15),
            ),
            floatArrayOf(0f, 0.52f, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRect(0f, 0f, w, h, paint)

        // Drifting orb 1 (seed color)
        val x1 = w * (0.30f + 0.22f * cos(phase.toDouble()).toFloat())
        val y1 = h * (0.28f + 0.14f * sin((phase * 1.1f).toDouble()).toFloat())
        val r1 = maxOf(w, h) * 0.56f
        val c1 = Color.argb(128, Color.red(seedColor), Color.green(seedColor), Color.blue(seedColor))
        paint.shader = RadialGradient(
            x1, y1, r1,
            intArrayOf(c1, Color.TRANSPARENT),
            floatArrayOf(0f, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRect(0f, 0f, w, h, paint)

        // Drifting orb 2 (accent color)
        val x2 = w * (0.72f + 0.22f * sin((phase * 0.9f + 1.2f).toDouble()).toFloat())
        val y2 = h * (0.64f + 0.16f * cos((phase * 0.8f).toDouble()).toFloat())
        val r2 = maxOf(w, h) * 0.52f
        val c2 = Color.argb(115, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor))
        paint.shader = RadialGradient(
            x2, y2, r2,
            intArrayOf(c2, Color.TRANSPARENT),
            floatArrayOf(0f, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRect(0f, 0f, w, h, paint)

        // Soft pulsing center glow
        val pulse = 0.5f + 0.5f * sin((phase * 2.0f).toDouble()).toFloat()
        val x3 = w * (0.50f + 0.10f * cos((phase * 1.4f).toDouble()).toFloat())
        val y3 = h * (0.46f + 0.08f * sin((phase * 1.3f).toDouble()).toFloat())
        val r3 = maxOf(w, h) * (0.32f + 0.06f * pulse)
        val c3 = Color.argb((42 + (28 * pulse).toInt()), Color.red(seedColor), Color.green(seedColor), Color.blue(seedColor))
        paint.shader = RadialGradient(
            x3, y3, r3,
            intArrayOf(c3, Color.TRANSPARENT),
            floatArrayOf(0f, 1f),
            Shader.TileMode.CLAMP,
        )
        canvas.drawRect(0f, 0f, w, h, paint)
        paint.shader = null
    }
}
