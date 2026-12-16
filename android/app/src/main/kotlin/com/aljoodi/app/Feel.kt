package com.aljoodi.app

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

// إحساس السبحة: اهتزاز واضح بقوة يختارها المستخدم، وطقّة حبّة خفيفة.
// نستعمل محرّك الاهتزاز مباشرة لأن اهتزاز اللمس العادي ما يبين ببعض الموبايلات.
object Feel {
    private var pool: SoundPool? = null
    private var clickId = 0
    private var clickReady = false

    private fun vibrator(context: Context): Vibrator? = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager)
                .defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
    } catch (e: Exception) {
        null
    }

    // level: light / medium / strong / pulse (نبضتين عند الهدف)
    fun vibrate(context: Context, level: String): Boolean {
        val v = vibrator(context) ?: return false
        if (!v.hasVibrator()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val effect = when (level) {
                "light" -> VibrationEffect.createOneShot(18, 90)
                "medium" -> VibrationEffect.createOneShot(28, 180)
                "strong" -> VibrationEffect.createOneShot(45, 255)
                else -> VibrationEffect.createWaveform(
                    longArrayOf(0, 70, 90, 110),
                    intArrayOf(0, 255, 0, 255),
                    -1
                )
            }
            v.vibrate(effect)
        } else {
            @Suppress("DEPRECATION")
            when (level) {
                "light" -> v.vibrate(15)
                "medium" -> v.vibrate(25)
                "strong" -> v.vibrate(45)
                else -> v.vibrate(longArrayOf(0, 70, 90, 110), -1)
            }
        }
        return true
    }

    fun click(context: Context): Boolean {
        val p = pool ?: SoundPool.Builder()
            .setMaxStreams(3)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
            .also { created ->
                pool = created
                created.setOnLoadCompleteListener { sp, id, status ->
                    if (status == 0) {
                        clickReady = true
                        sp.play(id, 0.7f, 0.7f, 1, 0, 1f)
                    }
                }
                clickId = created.load(context.applicationContext, R.raw.bead_click, 1)
            }
        if (clickReady) p.play(clickId, 0.7f, 0.7f, 1, 0, 1f)
        return true
    }
}
