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

        val bgBitmap = renderWidgetBackdrop(
            width = if (isLarge) 360 else 340,
            height = if (isLarge) 188 else 96,
            style = style,
            opacity = opacity,
            seedColor = seedColor,
            accentColor = accentColor,
            coverPath = coverPath,
        )
        val roundedCover = decodeRoundedCover(context, coverPath)

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, layoutResId)
            views.setImageViewBitmap(R.id.widget_bg_image, bgBitmap)
            views.setTextViewText(
                R.id.widget_badge,
                if (playing) "ИГРАЕТ СЕЙЧАС" else "OPENPLAYER",
            )
            views.setTextColor(R.id.widget_badge, seedColor or 0xFF000000.toInt())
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

            if (roundedCover != null) {
                views.setImageViewBitmap(R.id.widget_cover, roundedCover)
            } else {
                views.setImageViewResource(R.id.widget_cover, R.drawable.ic_widget_note)
            }

            if (isLarge) {
                views.setProgressBar(R.id.widget_progress, 1000, progress, false)
            }

            views.setOnClickPendingIntent(R.id.widget_root, openAppPending)
            views.setOnClickPendingIntent(R.id.widget_fav, favPending)
            views.setOnClickPendingIntent(R.id.widget_prev, prevPending)
            views.setOnClickPendingIntent(R.id.widget_play_pause, playPausePending)
            views.setOnClickPendingIntent(R.id.widget_next, nextPending)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun renderWidgetBackdrop(
        width: Int,
        height: Int,
        style: String,
        opacity: Int,
        seedColor: Int,
        accentColor: Int,
        coverPath: String?,
    ): Bitmap {
        val out = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val rect = RectF(0f, 0f, width.toFloat(), height.toFloat())
        val radius = if (isLarge) 28f else 24f

        // Build content onto an offscreen bitmap then mask with rounded rect
        val content = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val c = Canvas(content)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)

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

                        // Dark gradient readability scrim over wallpaper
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
                    // artworkCard fallback gradient in theme colors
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
            color = if (style == "minimalDark") {
                Color.argb(32, 255, 255, 255)
            } else {
                Color.argb(65, Color.red(seedColor), Color.green(seedColor), Color.blue(seedColor))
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

    private fun decodeRoundedCover(context: Context, coverPath: String?): Bitmap? {
        if (coverPath.isNullOrEmpty()) return null
        val file = File(coverPath)
        if (!file.exists()) return null
        return try {
            val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
            val src = BitmapFactory.decodeFile(file.absolutePath, opts) ?: return null
            val targetSize = (56 * context.resources.displayMetrics.density).toInt().coerceIn(96, 180)
            // Center-crop square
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
            val radius = targetSize * 0.22f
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
