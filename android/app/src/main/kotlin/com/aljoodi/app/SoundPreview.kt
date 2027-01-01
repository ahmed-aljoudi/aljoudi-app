package com.aljoodi.app

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri

/**
 * «اسمعه» بقائمة الأصوات: نشغّل الأذان أو النغمة بمشغّل التطبيق نفسه،
 * مثل ما يشتغل وقت الصلاة، مو كإشعار تجربة (الإشعار كان يطلع جرس الموبايل
 * إذا قناته قديمة أو الموبايل ما يقرا ملف الأذان المنزّل).
 * ضغطة ثانية على نفس الصوت توقفه.
 */
object SoundPreview {
    private var player: MediaPlayer? = null
    private var current: String? = null

    /** يرجّع true إذا بدأ يشتغل أو وقف، وfalse إذا ما كدر يشغّله */
    fun toggle(ctx: Context, uri: String, file: String, loud: Boolean, fade: Boolean = false): Boolean {
        val key = if (uri.isNotEmpty()) uri else file
        if (key.isEmpty()) return false
        if (player != null && current == key) {
            stop()
            return true
        }
        stop()
        return try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(if (loud) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION_EVENT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            if (uri.isNotEmpty()) {
                mp.setDataSource(ctx.applicationContext, Uri.parse(uri))
            } else {
                @Suppress("DiscouragedApi")
                val id = ctx.resources.getIdentifier(file, "raw", ctx.packageName)
                if (id == 0) {
                    mp.release()
                    return false
                }
                ctx.resources.openRawResourceFd(id).use { fd ->
                    mp.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                }
            }
            mp.setOnCompletionListener { stop() }
            mp.setOnErrorListener { _, _, _ -> stop(); true }
            mp.prepare()
            mp.start()
            player = mp
            current = key
            if (fade) Fade.rampUp(mp, 1f) { player === mp }
            true
        } catch (e: Exception) {
            stop()
            false
        }
    }

    fun playing(): Boolean = player != null

    fun stop() {
        try {
            player?.stop()
        } catch (e: Exception) {
        }
        try {
            player?.release()
        } catch (e: Exception) {
        }
        player = null
        current = null
    }
}
