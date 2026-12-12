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
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.view.KeyEvent
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.io.File

class NowPlayingWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val title = widgetData.getString("widget_title", "OpenPlayer") ?: "OpenPlayer"
        val artist = widgetData.getString("widget_artist", "Выберите трек") ?: "Выберите трек"
        val playing = widgetData.getBoolean("widget_playing", false)
        val coverPath = widgetData.getString("widget_cover", null)

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openAppPending = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val prevPending = mediaButtonIntent(context, 1, KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        val playPausePending = mediaButtonIntent(context, 2, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
        val nextPending = mediaButtonIntent(context, 3, KeyEvent.KEYCODE_MEDIA_NEXT)

        val roundedCover = decodeRoundedCover(context, coverPath)

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_now_playing)
            views.setTextViewText(R.id.widget_badge, if (playing) "ИГРАЕТ СЕЙЧАС" else "OPENPLAYER")
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_artist, artist)
            views.setImageViewResource(
                R.id.widget_play_pause,
                if (playing) R.drawable.ic_widget_pause else R.drawable.ic_widget_play,
            )

            if (roundedCover != null) {
                views.setImageViewBitmap(R.id.widget_cover, roundedCover)
            } else {
                views.setImageViewResource(R.id.widget_cover, R.drawable.ic_widget_note)
            }

            views.setOnClickPendingIntent(R.id.widget_root, openAppPending)
            views.setOnClickPendingIntent(R.id.widget_prev, prevPending)
            views.setOnClickPendingIntent(R.id.widget_play_pause, playPausePending)
            views.setOnClickPendingIntent(R.id.widget_next, nextPending)

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun decodeRoundedCover(context: Context, coverPath: String?): Bitmap? {
        if (coverPath.isNullOrEmpty()) return null
        val file = File(coverPath)
        if (!file.exists()) return null
        return try {
            val opts = BitmapFactory.Options().apply { inSampleSize = 2 }
            val src = BitmapFactory.decodeFile(file.absolutePath, opts) ?: return null
            val targetSize = (56 * context.resources.displayMetrics.density).toInt().coerceIn(96, 256)
            val scaled = Bitmap.createScaledBitmap(src, targetSize, targetSize, true)
            if (scaled != src) src.recycle()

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
