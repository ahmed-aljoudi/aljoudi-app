package com.aljoodi.app

import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper

/**
 * بداية هادئة للأذان المنزّل وقت التشغيل (بدل ما نخزّنه WAV كبير بيه البداية):
 * يبدي من ١٥٪ ويعلى بالتدريج لحد الصوت الكامل خلال ٨ ثواني، نفس الملف الأصلي
 * بدون أي تغيير بجودته.
 */
object Fade {
    private const val SECONDS = 8
    private const val START = 0.15f
    private const val STEP_MS = 100L

    fun rampUp(mp: MediaPlayer, target: Float, alive: () -> Boolean) {
        val h = Handler(Looper.getMainLooper())
        val steps = SECONDS * 1000 / STEP_MS
        try {
            mp.setVolume(target * START, target * START)
        } catch (_: Exception) {
            return
        }
        var i = 0L
        h.post(object : Runnable {
            override fun run() {
                if (!alive()) return
                i++
                val t = (i.toFloat() / steps).coerceAtMost(1f)
                // منحنى ناعم: الأذن تحس بالعلو بشكل لوغاريتمي
                val v = target * (START + (1f - START) * t * t)
                try {
                    mp.setVolume(v, v)
                } catch (_: Exception) {
                    return
                }
                if (t < 1f) h.postDelayed(this, STEP_MS)
            }
        })
    }
}
