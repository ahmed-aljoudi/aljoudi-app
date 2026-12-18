package com.aljoodi.app

import android.annotation.TargetApi
import android.content.ContentValues
import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.OpenableColumns
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * أذان من ملف بموبايل المستخدم (أندرويد ١٠ وأحدث):
 * إذا اختار بداية هادئة: نفك الصوت بتردده الأصلي (بدون تنزيل الجودة)، نخليه قناة وحدة،
 * ونخلي بدايته هادئة تعلى تدريجي. إذا ما اختارها: نحفظ الملف الأصلي مثل ما هو.
 * وبعدين نحفظه بمجلد المنبّهات (Alarms/Aljoodi) حتى يقدر الإشعار يشغّله.
 * إذا ما نكدر نفك الملف، ننسخه مثل ما هو.
 */
@TargetApi(Build.VERSION_CODES.Q)
object AdhanImporter {
    private const val MAX_SECONDS = 420 // ٧ دقايق كحد أعلى
    private const val FADE_SECONDS = 8
    private const val FADE_START = 0.15f

    private class Pcm(var data: ShortArray, var size: Int, val rate: Int)

    fun importFile(ctx: Context, src: Uri, fade: Boolean, nameOverride: String? = null): Pair<String, String> {
        val name = nameOverride ?: displayName(ctx, src)
        val safe = name.replace(Regex("[^\\p{L}\\p{N} _-]"), "").trim().ifEmpty { "adhan" }
        val stamp = System.currentTimeMillis()
        // بدون بداية هادئة: نحفظ الملف الأصلي مثل ما هو (أوضح صوت وأصغر حجم).
        // نفكّه بس إذا يحتاج بداية هادئة، أو إذا أطول من الحد أو ما نعرف طوله.
        val keepOriginal = !fade && shortEnough(ctx, src)
        val pcm = if (keepOriginal) null else try {
            decode(ctx, src)
        } catch (e: Exception) {
            null
        }
        val out: Uri = if (pcm != null && pcm.size > 0) {
            if (fade) applyFade(pcm)
            insert(ctx, "${safe}_$stamp.wav", "audio/wav") { writeWav(it, pcm) }
        } else {
            val mime = ctx.contentResolver.getType(src)
                ?: when (src.path?.substringAfterLast('.', "")?.lowercase()) {
                    "webm" -> "audio/webm"
                    "ogg", "oga" -> "audio/ogg"
                    "wav" -> "audio/wav"
                    else -> "audio/mpeg"
                }
            val ext = when {
                mime.contains("ogg") -> "ogg"
                mime.contains("webm") -> "webm"
                mime.contains("wav") -> "wav"
                mime.contains("mp4") || mime.contains("aac") || mime.contains("m4a") -> "m4a"
                else -> "mp3"
            }
            insert(ctx, "${safe}_$stamp.$ext", mime) { os ->
                ctx.contentResolver.openInputStream(src)!!.use { it.copyTo(os) }
            }
        }
        return Pair(out.toString(), name)
    }

    /**
     * «الله أكبر الله أكبر» بس: ناخذ أول جملة من الأذان الهادئ اللي داخل التطبيق
     * (أول نَفَس، لحد أول سكتة)، ونحفظها صوت تنبيه قصير بمجلد المنبّهات.
     * ترجع رابط الملف، أو null إذا الأذان مو موجود بالتطبيق.
     */
    fun makeTakbeer(ctx: Context, rawName: String): String? {
        @Suppress("DiscouragedApi")
        val id = ctx.resources.getIdentifier(rawName, "raw", ctx.packageName)
        if (id == 0) return null
        val pcm = decodeWith(TAKBEER_SCAN_SECONDS) { ex ->
            ctx.resources.openRawResourceFd(id).use { fd ->
                ex.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
            }
        } ?: return null
        val (from, to) = firstPhrase(pcm) ?: return null
        val clip = Pcm(pcm.data.copyOfRange(from, to), to - from, pcm.rate)
        fadeEdges(clip)
        val stamp = System.currentTimeMillis()
        return insert(ctx, "takbeer_$stamp.wav", "audio/wav") { writeWav(it, clip) }.toString()
    }

    private const val TAKBEER_SCAN_SECONDS = 25

    /**
     * نلكى أول جملة: من أول ما يبدأ الصوت، لحد أول سكتة (نَفَس) بعد ٣ ثواني على الأقل.
     * السكتة = أوطى نقطة بالطاقة بعد ما تنزل تحت ١٥٪ من أعلى طاقة.
     * إذا ما لكينا سكتة واضحة، ناخذ أوطى نقطة بين ٤ و١٢ ثانية.
     */
    private fun firstPhrase(p: Pcm): Pair<Int, Int>? {
        val win = maxOf(1, p.rate / 20) // ٥٠ ملّي ثانية
        val n = p.size / win
        if (n < 40) return null
        val rms = DoubleArray(n)
        for (w in 0 until n) {
            var sum = 0.0
            val base = w * win
            for (k in 0 until win) {
                val v = p.data[base + k].toDouble()
                sum += v * v
            }
            rms[w] = Math.sqrt(sum / win)
        }
        // تنعيم على ٠٫٤ ثانية حتى ما نوكف على سكتة صغيرة داخل الكلمة
        val sm = DoubleArray(n)
        val half = 4
        for (w in 0 until n) {
            var s = 0.0
            var c = 0
            for (k in maxOf(0, w - half)..minOf(n - 1, w + half)) {
                s += rms[k]; c++
            }
            sm[w] = s / c
        }
        val peak = sm.maxOrNull() ?: return null
        if (peak <= 0.0) return null
        // بداية الصوت
        var start = 0
        while (start < n && rms[start] < peak * 0.10) start++
        if (start >= n - 40) return null
        val perSec = 20
        val searchFrom = start + 3 * perSec
        val searchTo = minOf(n - 1, start + 14 * perSec)
        var cut = -1
        var w = searchFrom
        while (w <= searchTo) {
            if (sm[w] < peak * 0.15) {
                // ننزل لأوطى نقطة بهاي السكتة (خلال ثانية)
                var best = w
                for (k in w..minOf(searchTo, w + perSec)) if (sm[k] < sm[best]) best = k
                cut = best
                break
            }
            w++
        }
        if (cut < 0) {
            val a = start + 4 * perSec
            val b = minOf(n - 1, start + 12 * perSec)
            if (a >= b) return null
            var best = a
            for (k in a..b) if (sm[k] < sm[best]) best = k
            cut = best
        }
        val from = maxOf(0, start - 2) * win // نبدي قبل الصوت بعُشر ثانية
        val to = minOf(p.size, (cut + 1) * win)
        return if (to - from > p.rate * 2) Pair(from, to) else null
    }

    /** بداية ونهاية ناعمة حتى ما يطلع «طق» */
    private fun fadeEdges(p: Pcm) {
        val fin = minOf(p.size / 4, p.rate / 10)
        for (i in 0 until fin) p.data[i] = (p.data[i] * (i.toFloat() / fin)).toInt().toShort()
        val fout = minOf(p.size / 4, p.rate * 4 / 10)
        for (i in 0 until fout) {
            val idx = p.size - 1 - i
            p.data[idx] = (p.data[idx] * (i.toFloat() / fout)).toInt().toShort()
        }
    }

    /**
     * ملف جودته واطية (تردد أقل من ٢٢ ألف، أو أقل من ٤٨ كيلوبت بالثانية):
     * صوته يطلع مو واضح مهما سوينا، فنبّه المستخدم.
     */
    fun isLowQuality(ctx: Context, src: Uri): Boolean {
        val ex = MediaExtractor()
        var low = false
        try {
            ex.setDataSource(ctx, src, null)
            for (i in 0 until ex.trackCount) {
                val f = ex.getTrackFormat(i)
                if (!(f.getString(MediaFormat.KEY_MIME) ?: "").startsWith("audio/")) continue
                val rate = if (f.containsKey(MediaFormat.KEY_SAMPLE_RATE)) f.getInteger(MediaFormat.KEY_SAMPLE_RATE) else 0
                var bits = if (f.containsKey(MediaFormat.KEY_BIT_RATE)) f.getInteger(MediaFormat.KEY_BIT_RATE) else 0
                if (bits <= 0 && f.containsKey(MediaFormat.KEY_DURATION)) {
                    val us = f.getLong(MediaFormat.KEY_DURATION)
                    val size = fileSize(ctx, src)
                    if (us > 0 && size > 0) bits = (size * 8_000_000L / us).toInt()
                }
                low = (rate in 1 until 22050) || (bits in 1 until 48000)
                break
            }
        } catch (e: Exception) {
            low = false
        } finally {
            ex.release()
        }
        return low
    }

    /** اسم الأغنية والمؤدي المكتوبين داخل الملف (إذا موجودين) */
    fun tags(ctx: Context, src: Uri): Map<String, String> {
        val r = MediaMetadataRetriever()
        val out = mutableMapOf<String, String>()
        try {
            r.setDataSource(ctx, src)
            r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)?.let { out["title"] = it }
            r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)?.let { out["artist"] = it }
        } catch (e: Exception) {
        } finally {
            try {
                r.release()
            } catch (e: Exception) {
            }
        }
        return out
    }

    private fun fileSize(ctx: Context, src: Uri): Long = try {
        ctx.contentResolver.openAssetFileDescriptor(src, "r")?.use { it.length } ?: -1L
    } catch (e: Exception) {
        -1L
    }

    fun delete(ctx: Context, uri: String) {
        try {
            ctx.contentResolver.delete(Uri.parse(uri), null, null)
        } catch (e: Exception) {
        }
    }

    private fun displayName(ctx: Context, uri: Uri): String {
        var n = ""
        try {
            ctx.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { c -> if (c.moveToFirst()) n = c.getString(0) ?: "" }
        } catch (e: Exception) {
        }
        val dot = n.lastIndexOf('.')
        if (dot > 0) n = n.substring(0, dot)
        return n.take(40).ifEmpty { "adhan" }
    }

    private fun decode(ctx: Context, src: Uri): Pcm? =
        decodeWith(MAX_SECONDS) { it.setDataSource(ctx, src, null) }

    private fun decodeWith(maxSeconds: Int, setup: (MediaExtractor) -> Unit): Pcm? {
        val ex = MediaExtractor()
        try {
            setup(ex)
            var track = -1
            var format: MediaFormat? = null
            for (i in 0 until ex.trackCount) {
                val f = ex.getTrackFormat(i)
                if ((f.getString(MediaFormat.KEY_MIME) ?: "").startsWith("audio/")) {
                    track = i
                    format = f
                    break
                }
            }
            if (track < 0 || format == null) return null
            ex.selectTrack(track)
            val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            try {
                codec.configure(format, null, null, 0)
                codec.start()

                var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                var isFloat = false
                var pcm: Pcm? = null
                val info = MediaCodec.BufferInfo()
                var inputDone = false
                var outputDone = false

                while (!outputDone) {
                    if (!inputDone) {
                        val ii = codec.dequeueInputBuffer(10000)
                        if (ii >= 0) {
                            val buf = codec.getInputBuffer(ii)!!
                            val n = ex.readSampleData(buf, 0)
                            if (n < 0) {
                                codec.queueInputBuffer(ii, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                                inputDone = true
                            } else {
                                codec.queueInputBuffer(ii, 0, n, ex.sampleTime, 0)
                                ex.advance()
                            }
                        }
                    }
                    val oi = codec.dequeueOutputBuffer(info, 10000)
                    if (oi == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        val of = codec.outputFormat
                        rate = of.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        channels = of.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        isFloat = of.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                            of.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
                    } else if (oi >= 0) {
                        // نبقي التردد الأصلي (ما ننزّله) حتى الصوت يبقى واضح بدون تشويش
                        val p: Pcm = pcm ?: Pcm(ShortArray(rate * 30), 0, rate).also { pcm = it }
                        val buf: ByteBuffer = codec.getOutputBuffer(oi)!!
                        buf.position(info.offset)
                        buf.limit(info.offset + info.size)
                        val ch = if (channels < 1) 1 else channels
                        if (isFloat) {
                            val fb = buf.order(ByteOrder.nativeOrder()).asFloatBuffer()
                            val frames = fb.remaining() / ch
                            for (f in 0 until frames) {
                                var sum = 0f
                                for (c in 0 until ch) sum += fb.get()
                                val v = (sum / ch * 32767f).coerceIn(-32768f, 32767f).toInt()
                                push(p, v)
                            }
                        } else {
                            val sb = buf.order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
                            val frames = sb.remaining() / ch
                            for (f in 0 until frames) {
                                var sum = 0
                                for (c in 0 until ch) sum += sb.get().toInt()
                                push(p, sum / ch)
                            }
                        }
                        codec.releaseOutputBuffer(oi, false)
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0 ||
                            p.size >= p.rate * maxSeconds
                        ) outputDone = true
                    }
                }
                codec.stop()
                return pcm
            } finally {
                codec.release()
            }
        } finally {
            ex.release()
        }
    }

    private fun push(p: Pcm, v: Int) {
        if (p.size == p.data.size) p.data = p.data.copyOf(p.data.size * 2)
        p.data[p.size++] = v.coerceIn(-32768, 32767).toShort()
    }

    /** طول الصوت معروف وما يتجاوز الحد؟ (إذا ما نعرف، نفكّه ونقصّه احتياط) */
    private fun shortEnough(ctx: Context, src: Uri): Boolean {
        val ex = MediaExtractor()
        return try {
            ex.setDataSource(ctx, src, null)
            var us = -1L
            for (i in 0 until ex.trackCount) {
                val f = ex.getTrackFormat(i)
                if ((f.getString(MediaFormat.KEY_MIME) ?: "").startsWith("audio/")) {
                    if (f.containsKey(MediaFormat.KEY_DURATION)) us = f.getLong(MediaFormat.KEY_DURATION)
                    break
                }
            }
            us in 1L..(MAX_SECONDS * 1_000_000L)
        } catch (e: Exception) {
            false
        } finally {
            ex.release()
        }
    }

    private fun applyFade(p: Pcm) {
        val n = minOf(p.size, p.rate * FADE_SECONDS)
        for (i in 0 until n) {
            val g = FADE_START + (1f - FADE_START) * (i.toFloat() / n)
            p.data[i] = (p.data[i] * g).toInt().toShort()
        }
    }

    private fun writeWav(os: OutputStream, p: Pcm) {
        val dataLen = p.size * 2
        val h = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
        h.put("RIFF".toByteArray()).putInt(36 + dataLen).put("WAVE".toByteArray())
        h.put("fmt ".toByteArray()).putInt(16).putShort(1).putShort(1)
        h.putInt(p.rate).putInt(p.rate * 2).putShort(2).putShort(16)
        h.put("data".toByteArray()).putInt(dataLen)
        os.write(h.array())
        val chunk = ByteBuffer.allocate(8192 * 2).order(ByteOrder.LITTLE_ENDIAN)
        var i = 0
        while (i < p.size) {
            chunk.clear()
            val end = minOf(p.size, i + 8192)
            for (k in i until end) chunk.putShort(p.data[k])
            os.write(chunk.array(), 0, (end - i) * 2)
            i = end
        }
    }

    private fun insert(ctx: Context, file: String, mime: String, write: (OutputStream) -> Unit): Uri {
        val resolver = ctx.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.Audio.Media.DISPLAY_NAME, file)
            put(MediaStore.Audio.Media.MIME_TYPE, mime)
            put(MediaStore.Audio.Media.RELATIVE_PATH, "Alarms/Aljoodi")
            put(MediaStore.Audio.Media.IS_ALARM, 1)
            put(MediaStore.Audio.Media.IS_NOTIFICATION, 1)
            put(MediaStore.Audio.Media.IS_PENDING, 1)
        }
        val collection = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val uri = resolver.insert(collection, values) ?: throw Exception("insert failed")
        try {
            resolver.openOutputStream(uri)!!.use { write(it) }
            values.clear()
            values.put(MediaStore.Audio.Media.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        return uri
    }
}
