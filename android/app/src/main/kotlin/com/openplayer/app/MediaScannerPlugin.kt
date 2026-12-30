package com.openplayer.app

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Rect
import android.graphics.Shader
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.InputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

class MediaScannerPlugin(private val context: Context) : MethodChannel.MethodCallHandler {
    private val executor = Executors.newFixedThreadPool(3)
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scan" -> {
                val minDurationMs = call.argument<Int>("minDurationMs") ?: 10000
                executor.execute {
                    try {
                        val tracks = queryAudio(minDurationMs)
                        mainHandler.post { result.success(tracks) }
                    } catch (e: Exception) {
                        mainHandler.post { result.error("SCAN_ERROR", e.message, null) }
                    }
                }
            }
            "extractCover" -> {
                val uriStr = call.argument<String>("uri") ?: ""
                val path = call.argument<String>("path") ?: ""
                val destPath = call.argument<String>("destPath") ?: ""
                executor.execute {
                    val ok = extractCoverToFile(uriStr, path, destPath)
                    mainHandler.post { result.success(ok) }
                }
            }
            "extractVideoFrame" -> {
                val videoPath = call.argument<String>("videoPath") ?: ""
                val destPath = call.argument<String>("destPath") ?: ""
                executor.execute {
                    val ok = extractVideoFrameToFile(videoPath, destPath)
                    mainHandler.post { result.success(ok) }
                }
            }
            "renderDefaultArt" -> {
                val seedColor = (call.argument<Number>("seedColor")?.toLong() ?: 0xFF00E5A3L).toInt()
                val accentColor = (call.argument<Number>("accentColor")?.toLong() ?: 0xFF38BDF8L).toInt()
                val destPath = call.argument<String>("destPath") ?: ""
                executor.execute {
                    val ok = renderDefaultArtToFile(seedColor, accentColor, destPath)
                    mainHandler.post { result.success(ok) }
                }
            }
            "saveDownloadedAudio" -> {
                val tempPath = call.argument<String>("tempPath") ?: ""
                val fileName = call.argument<String>("fileName") ?: "track.mp3"
                val mimeType = call.argument<String>("mimeType") ?: "audio/mpeg"
                val title = call.argument<String>("title") ?: ""
                val artist = call.argument<String>("artist") ?: ""
                val album = call.argument<String>("album") ?: ""
                executor.execute {
                    try {
                        val saved = saveDownloadedAudio(
                            tempPath = tempPath,
                            fileName = fileName,
                            mimeType = mimeType,
                            title = title,
                            artist = artist,
                            album = album,
                        )
                        mainHandler.post { result.success(saved) }
                    } catch (e: Exception) {
                        mainHandler.post { result.error("SAVE_AUDIO_ERROR", e.message, null) }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun isDecodableImage(bytes: ByteArray?): Boolean {
        if (bytes == null || bytes.size < 32) return false
        return try {
            val opts = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, opts)
            opts.outWidth > 0 && opts.outHeight > 0
        } catch (_: Exception) {
            false
        }
    }

    private fun writeImageBytes(destFile: File, bytes: ByteArray): Boolean {
        if (!isDecodableImage(bytes)) return false
        return try {
            FileOutputStream(destFile).use { it.write(bytes) }
            destFile.exists() && destFile.length() > 32
        } catch (_: Exception) {
            false
        }
    }

    private fun extractViaRetriever(uriStr: String, path: String): ByteArray? {
        // 1a. Try ParcelFileDescriptor (most reliable under Scoped Storage / ColorOS / MIUI)
        if (uriStr.isNotEmpty()) {
            val retriever = MediaMetadataRetriever()
            try {
                context.contentResolver.openFileDescriptor(Uri.parse(uriStr), "r")?.use { pfd ->
                    retriever.setDataSource(pfd.fileDescriptor)
                    val pic = retriever.embeddedPicture
                    if (isDecodableImage(pic)) return pic
                }
            } catch (_: Exception) {
            } finally {
                try { retriever.release() } catch (_: Exception) {}
            }
        }

        // 1b. Try Context + Uri
        if (uriStr.isNotEmpty()) {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(context, Uri.parse(uriStr))
                val pic = retriever.embeddedPicture
                if (isDecodableImage(pic)) return pic
            } catch (_: Exception) {
            } finally {
                try { retriever.release() } catch (_: Exception) {}
            }
        }

        // 1c. Try raw file path
        if (path.isNotEmpty()) {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(path)
                val pic = retriever.embeddedPicture
                if (isDecodableImage(pic)) return pic
            } catch (_: Exception) {
            } finally {
                try { retriever.release() } catch (_: Exception) {}
            }
        }
        return null
    }

    private fun openAudioStream(uriStr: String, path: String): InputStream? {
        if (uriStr.isNotEmpty()) {
            try {
                val s = context.contentResolver.openInputStream(Uri.parse(uriStr))
                if (s != null) return s
            } catch (_: Exception) {}
        }
        if (path.isNotEmpty()) {
            try {
                val f = File(path)
                if (f.exists() && f.canRead()) return FileInputStream(f)
            } catch (_: Exception) {}
        }
        return null
    }

    private fun readHeadBytes(input: InputStream, maxBytes: Int): ByteArray {
        val out = ByteArrayOutputStream()
        val buf = ByteArray(16384)
        var total = 0
        while (total < maxBytes) {
            val toRead = minOf(buf.size, maxBytes - total)
            val n = input.read(buf, 0, toRead)
            if (n <= 0) break
            out.write(buf, 0, n)
            total += n
        }
        return out.toByteArray()
    }

    private fun readSyncSafeInt(data: ByteArray, offset: Int): Int {
        return ((data[offset].toInt() and 0x7F) shl 21) or
            ((data[offset + 1].toInt() and 0x7F) shl 14) or
            ((data[offset + 2].toInt() and 0x7F) shl 7) or
            (data[offset + 3].toInt() and 0x7F)
    }

    private fun readBigEndianInt(data: ByteArray, offset: Int): Int {
        return ((data[offset].toInt() and 0xFF) shl 24) or
            ((data[offset + 1].toInt() and 0xFF) shl 16) or
            ((data[offset + 2].toInt() and 0xFF) shl 8) or
            (data[offset + 3].toInt() and 0xFF)
    }

    private fun readBigEndian24(data: ByteArray, offset: Int): Int {
        return ((data[offset].toInt() and 0xFF) shl 16) or
            ((data[offset + 1].toInt() and 0xFF) shl 8) or
            (data[offset + 2].toInt() and 0xFF)
    }

    private fun undoUnsync(src: ByteArray, start: Int, end: Int): ByteArray {
        val out = ByteArrayOutputStream(end - start)
        var i = start
        while (i < end) {
            val b = src[i].toInt() and 0xFF
            out.write(b)
            if (b == 0xFF && i + 1 < end && (src[i + 1].toInt() and 0xFF) == 0x00) {
                i += 2
            } else {
                i += 1
            }
        }
        return out.toByteArray()
    }

    private fun findImageMagicOffset(data: ByteArray, start: Int, end: Int): Int {
        val limit = minOf(end, start + 512)
        for (i in start until limit - 4) {
            val b0 = data[i].toInt() and 0xFF
            val b1 = data[i + 1].toInt() and 0xFF
            val b2 = data[i + 2].toInt() and 0xFF
            val b3 = data[i + 3].toInt() and 0xFF
            // JPEG: FF D8 FF
            if (b0 == 0xFF && b1 == 0xD8 && b2 == 0xFF) return i
            // PNG: 89 50 4E 47
            if (b0 == 0x89 && b1 == 0x50 && b2 == 0x4E && b3 == 0x47) return i
            // WEBP: RIFF....WEBP
            if (b0 == 0x52 && b1 == 0x49 && b2 == 0x46 && b3 == 0x46 &&
                i + 11 < end &&
                data[i + 8].toInt() == 0x57 &&
                data[i + 9].toInt() == 0x45 &&
                data[i + 10].toInt() == 0x42 &&
                data[i + 11].toInt() == 0x50
            ) {
                return i
            }
            // GIF8
            if (b0 == 0x47 && b1 == 0x49 && b2 == 0x46 && b3 == 0x38) return i
        }
        return -1
    }

    /// Direct binary tag extractor for ID3v2 (MP3), FLAC, and MP4/M4A.
    /// Recovers covers from Telegram/VK/SoundCloud audio files that MediaMetadataRetriever skips.
    private fun extractEmbeddedArtDirectly(uriStr: String, path: String): ByteArray? {
        return try {
            val data = openAudioStream(uriStr, path)?.use { stream ->
                readHeadBytes(stream, 6 * 1024 * 1024)
            } ?: return null
            if (data.size < 16) return null

            // 1. ID3v2 header ("ID3")
            if (data[0] == 'I'.code.toByte() &&
                data[1] == 'D'.code.toByte() &&
                data[2] == '3'.code.toByte()
            ) {
                val version = data[3].toInt() and 0xFF
                val flags = data[5].toInt() and 0xFF
                val tagSize = readSyncSafeInt(data, 6)
                val tagEnd = minOf(data.size, 10 + tagSize)
                val globalUnsync = (flags and 0x80) != 0

                val body = if (globalUnsync && version <= 3) {
                    undoUnsync(data, 10, tagEnd)
                } else {
                    data.copyOfRange(10, tagEnd)
                }

                var pos = 0
                // Skip extended header if present
                if ((flags and 0x40) != 0 && body.size >= 4) {
                    val extSize = if (version == 4) readSyncSafeInt(body, 0) else readBigEndianInt(body, 0)
                    pos += if (version == 4) extSize else (4 + extSize)
                }

                while (pos + (if (version == 2) 6 else 10) <= body.size) {
                    if (body[pos].toInt() == 0) break
                    val frameId: String
                    val frameSize: Int
                    val headerLen: Int
                    var frameUnsync = false

                    if (version == 2) {
                        frameId = String(body, pos, 3, Charsets.ISO_8859_1)
                        frameSize = readBigEndian24(body, pos + 3)
                        headerLen = 6
                    } else {
                        frameId = String(body, pos, 4, Charsets.ISO_8859_1)
                        var sz = if (version == 4) {
                            readSyncSafeInt(body, pos + 4)
                        } else {
                            readBigEndianInt(body, pos + 4)
                        }
                        // Some encoders mistakenly write non-syncsafe sizes in ID3v2.4
                        if (version == 4 && (pos + 10 + sz > body.size || sz <= 0)) {
                            val alt = readBigEndianInt(body, pos + 4)
                            if (alt > 0 && pos + 10 + alt <= body.size) sz = alt
                        }
                        frameSize = sz
                        val f2 = body[pos + 9].toInt() and 0xFF
                        frameUnsync = version == 4 && (f2 and 0x02) != 0
                        headerLen = 10
                    }

                    if (frameSize <= 0 || pos + headerLen + frameSize > body.size) break
                    val payloadStart = pos + headerLen
                    val payloadEnd = payloadStart + frameSize

                    if (frameId == "APIC" || frameId == "PIC") {
                        val payload = if (frameUnsync) {
                            undoUnsync(body, payloadStart, payloadEnd)
                        } else {
                            body.copyOfRange(payloadStart, payloadEnd)
                        }
                        val imgStart = findImageMagicOffset(payload, 0, payload.size)
                        if (imgStart >= 0 && imgStart < payload.size - 32) {
                            val imgBytes = payload.copyOfRange(imgStart, payload.size)
                            if (isDecodableImage(imgBytes)) return imgBytes
                        }
                    }
                    pos = payloadEnd
                }
            }

            // 2. FLAC ("fLaC")
            if (data[0] == 'f'.code.toByte() &&
                data[1] == 'L'.code.toByte() &&
                data[2] == 'a'.code.toByte() &&
                data[3] == 'C'.code.toByte()
            ) {
                var pos = 4
                while (pos + 4 <= data.size) {
                    val header = data[pos].toInt() and 0xFF
                    val isLast = (header and 0x80) != 0
                    val blockType = header and 0x7F
                    val blockLen = readBigEndian24(data, pos + 1)
                    pos += 4
                    if (blockLen < 0 || pos + blockLen > data.size) break
                    if (blockType == 6 && blockLen > 32) {
                        val imgStart = findImageMagicOffset(data, pos, pos + blockLen)
                        if (imgStart >= 0) {
                            val imgBytes = data.copyOfRange(imgStart, pos + blockLen)
                            if (isDecodableImage(imgBytes)) return imgBytes
                        }
                    }
                    pos += blockLen
                    if (isLast) break
                }
            }

            // 3. MP4 / M4A ("ftyp" at offset 4) -> find "covr" atom -> "data" atom
            if (data.size > 12 &&
                data[4] == 'f'.code.toByte() &&
                data[5] == 't'.code.toByte() &&
                data[6] == 'y'.code.toByte() &&
                data[7] == 'p'.code.toByte()
            ) {
                for (i in 0 until data.size - 24) {
                    if (data[i] == 'c'.code.toByte() &&
                        data[i + 1] == 'o'.code.toByte() &&
                        data[i + 2] == 'v'.code.toByte() &&
                        data[i + 3] == 'r'.code.toByte()
                    ) {
                        // Look for "data" box right after covr
                        val searchEnd = minOf(data.size - 16, i + 64)
                        for (j in i + 4 until searchEnd) {
                            if (data[j] == 'd'.code.toByte() &&
                                data[j + 1] == 'a'.code.toByte() &&
                                data[j + 2] == 't'.code.toByte() &&
                                data[j + 3] == 'a'.code.toByte()
                            ) {
                                val boxSize = readBigEndianInt(data, j - 4)
                                val imgStart = j + 12
                                val imgEnd = (j - 4) + boxSize
                                if (boxSize > 20 && imgStart < imgEnd && imgEnd <= data.size) {
                                    val imgBytes = data.copyOfRange(imgStart, imgEnd)
                                    if (isDecodableImage(imgBytes)) return imgBytes
                                }
                            }
                        }
                    }
                }
            }
            null
        } catch (_: Exception) {
            null
        }
    }

    /// Strict per-file embedded art extractor. Never falls back to Android MediaStore
    /// shared album/folder thumbnails, which bleed covers onto unrelated coverless songs.
    private fun extractCoverToFile(
        uriStr: String,
        path: String,
        destPath: String,
    ): Boolean {
        if (destPath.isEmpty()) return false
        val destFile = File(destPath)
        destFile.parentFile?.mkdirs()

        // 1. MediaMetadataRetriever (FileDescriptor -> ContentUri -> Raw Path) — track-specific
        val mmrBytes = extractViaRetriever(uriStr, path)
        if (mmrBytes != null && writeImageBytes(destFile, mmrBytes)) {
            return true
        }

        // 2. Direct binary ID3v2 / FLAC / MP4 embedded cover parser — track-specific
        val directBytes = extractEmbeddedArtDirectly(uriStr, path)
        if (directBytes != null && writeImageBytes(destFile, directBytes)) {
            return true
        }

        return false
    }

    /// Extracts a crisp center-cropped square JPEG frame from a user's video wallpaper
    /// for use in the lockscreen media card and home screen widget.
    private fun extractVideoFrameToFile(videoPath: String, destPath: String): Boolean {
        if (videoPath.isEmpty() || destPath.isEmpty()) return false
        val src = File(videoPath)
        if (!src.exists()) return false
        val destFile = File(destPath)
        destFile.parentFile?.mkdirs()

        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(videoPath)
            val raw = retriever.getFrameAtTime(1_000_000L, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
                ?: retriever.getFrameAtTime(0L)
                ?: return false
            val side = minOf(raw.width, raw.height).coerceAtLeast(1)
            val left = (raw.width - side) / 2
            val top = (raw.height - side) / 2
            val targetSize = 512
            val out = Bitmap.createBitmap(targetSize, targetSize, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(out)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            canvas.drawBitmap(
                raw,
                Rect(left, top, left + side, top + side),
                Rect(0, 0, targetSize, targetSize),
                paint,
            )
            raw.recycle()
            FileOutputStream(destFile).use { stream ->
                out.compress(Bitmap.CompressFormat.JPEG, 90, stream)
            }
            out.recycle()
            destFile.exists() && destFile.length() > 32
        } catch (_: Exception) {
            false
        } finally {
            try { retriever.release() } catch (_: Exception) {}
        }
    }

    /// Renders a clean midnight obsidian ambient card tinted with the app's seed/accent colors.
    /// Used as the default lockscreen media artwork when the user has not set a wallpaper.
    private fun renderDefaultArtToFile(seedColor: Int, accentColor: Int, destPath: String): Boolean {
        if (destPath.isEmpty()) return false
        val destFile = File(destPath)
        destFile.parentFile?.mkdirs()

        return try {
            val size = 512
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)

            // Base obsidian night gradient
            paint.shader = LinearGradient(
                0f, 0f, size.toFloat(), size.toFloat(),
                intArrayOf(
                    Color.rgb(10, 14, 24),
                    Color.rgb(16, 22, 36),
                    Color.rgb(8, 11, 20),
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP,
            )
            canvas.drawRect(0f, 0f, size.toFloat(), size.toFloat(), paint)

            // Soft primary aurora glow (top-left)
            val seedGlow = Color.argb(128, Color.red(seedColor), Color.green(seedColor), Color.blue(seedColor))
            paint.shader = RadialGradient(
                size * 0.28f, size * 0.26f, size * 0.62f,
                intArrayOf(seedGlow, Color.TRANSPARENT),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP,
            )
            canvas.drawRect(0f, 0f, size.toFloat(), size.toFloat(), paint)

            // Secondary accent glow (bottom-right)
            val accentGlow = Color.argb(110, Color.red(accentColor), Color.green(accentColor), Color.blue(accentColor))
            paint.shader = RadialGradient(
                size * 0.78f, size * 0.76f, size * 0.58f,
                intArrayOf(accentGlow, Color.TRANSPARENT),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP,
            )
            canvas.drawRect(0f, 0f, size.toFloat(), size.toFloat(), paint)

            // Subtle geometric ambient rings
            paint.shader = null
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 3f
            paint.color = Color.argb(42, 255, 255, 255)
            canvas.drawCircle(size * 0.5f, size * 0.5f, size * 0.24f, paint)
            paint.strokeWidth = 2f
            paint.color = Color.argb(26, Color.red(seedColor), Color.green(seedColor), Color.blue(seedColor))
            canvas.drawCircle(size * 0.5f, size * 0.5f, size * 0.36f, paint)

            FileOutputStream(destFile).use { stream ->
                bmp.compress(Bitmap.CompressFormat.PNG, 100, stream)
            }
            bmp.recycle()
            destFile.exists() && destFile.length() > 32
        } catch (_: Exception) {
            false
        }
    }

    private fun saveDownloadedAudio(
        tempPath: String,
        fileName: String,
        mimeType: String,
        title: String,
        artist: String,
        album: String,
    ): Map<String, Any?> {
        val src = File(tempPath)
        if (!src.exists() || src.length() <= 0L) {
            throw IllegalArgumentException("Temporary audio file is missing or empty")
        }
        val cleanName = fileName.replace(Regex("[\\\\/:*?\"<>|]"), "_").trim().ifEmpty { "track.mp3" }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Audio.Media.DISPLAY_NAME, cleanName)
                put(MediaStore.Audio.Media.MIME_TYPE, mimeType)
                put(MediaStore.Audio.Media.RELATIVE_PATH, "${Environment.DIRECTORY_MUSIC}/OpenPlayer")
                put(MediaStore.Audio.Media.IS_MUSIC, 1)
                put(MediaStore.Audio.Media.IS_PENDING, 1)
                if (title.isNotBlank()) put(MediaStore.Audio.Media.TITLE, title.trim())
                if (artist.isNotBlank()) put(MediaStore.Audio.Media.ARTIST, artist.trim())
                if (album.isNotBlank()) put(MediaStore.Audio.Media.ALBUM, album.trim())
            }
            val insertedUri = resolver.insert(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("MediaStore insert returned null")

            try {
                resolver.openOutputStream(insertedUri)?.use { out ->
                    FileInputStream(src).use { input ->
                        input.copyTo(out, bufferSize = 32 * 1024)
                    }
                    out.flush()
                } ?: throw IllegalStateException("Could not open MediaStore output stream")

                val doneValues = ContentValues().apply {
                    put(MediaStore.Audio.Media.IS_PENDING, 0)
                }
                resolver.update(insertedUri, doneValues, null, null)
            } catch (e: Exception) {
                try { resolver.delete(insertedUri, null, null) } catch (_: Exception) {}
                throw e
            }

            var resolvedPath = ""
            var resolvedSize = src.length()
            resolver.query(
                insertedUri,
                arrayOf(MediaStore.Audio.Media.DATA, MediaStore.Audio.Media.SIZE),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val dataIdx = cursor.getColumnIndex(MediaStore.Audio.Media.DATA)
                    val sizeIdx = cursor.getColumnIndex(MediaStore.Audio.Media.SIZE)
                    if (dataIdx >= 0) resolvedPath = cursor.getString(dataIdx) ?: ""
                    if (sizeIdx >= 0) {
                        val s = cursor.getLong(sizeIdx)
                        if (s > 0L) resolvedSize = s
                    }
                }
            }

            if (resolvedPath.isNotEmpty()) {
                val latch = CountDownLatch(1)
                MediaScannerConnection.scanFile(
                    context,
                    arrayOf(resolvedPath),
                    arrayOf(mimeType),
                ) { _, _ -> latch.countDown() }
                try { latch.await(2500L, TimeUnit.MILLISECONDS) } catch (_: Exception) {}
            }

            try { src.delete() } catch (_: Exception) {}

            return mapOf(
                "path" to resolvedPath,
                "uri" to insertedUri.toString(),
                "size" to resolvedSize,
            )
        } else {
            @Suppress("DEPRECATION")
            val musicRoot = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_MUSIC)
            val dir = File(musicRoot, "OpenPlayer")
            if (!dir.exists()) dir.mkdirs()

            val targetDir = if (dir.exists() && dir.canWrite()) {
                dir
            } else {
                File(context.getExternalFilesDir(Environment.DIRECTORY_MUSIC), "OpenPlayer").apply {
                    mkdirs()
                }
            }

            val dot = cleanName.lastIndexOf('.')
            val base = if (dot > 0) cleanName.substring(0, dot) else cleanName
            val ext = if (dot > 0) cleanName.substring(dot) else ".mp3"
            var dest = File(targetDir, cleanName)
            var counter = 1
            while (dest.exists()) {
                dest = File(targetDir, "$base ($counter)$ext")
                counter++
            }

            FileInputStream(src).use { input ->
                FileOutputStream(dest).use { out ->
                    input.copyTo(out, bufferSize = 32 * 1024)
                    out.flush()
                }
            }

            var scannedUriStr = Uri.fromFile(dest).toString()
            val latch = CountDownLatch(1)
            MediaScannerConnection.scanFile(
                context,
                arrayOf(dest.absolutePath),
                arrayOf(mimeType),
            ) { _, uri ->
                if (uri != null) scannedUriStr = uri.toString()
                latch.countDown()
            }
            try { latch.await(2500L, TimeUnit.MILLISECONDS) } catch (_: Exception) {}

            try { src.delete() } catch (_: Exception) {}

            return mapOf(
                "path" to dest.absolutePath,
                "uri" to scannedUriStr,
                "size" to dest.length(),
            )
        }
    }

    private fun queryAudio(minDurationMs: Int): List<Map<String, Any?>> {
        val list = ArrayList<Map<String, Any?>>()
        val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.DATE_ADDED,
        )

        val selection =
            "(${MediaStore.Audio.Media.IS_MUSIC} != 0 OR ${MediaStore.Audio.Media.MIME_TYPE} LIKE 'audio/%') AND ${MediaStore.Audio.Media.DURATION} >= ?"
        val selectionArgs = arrayOf(minDurationMs.toString())
        val sortOrder = "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC"

        context.contentResolver.query(uri, projection, selection, selectionArgs, sortOrder)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val dataCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
            val titleCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artistCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val albumCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
            val albumIdCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
            val durCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.MIME_TYPE)
            val dateCol = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val path = cursor.getString(dataCol) ?: continue
                val file = File(path)
                val folder = file.parent ?: ""
                val contentUri = ContentUris.withAppendedId(uri, id).toString()

                list.add(
                    mapOf(
                        "id" to id,
                        "uri" to contentUri,
                        "path" to path,
                        "folder" to folder,
                        "title" to (cursor.getString(titleCol) ?: file.nameWithoutExtension),
                        "artist" to (cursor.getString(artistCol) ?: "<unknown>"),
                        "album" to (cursor.getString(albumCol) ?: "<unknown>"),
                        "albumId" to cursor.getLong(albumIdCol),
                        "durationMs" to cursor.getLong(durCol),
                        "size" to cursor.getLong(sizeCol),
                        "mime" to (cursor.getString(mimeCol) ?: "audio/mpeg"),
                        "dateAdded" to cursor.getLong(dateCol),
                    )
                )
            }
        }
        return list
    }
}
