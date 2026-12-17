package com.openplayer.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.SurfaceTexture
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.MediaMetadataRetriever
import android.media.MediaPlayer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.TextUtils
import android.util.TypedValue
import android.view.GestureDetector
import android.view.Gravity
import android.view.MotionEvent
import android.view.Surface
import android.view.TextureView
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.SeekBar
import android.widget.TextClock
import android.widget.TextView
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs

/// Native full-screen Lockscreen Player Activity with hardware-accelerated looping video,
/// photo wallpaper, or animated aurora fallback, live clock, and instant transport controls.
class LockscreenPlayerActivity : Activity(), TextureView.SurfaceTextureListener {
    companion object {
        const val EXTRA_PREVIEW = "preview"
    }

    private val uiHandler = Handler(Looper.getMainLooper())
    private var isPreview = false

    private lateinit var auroraView: AnimatedAuroraView
    private lateinit var photoView: ImageView
    private lateinit var textureView: TextureView
    private lateinit var dateView: TextView
    private lateinit var titleView: TextView
    private lateinit var artistView: TextView
    private lateinit var currentTimeView: TextView
    private lateinit var totalTimeView: TextView
    private lateinit var seekBar: SeekBar
    private lateinit var playPauseBtn: ImageButton
    private lateinit var swipeHintView: TextView

    private var mediaPlayer: MediaPlayer? = null
    private var surface: Surface? = null
    private var activeVideoPath: String? = null
    private var activePhotoPath: String? = null
    private var activeFit: String = "cover"
    private var videoWidth: Int = 0
    private var videoHeight: Int = 0
    private var videoRotation: Int = 0
    private var currentPhotoBitmap: Bitmap? = null
    private var draggingSeek = false

    private lateinit var gestureDetector: GestureDetector

    private val stateListener: (LockscreenState) -> Unit = { s ->
        applyState(s)
    }

    private val unlockReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (!isPreview && intent?.action == Intent.ACTION_USER_PRESENT) {
                finishSilently()
            }
        }
    }

    private val tickRunnable = object : Runnable {
        override fun run() {
            updateLiveProgress()
            uiHandler.postDelayed(this, 500L)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isPreview = intent?.getBooleanExtra(EXTRA_PREVIEW, false) == true

        configureLockscreenWindow()
        setContentView(buildUi())

        gestureDetector = GestureDetector(
            this,
            object : GestureDetector.SimpleOnGestureListener() {
                override fun onFling(
                    e1: MotionEvent?,
                    e2: MotionEvent,
                    velocityX: Float,
                    velocityY: Float,
                ): Boolean {
                    if (e1 == null) return false
                    val dy = e1.y - e2.y
                    val dx = abs(e1.x - e2.x)
                    if (dy > dp(72) && dy > dx && velocityY < -500f) {
                        dismissToUnlock()
                        return true
                    }
                    return false
                }
            },
        )

        val filter = IntentFilter(Intent.ACTION_USER_PRESENT)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(unlockReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(unlockReceiver, filter)
        }

        LockscreenBridge.addListener(stateListener)
        applyState(LockscreenBridge.state)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        if (intent != null) {
            isPreview = intent.getBooleanExtra(EXTRA_PREVIEW, isPreview)
            swipeHintView.text = if (isPreview) {
                "Свайп вверх — закрыть предпросмотр"
            } else {
                "Свайп вверх — разблокировать"
            }
        }
        applyState(LockscreenBridge.state)
    }

    override fun onResume() {
        super.onResume()
        LockscreenBridge.isLockscreenVisible = true
        updateDateLabel()
        if (auroraView.visibility == View.VISIBLE) {
            auroraView.startAnimation()
        }
        resumeVideoIfReady()
        uiHandler.removeCallbacks(tickRunnable)
        uiHandler.post(tickRunnable)
    }

    override fun onPause() {
        super.onPause()
        LockscreenBridge.isLockscreenVisible = false
        auroraView.stopAnimation()
        pauseVideoIfPlaying()
        uiHandler.removeCallbacks(tickRunnable)
    }

    override fun onDestroy() {
        LockscreenBridge.isLockscreenVisible = false
        LockscreenBridge.removeListener(stateListener)
        try {
            unregisterReceiver(unlockReceiver)
        } catch (_: Exception) {}
        uiHandler.removeCallbacks(tickRunnable)
        releaseVideo()
        currentPhotoBitmap?.recycle()
        currentPhotoBitmap = null
        super.onDestroy()
    }

    override fun dispatchTouchEvent(ev: MotionEvent): Boolean {
        if (::gestureDetector.isInitialized) {
            gestureDetector.onTouchEvent(ev)
        }
        return super.dispatchTouchEvent(ev)
    }

    private fun configureLockscreenWindow() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(false)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
        }
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        @Suppress("DEPRECATION")
        window.decorView.systemUiVisibility = (
            View.SYSTEM_UI_FLAG_LAYOUT_STABLE or
                View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
            )
    }

    private fun buildUi(): View {
        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.rgb(8, 11, 20))
        }

        // Layer 1: Animated default aurora background
        auroraView = AnimatedAuroraView(this)
        root.addView(
            auroraView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        // Layer 2: Photo wallpaper
        photoView = ImageView(this).apply {
            visibility = View.GONE
            scaleType = ImageView.ScaleType.CENTER_CROP
        }
        root.addView(
            photoView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        // Layer 3: Live animated looping video wallpaper
        textureView = TextureView(this).apply {
            visibility = View.GONE
            surfaceTextureListener = this@LockscreenPlayerActivity
        }
        root.addView(
            textureView,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )

        // Subtle top & bottom gradient scrims (center stays completely clean for video/wallpaper)
        val topScrim = View(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.argb(150, 0, 0, 0), Color.TRANSPARENT),
            )
        }
        root.addView(
            topScrim,
            FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(240), Gravity.TOP),
        )

        val bottomScrim = View(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.BOTTOM_TOP,
                intArrayOf(Color.argb(205, 0, 0, 0), Color.TRANSPARENT),
            )
        }
        root.addView(
            bottomScrim,
            FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(340), Gravity.BOTTOM),
        )

        // Main foreground layout
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(46), dp(20), dp(26))
        }

        // Top row: OpenPlayer badge + Close/Unlock button
        val topRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val brandPill = TextView(this).apply {
            text = "OPENPLAYER"
            setTextColor(Color.argb(220, 255, 255, 255))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.14f
            setPadding(dp(12), dp(6), dp(12), dp(6))
            background = GradientDrawable().apply {
                cornerRadius = dp(16).toFloat()
                setColor(Color.argb(95, 10, 14, 24))
                setStroke(dp(1), Color.argb(55, 255, 255, 255))
            }
        }
        topRow.addView(brandPill)

        topRow.addView(
            View(this),
            LinearLayout.LayoutParams(0, 1, 1f),
        )

        val closeBtn = ImageButton(this).apply {
            setImageResource(android.R.drawable.ic_menu_close_clear_cancel)
            imageTintList = ColorStateList.valueOf(Color.WHITE)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.argb(95, 10, 14, 24))
                setStroke(dp(1), Color.argb(55, 255, 255, 255))
            }
            contentDescription = "Закрыть"
            setOnClickListener { dismissToUnlock() }
        }
        topRow.addView(closeBtn, LinearLayout.LayoutParams(dp(40), dp(40)))
        content.addView(topRow)

        // Lockscreen Clock + Date
        val clockBox = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(0, dp(22), 0, 0)
        }
        val clockView = TextClock(this).apply {
            format24Hour = "HH:mm"
            format12Hour = "HH:mm"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 64f)
            typeface = Typeface.create("sans-serif-light", Typeface.NORMAL)
            setShadowLayer(12f, 0f, 4f, Color.argb(140, 0, 0, 0))
        }
        clockBox.addView(clockView)

        dateView = TextView(this).apply {
            setTextColor(Color.argb(215, 255, 255, 255))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            setShadowLayer(8f, 0f, 2f, Color.argb(140, 0, 0, 0))
        }
        updateDateLabel()
        clockBox.addView(dateView)
        content.addView(clockBox)

        // Open middle spacer so the live video / wallpaper is unobstructed
        content.addView(View(this), LinearLayout.LayoutParams(1, 0, 1f))

        // Bottom frosted glass player deck
        val deck = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(18), dp(20), dp(16))
            background = GradientDrawable().apply {
                cornerRadius = dp(26).toFloat()
                setColor(Color.argb(165, 12, 16, 28))
                setStroke(dp(1), Color.argb(46, 255, 255, 255))
            }
        }

        titleView = TextView(this).apply {
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 19f)
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            gravity = Gravity.CENTER_HORIZONTAL
        }
        deck.addView(titleView)

        artistView = TextView(this).apply {
            setTextColor(Color.argb(185, 230, 236, 250))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(0, dp(2), 0, dp(12))
        }
        deck.addView(artistView)

        seekBar = SeekBar(this).apply {
            max = 1000
            progressTintList = ColorStateList.valueOf(0xFF00E5A3.toInt())
            thumbTintList = ColorStateList.valueOf(Color.WHITE)
            progressBackgroundTintList = ColorStateList.valueOf(Color.argb(70, 255, 255, 255))
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(sb: SeekBar?, progress: Int, fromUser: Boolean) {
                    if (fromUser) {
                        val dur = LockscreenBridge.state.durationMs.coerceAtLeast(1L)
                        val targetMs = (dur * progress) / 1000L
                        currentTimeView.text = formatTime(targetMs)
                    }
                }

                override fun onStartTrackingTouch(sb: SeekBar?) {
                    draggingSeek = true
                }

                override fun onStopTrackingTouch(sb: SeekBar?) {
                    draggingSeek = false
                    val dur = LockscreenBridge.state.durationMs.coerceAtLeast(1L)
                    val targetMs = (dur * (sb?.progress ?: 0)) / 1000L
                    LockscreenBridge.sendCommand("seek", targetMs)
                }
            })
        }
        deck.addView(
            seekBar,
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT),
        )

        val timeRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(dp(4), dp(2), dp(4), dp(10))
        }
        currentTimeView = TextView(this).apply {
            text = "0:00"
            setTextColor(Color.argb(180, 255, 255, 255))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
        }
        totalTimeView = TextView(this).apply {
            text = "0:00"
            setTextColor(Color.argb(180, 255, 255, 255))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
        }
        timeRow.addView(currentTimeView)
        timeRow.addView(View(this), LinearLayout.LayoutParams(0, 1, 1f))
        timeRow.addView(totalTimeView)
        deck.addView(timeRow)

        // Controls row: Prev | Play/Pause | Next
        val controlsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
        }

        val prevBtn = ImageButton(this).apply {
            setImageResource(R.drawable.ic_widget_prev)
            imageTintList = ColorStateList.valueOf(Color.WHITE)
            background = null
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(dp(12), dp(12), dp(12), dp(12))
            contentDescription = "Предыдущий трек"
            setOnClickListener { LockscreenBridge.sendCommand("prev") }
        }

        playPauseBtn = ImageButton(this).apply {
            setImageResource(R.drawable.ic_widget_pause)
            imageTintList = ColorStateList.valueOf(Color.rgb(8, 12, 20))
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(dp(16), dp(16), dp(16), dp(16))
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0xFF00E5A3.toInt())
            }
            contentDescription = "Пауза / Воспроизведение"
            setOnClickListener { LockscreenBridge.sendCommand("toggle") }
        }

        val nextBtn = ImageButton(this).apply {
            setImageResource(R.drawable.ic_widget_next)
            imageTintList = ColorStateList.valueOf(Color.WHITE)
            background = null
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(dp(12), dp(12), dp(12), dp(12))
            contentDescription = "Следующий трек"
            setOnClickListener { LockscreenBridge.sendCommand("next") }
        }

        controlsRow.addView(prevBtn, LinearLayout.LayoutParams(dp(56), dp(56)))
        controlsRow.addView(View(this), LinearLayout.LayoutParams(dp(24), 1))
        controlsRow.addView(playPauseBtn, LinearLayout.LayoutParams(dp(64), dp(64)))
        controlsRow.addView(View(this), LinearLayout.LayoutParams(dp(24), 1))
        controlsRow.addView(nextBtn, LinearLayout.LayoutParams(dp(56), dp(56)))
        deck.addView(controlsRow)

        content.addView(deck)

        swipeHintView = TextView(this).apply {
            text = if (isPreview) {
                "Свайп вверх — закрыть предпросмотр"
            } else {
                "Свайп вверх — разблокировать"
            }
            setTextColor(Color.argb(170, 255, 255, 255))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(0, dp(14), 0, dp(6))
        }
        content.addView(swipeHintView)

        root.addView(
            content,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
        return root
    }

    private fun applyState(s: LockscreenState) {
        if (!isPreview && !s.enabled) {
            finishSilently()
            return
        }

        titleView.text = s.title
        artistView.text = s.artist
        totalTimeView.text = formatTime(s.durationMs)
        playPauseBtn.setImageResource(
            if (s.playing) R.drawable.ic_widget_pause else R.drawable.ic_widget_play,
        )
        (playPauseBtn.background as? GradientDrawable)?.setColor(s.seedColor)
        seekBar.progressTintList = ColorStateList.valueOf(s.seedColor)
        auroraView.setColors(s.seedColor, s.accentColor)
        updateLiveProgress()

        val path = s.mediaPath
        val fit = s.mediaFit
        val fileExists = !path.isNullOrEmpty() && File(path).exists()
        val isVideo = fileExists && isVideoFile(path!!)

        if (isVideo) {
            photoView.visibility = View.GONE
            auroraView.visibility = View.GONE
            auroraView.stopAnimation()
            textureView.visibility = View.VISIBLE
            activeFit = fit
            if (activeVideoPath != path) {
                activeVideoPath = path
                activePhotoPath = null
                startOrReloadVideo(path!!)
            } else {
                applyVideoTransform()
                resumeVideoIfReady()
            }
        } else if (fileExists) {
            releaseVideo()
            activeVideoPath = null
            textureView.visibility = View.GONE
            auroraView.visibility = View.GONE
            auroraView.stopAnimation()
            photoView.visibility = View.VISIBLE
            photoView.scaleType = when (fit) {
                "fill" -> ImageView.ScaleType.FIT_XY
                "contain" -> ImageView.ScaleType.FIT_CENTER
                else -> ImageView.ScaleType.CENTER_CROP
            }
            if (activePhotoPath != path) {
                activePhotoPath = path
                loadPhotoAsync(path!!)
            }
        } else {
            releaseVideo()
            activeVideoPath = null
            activePhotoPath = null
            textureView.visibility = View.GONE
            photoView.visibility = View.GONE
            auroraView.visibility = View.VISIBLE
            auroraView.startAnimation()
        }
    }

    private fun loadPhotoAsync(path: String) {
        Thread {
            val bmp = try {
                val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(path, opts)
                val maxDim = 1600
                var sample = 1
                while (opts.outWidth / sample > maxDim || opts.outHeight / sample > maxDim) {
                    sample *= 2
                }
                BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
            } catch (_: Exception) {
                null
            }
            uiHandler.post {
                if (activePhotoPath == path && bmp != null && !isDestroyed) {
                    val old = currentPhotoBitmap
                    currentPhotoBitmap = bmp
                    photoView.setImageBitmap(bmp)
                    if (old != null && old != bmp) old.recycle()
                } else {
                    bmp?.recycle()
                }
            }
        }.start()
    }

    private fun startOrReloadVideo(path: String) {
        releaseVideo()
        val surf = surface
        if (surf == null) {
            // SurfaceTexture callback will trigger startOrReloadVideo once ready
            return
        }
        videoRotation = readVideoRotation(path)
        try {
            val mp = MediaPlayer().apply {
                setDataSource(path)
                setSurface(surf)
                isLooping = true
                setVolume(0f, 0f)
                setOnVideoSizeChangedListener { _, w, h ->
                    this@LockscreenPlayerActivity.videoWidth = w
                    this@LockscreenPlayerActivity.videoHeight = h
                    applyVideoTransform()
                }
                setOnPreparedListener { player ->
                    this@LockscreenPlayerActivity.videoWidth = player.videoWidth
                    this@LockscreenPlayerActivity.videoHeight = player.videoHeight
                    applyVideoTransform()
                    player.setVolume(0f, 0f)
                    player.isLooping = true
                    if (!isFinishing && !isDestroyed) {
                        player.start()
                    }
                }
                setOnErrorListener { _, _, _ ->
                    // Gracefully fall back to animated aurora if a codec fails
                    textureView.visibility = View.GONE
                    auroraView.visibility = View.VISIBLE
                    auroraView.startAnimation()
                    true
                }
                prepareAsync()
            }
            mediaPlayer = mp
        } catch (_: Exception) {
            textureView.visibility = View.GONE
            auroraView.visibility = View.VISIBLE
            auroraView.startAnimation()
        }
    }

    private fun readVideoRotation(path: String): Int {
        val mmr = MediaMetadataRetriever()
        return try {
            mmr.setDataSource(path)
            mmr.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
        } catch (_: Exception) {
            0
        } finally {
            try { mmr.release() } catch (_: Exception) {}
        }
    }

    private fun applyVideoTransform() {
        val viewW = textureView.width.toFloat()
        val viewH = textureView.height.toFloat()
        if (viewW <= 0f || viewH <= 0f || videoWidth <= 0 || videoHeight <= 0) return

        val swapped = videoRotation == 90 || videoRotation == 270
        val vidW = (if (swapped) videoHeight else videoWidth).toFloat()
        val vidH = (if (swapped) videoWidth else videoHeight).toFloat()

        val matrix = Matrix()
        val cx = viewW / 2f
        val cy = viewH / 2f

        if (activeFit == "fill") {
            // TextureView default already fills (1, 1) -> exact stretch
            textureView.setTransform(matrix)
            return
        }

        val viewAspect = viewW / viewH
        val vidAspect = vidW / vidH
        var sx = 1f
        var sy = 1f

        when (activeFit) {
            "contain" -> {
                if (vidAspect > viewAspect) {
                    sy = viewAspect / vidAspect
                } else {
                    sx = vidAspect / viewAspect
                }
            }
            "fitWidth" -> {
                sy = viewAspect / vidAspect
            }
            "fitHeight" -> {
                sx = vidAspect / viewAspect
            }
            else -> { // "cover"
                if (vidAspect > viewAspect) {
                    sx = vidAspect / viewAspect
                } else {
                    sy = viewAspect / vidAspect
                }
            }
        }

        matrix.setScale(sx, sy, cx, cy)
        textureView.setTransform(matrix)
    }

    private fun resumeVideoIfReady() {
        try {
            val mp = mediaPlayer
            if (mp != null && !mp.isPlaying) {
                mp.start()
            } else if (mp == null && activeVideoPath != null && surface != null) {
                startOrReloadVideo(activeVideoPath!!)
            }
        } catch (_: Exception) {}
    }

    private fun pauseVideoIfPlaying() {
        try {
            val mp = mediaPlayer
            if (mp != null && mp.isPlaying) {
                mp.pause()
            }
        } catch (_: Exception) {}
    }

    private fun releaseVideo() {
        val mp = mediaPlayer
        mediaPlayer = null
        if (mp != null) {
            try { mp.stop() } catch (_: Exception) {}
            try { mp.release() } catch (_: Exception) {}
        }
    }

    override fun onSurfaceTextureAvailable(st: SurfaceTexture, width: Int, height: Int) {
        surface?.release()
        surface = Surface(st)
        val path = activeVideoPath
        if (path != null) {
            startOrReloadVideo(path)
        }
    }

    override fun onSurfaceTextureSizeChanged(st: SurfaceTexture, width: Int, height: Int) {
        applyVideoTransform()
    }

    override fun onSurfaceTextureDestroyed(st: SurfaceTexture): Boolean {
        releaseVideo()
        surface?.release()
        surface = null
        return true
    }

    override fun onSurfaceTextureUpdated(st: SurfaceTexture) {}

    private fun updateLiveProgress() {
        if (draggingSeek) return
        val s = LockscreenBridge.state
        val dur = s.durationMs
        val pos = s.currentPositionMs()
        currentTimeView.text = formatTime(pos)
        totalTimeView.text = formatTime(dur)
        if (dur > 0L) {
            seekBar.progress = ((pos * 1000L) / dur).toInt().coerceIn(0, 1000)
        } else {
            seekBar.progress = 0
        }
    }

    private fun updateDateLabel() {
        val fmt = SimpleDateFormat("EEE, d MMM", Locale("ru"))
        dateView.text = fmt.format(Date())
    }

    private fun dismissToUnlock() {
        if (!isPreview && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            if (km?.isKeyguardLocked == true) {
                try {
                    km.requestDismissKeyguard(this, null)
                } catch (_: Exception) {}
            }
        }
        finishSilently()
    }

    private fun finishSilently() {
        finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }

    private fun isVideoFile(path: String): Boolean {
        val lower = path.lowercase(Locale.ROOT)
        return lower.endsWith(".mp4") ||
            lower.endsWith(".mov") ||
            lower.endsWith(".m4v") ||
            lower.endsWith(".webm") ||
            lower.endsWith(".mkv") ||
            lower.endsWith(".3gp")
    }

    private fun formatTime(ms: Long): String {
        val totalSec = (ms / 1000L).coerceAtLeast(0L)
        val mins = totalSec / 60L
        val secs = totalSec % 60L
        return "$mins:${secs.padLeftZero()}"
    }

    private fun Long.padLeftZero(): String = if (this < 10) "0$this" else "$this"

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()
    }
}
