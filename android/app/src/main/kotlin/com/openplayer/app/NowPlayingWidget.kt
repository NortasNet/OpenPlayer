package com.openplayer.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.io.File

open class NowPlayingWidget : HomeWidgetProvider() {
    companion object {
        const val ACTION_TOGGLE_FAV = "com.openplayer.app.ACTION_WIDGET_TOGGLE_FAV"
    }

    open val layoutResId: Int get() = R.layout.widget_now_playing
    open val isLarge: Boolean get() = false

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TOGGLE_FAV) {
            WidgetActionBridge.dispatchToggleFavorite()
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val title = widgetData.getString("widget_title", "OpenPlayer") ?: "OpenPlayer"
        val artist = widgetData.getString("widget_artist", "Выберите трек") ?: "Выберите трек"
        val playing = widgetData.getBoolean("widget_playing", false)
        val favorite = widgetData.getBoolean("widget_favorite", false)
        val coverPath = widgetData.getString("widget_cover", null)
        val style = widgetData.getString("widget_style", "artworkCard") ?: "artworkCard"
        val opacity = widgetData.getInt("widget_opacity", 214).coerceIn(64, 255)
        val showFav = widgetData.getBoolean("widget_show_fav", true)
        val seedColor = widgetData.getInt("widget_seed", 0xFF00E5A3.toInt())
        val accentColor = widgetData.getInt("widget_accent", 0xFF38BDF8.toInt())
        val progress = widgetData.getInt("widget_progress", 0).coerceIn(0, 1000)
        val posMs = widgetData.getInt("widget_pos_ms", 0).coerceAtLeast(0)
        val durMs = widgetData.getInt("widget_dur_ms", 0).coerceAtLeast(0)

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openAppPending = PendingIntent.getActivity(
            context,
            if (isLarge) 10 else 0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val prevPending = mediaButtonIntent(context, 1, KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        val playPausePending = mediaButtonIntent(context, 2, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
        val nextPending = mediaButtonIntent(context, 3, KeyEvent.KEYCODE_MEDIA_NEXT)

        val favIntent = Intent(context, NowPlayingWidget::class.java).apply {
            action = ACTION_TOGGLE_FAV
        }
        val favPending = PendingIntent.getBroadcast(
            context,
            4,
            favIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val useIosLayout = isLarge && style == "iosCard"
        val useSplitLayout = isLarge && style == "splitCover"
        val activeLayoutId = when {
            useIosLayout -> R.layout.widget_now_playing_ios
            useSplitLayout -> R.layout.widget_now_playing_split
            else -> layoutResId
        }

        val bgBitmap = renderWidgetBackdrop(
            width = if (isLarge) 440 else 360,
            height = if (isLarge) 220 else 100,
            style = style,
            opacity = opacity,
            seedColor = seedColor,
            accentColor = accentColor,
            coverPath = coverPath,
            drawLeftSplitCover = useSplitLayout,
        )
        val roundedCover = if (!useSplitLayout) {
            decodeRoundedCover(context, coverPath, cornerFactor = if (useIosLayout) 0.16f else 0.22f)
        } else {
            null
        }

        val elapsedText = formatTime(posMs)
        val remainingText = if (durMs > 0) "-${formatTime((durMs - posMs).coerceAtLeast(0))}" else "-0:00"

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, activeLayoutId)
            views.setImageViewBitmap(R.id.widget_bg_image, bgBitmap)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_artist, artist)
            views.setImageViewResource(
                R.id.widget_play_pause,
                if (playing) R.drawable.ic_widget_pause else R.drawable.ic_widget_play,
            )

            views.setViewVisibility(R.id.widget_fav, if (showFav) View.VISIBLE else View.GONE)
            views.setImageViewResource(
                R.id.widget_fav,
                if (favorite) R.drawable.ic_widget_heart_filled else R.drawable.ic_widget_heart_outline,
            )

            if (!useIosLayout && !useSplitLayout) {
                views.setTextViewText(
                    R.id.widget_badge,
                    if (playing) "ИГРАЕТ СЕЙЧАС" else "OPENPLAYER",
                )
                views.setTextColor(R.id.widget_badge, seedColor or 0xFF000000.toInt())
            }

            if (!useSplitLayout) {
                if (roundedCover != null) {
                    views.setImageViewBitmap(R.id.widget_cover, roundedCover)
                } else {
                    views.setImageViewResource(R.id.widget_cover, R.drawable.ic_widget_note)
                }
            }

            if (isLarge && !useSplitLayout) {
                views.setProgressBar(R.id.widget_progress, 1000, progress, false)
            }
            if (useIosLayout) {
                views.setTextViewText(R.id.widget_elapsed, elapsedText)
                views.setTextViewText(R.id.widget_remaining, remainingText)
            }

            views.setOnClickPendingIntent(R.id.widget_root, openAppPending)
            views.setOnClickPendingIntent(R.id.widget_fav, favPending)
            views.setOnClickPendingIntent(R.id.widget_prev, prevPending)
            views.setOnClickPendingIntent(R.id.widget_play_pause, playPausePending)
            views.setOnClickPendingIntent(R.id.widget_next, nextPending)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun formatTime(ms: Int): String {
        val totalSec = (ms / 1000).coerceAtLeast(0)
        val min = totalSec / 60
        val sec = totalSec % 60
        return String.format("%d:%02d", min, sec)
    }

    private fun extractDominantTint(coverPath: String?, fallbackColor: Int): Int {
        if (!coverPath.isNullOrEmpty()) {
            val file = File(coverPath)
            if (file.exists()) {
                try {
                    val opts = BitmapFactory.Options().apply { inSampleSize = 4 }
                    val bmp = BitmapFactory.decodeFile(file.absolutePath, opts)
                    if (bmp != null && bmp.width > 0 && bmp.height > 0) {
                        val small = Bitmap.createScaledBitmap(bmp, 16, 16, true)
                        if (small != bmp) bmp.recycle()
                        var rSum = 0.0
                        var gSum = 0.0
                        var bSum = 0.0
                        var wSum = 0.0
                        val hsv = FloatArray(3)
                        for (y in 0 until 16) {
                            for (x in 0 until 16) {
                                val px = small.getPixel(x, y)
                                Color.colorToHSV(px, hsv)
                                val weight = 0.35 + hsv[1] * 1.4
                                rSum += Color.red(px) * weight
                                gSum += Color.green(px) * weight
                                bSum += Color.blue(px) * weight
                                wSum += weight
                            }
                        }
                        small.recycle()
                        if (wSum > 0.0) {
                            val avg = Color.rgb(
                                (rSum / wSum).toInt().coerceIn(0, 255),
                                (gSum / wSum).toInt().coerceIn(0, 255),
                                (bSum / wSum).toInt().coerceIn(0, 255),
                            )
                            Color.colorToHSV(avg, hsv)
                            // Keep readable contrast for white widget typography
                            hsv[1] = hsv[1].coerceIn(0.18f, 0.72f)
                            hsv[2] = hsv[2].coerceIn(0.32f, 0.58f)
                            return Color.HSVToColor(hsv)
                        }
                    }
                } catch (_: Exception) {}
            }
        }
        val hsv = FloatArray(3)
        Color.colorToHSV(fallbackColor, hsv)
        hsv[1] = hsv[1].coerceIn(0.25f, 0.65f)
        hsv[2] = hsv[2].coerceIn(0.34f, 0.54f)
        return Color.HSVToColor(hsv)
    }

    private fun shiftBrightness(color: Int, factor: Float): Int {
        val r = (Color.red(color) * factor).toInt().coerceIn(0, 255)
        val g = (Color.green(color) * factor).toInt().coerceIn(0, 255)
        val b = (Color.blue(color) * factor).toInt().coerceIn(0, 255)
        return Color.rgb(r, g, b)
    }

    private fun renderWidgetBackdrop(
        width: Int,
        height: Int,
        style: String,
        opacity: Int,
        seedColor: Int,
        accentColor: Int,
        coverPath: String?,
        drawLeftSplitCover: Boolean,
    ): Bitmap {
        val out = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val rect = RectF(0f, 0f, width.toFloat(), height.toFloat())
        val radius = if (isLarge) 34f else 24f

        val content = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val c = Canvas(content)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

        if (drawLeftSplitCover) {
            val splitX = width * 0.46f
            val tint = extractDominantTint(coverPath, seedColor)
            val rightTop = shiftBrightness(tint, 1.08f)
            val rightBot = shiftBrightness(tint, 0.72f)

            // Right half: tinted frosted gradient matching cover artwork
            paint.shader = LinearGradient(
                splitX, 0f, width.toFloat(), height.toFloat(),
                Color.argb(opacity, Color.red(rightTop), Color.green(rightTop), Color.blue(rightTop)),
                Color.argb(opacity, Color.red(rightBot), Color.green(rightBot), Color.blue(rightBot)),
                Shader.TileMode.CLAMP,
            )
            c.drawRect(RectF(splitX, 0f, width.toFloat(), height.toFloat()), paint)
            paint.shader = null

            // Left half: full-bleed cover/wallpaper flush to top/bottom/left corners
            var drewSplitPhoto = false
            if (!coverPath.isNullOrEmpty()) {
                val file = File(coverPath)
                if (file.exists()) {
                    try {
                        val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
                        val src = BitmapFactory.decodeFile(file.absolutePath, opts)
                        if (src != null && src.width > 0 && src.height > 0) {
                            c.save()
                            c.clipRect(0f, 0f, splitX, height.toFloat())
                            val scale = maxOf(
                                splitX / src.width,
                                height.toFloat() / src.height,
                            )
                            val dw = src.width * scale
                            val dh = src.height * scale
                            val left = (splitX - dw) * 0.5f
                            val top = (height - dh) * 0.5f
                            val imgPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
                            c.drawBitmap(src, null, RectF(left, top, left + dw, top + dh), imgPaint)
                            src.recycle()
                            c.restore()
                            drewSplitPhoto = true
                        }
                    } catch (_: Exception) {}
                }
            }
            if (!drewSplitPhoto) {
                paint.shader = LinearGradient(
                    0f, 0f, splitX, height.toFloat(),
                    seedColor or 0xFF000000.toInt(),
                    accentColor or 0xFF000000.toInt(),
                    Shader.TileMode.CLAMP,
                )
                c.drawRect(RectF(0f, 0f, splitX, height.toFloat()), paint)
                paint.shader = null
            }

            // Soft divider sheen between photo and panel
            paint.color = Color.argb(38, 255, 255, 255)
            c.drawRect(RectF(splitX - 0.8f, 0f, splitX + 0.8f, height.toFloat()), paint)
        } else if (style == "iosCard" || style == "splitCover") {
            val tint = extractDominantTint(coverPath, seedColor)
            val cTop = shiftBrightness(tint, 1.18f)
            val cBot = shiftBrightness(tint, 0.76f)
            paint.shader = LinearGradient(
                0f, 0f, width.toFloat(), height.toFloat(),
                Color.argb(opacity, Color.red(cTop), Color.green(cTop), Color.blue(cTop)),
                Color.argb(opacity, Color.red(cBot), Color.green(cBot), Color.blue(cBot)),
                Shader.TileMode.CLAMP,
            )
            c.drawRect(rect, paint)
            paint.shader = null
        } else {
            val useArtwork = style == "artworkCard"
            var drewPhoto = false
            if (useArtwork && !coverPath.isNullOrEmpty()) {
                val file = File(coverPath)
                if (file.exists()) {
                    try {
                        val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
                        val src = BitmapFactory.decodeFile(file.absolutePath, opts)
                        if (src != null && src.width > 0 && src.height > 0) {
                            val scale = maxOf(
                                width.toFloat() / src.width,
                                height.toFloat() / src.height,
                            )
                            val dw = src.width * scale
                            val dh = src.height * scale
                            val left = (width - dw) * 0.5f
                            val top = (height - dh) * 0.5f
                            val drawPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
                            drawPaint.alpha = opacity
                            c.drawBitmap(src, null, RectF(left, top, left + dw, top + dh), drawPaint)
                            src.recycle()

                            val scrimAlphaTop = (opacity * 0.42f).toInt().coerceIn(30, 140)
                            val scrimAlphaBot = (opacity * 0.78f).toInt().coerceIn(70, 215)
                            paint.shader = LinearGradient(
                                0f, 0f, 0f, height.toFloat(),
                                Color.argb(scrimAlphaTop, 7, 10, 18),
                                Color.argb(scrimAlphaBot, 6, 9, 16),
                                Shader.TileMode.CLAMP,
                            )
                            c.drawRect(rect, paint)
                            paint.shader = null
                            drewPhoto = true
                        }
                    } catch (_: Exception) {}
                }
            }

            if (!drewPhoto) {
                when (style) {
                    "minimalDark" -> {
                        paint.color = Color.argb(opacity, 11, 14, 20)
                        c.drawRect(rect, paint)
                    }
                    "glassCompact" -> {
                        val c1 = Color.argb((opacity * 0.90f).toInt(), 20, 27, 42)
                        val c2 = Color.argb((opacity * 0.86f).toInt(), 12, 16, 28)
                        paint.shader = LinearGradient(0f, 0f, width.toFloat(), height.toFloat(), c1, c2, Shader.TileMode.CLAMP)
                        c.drawRect(rect, paint)
                        paint.shader = null
                    }
                    else -> {
                        val r1 = (Color.red(seedColor) * 0.35f).toInt()
                        val g1 = (Color.green(seedColor) * 0.35f).toInt()
                        val b1 = (Color.blue(seedColor) * 0.35f).toInt()
                        val r2 = (Color.red(accentColor) * 0.25f).toInt()
                        val g2 = (Color.green(accentColor) * 0.25f).toInt()
                        val b2 = (Color.blue(accentColor) * 0.25f).toInt()
                        paint.shader = LinearGradient(
                            0f, 0f, width.toFloat(), height.toFloat(),
                            Color.argb(opacity, r1.coerceAtLeast(10), g1.coerceAtLeast(14), b1.coerceAtLeast(22)),
                            Color.argb(opacity, r2.coerceAtLeast(8), g2.coerceAtLeast(10), b2.coerceAtLeast(18)),
                            Shader.TileMode.CLAMP,
                        )
                        c.drawRect(rect, paint)
                        paint.shader = null
                    }
                }
            }
        }

        // Mask into rounded rectangle
        val maskPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        canvas.drawRoundRect(rect, radius, radius, maskPaint)
        maskPaint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(content, 0f, 0f, maskPaint)
        content.recycle()

        // Crisp subtle border highlight
        val borderPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.style = Paint.Style.STROKE
            strokeWidth = 1.6f
            color = when (style) {
                "minimalDark" -> Color.argb(32, 255, 255, 255)
                "iosCard", "splitCover" -> Color.argb(56, 255, 255, 255)
                else -> Color.argb(65, Color.red(seedColor), Color.green(seedColor), Color.blue(seedColor))
            }
        }
        val inset = 1f
        canvas.drawRoundRect(
            RectF(inset, inset, width - inset, height - inset),
            radius,
            radius,
            borderPaint,
        )

        return out
    }

    private fun decodeRoundedCover(
        context: Context,
        coverPath: String?,
        cornerFactor: Float = 0.22f,
    ): Bitmap? {
        if (coverPath.isNullOrEmpty()) return null
        val file = File(coverPath)
        if (!file.exists()) return null
        return try {
            val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
            val src = BitmapFactory.decodeFile(file.absolutePath, opts) ?: return null
            val targetSize = (80 * context.resources.displayMetrics.density).toInt().coerceIn(120, 240)
            val minSide = minOf(src.width, src.height)
            val cropX = (src.width - minSide) / 2
            val cropY = (src.height - minSide) / 2
            val square = Bitmap.createBitmap(src, cropX, cropY, minSide, minSide)
            if (square != src) src.recycle()
            val scaled = Bitmap.createScaledBitmap(square, targetSize, targetSize, true)
            if (scaled != square) square.recycle()

            val out = Bitmap.createBitmap(targetSize, targetSize, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(out)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            val rect = Rect(0, 0, targetSize, targetSize)
            val radius = targetSize * cornerFactor
            canvas.drawRoundRect(RectF(rect), radius, radius, paint)
            paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
            canvas.drawBitmap(scaled, rect, rect, paint)
            scaled.recycle()
            out
        } catch (_: Exception) {
            null
        }
    }

    private fun mediaButtonIntent(context: Context, requestCode: Int, keyCode: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            component = ComponentName(context, "com.ryanheise.audioservice.MediaButtonReceiver")
            putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
