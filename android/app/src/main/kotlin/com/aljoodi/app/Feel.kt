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

    // صوت الخرزة: خشب (الأصلي)، كهرمان، أو زجاج. كل صوت يتحمّل أول مرة.
    private val ids = HashMap<String, Int>()
    private val ready = HashSet<Int>()

    private fun res(kind: String): Int = when (kind) {
        "amber" -> R.raw.bead_amber
        "glass" -> R.raw.bead_glass
        else -> R.raw.bead_click
    }

    fun click(context: Context, kind: String = "wood", volume: Float = 0.7f): Boolean {
        val vol = volume.coerceIn(0.05f, 1f)
        val p = pool ?: SoundPool.Builder()
            .setMaxStreams(4)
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
                        ready.add(id)
                        sp.play(id, vol, vol, 1, 0, 1f)
                    }
                }
            }
        val key = if (kind == "amber" || kind == "glass") kind else "wood"
        val id = ids[key]
        if (id == null) {
            ids[key] = p.load(context.applicationContext, res(key), 1)
        } else if (id in ready) {
            p.play(id, vol, vol, 1, 0, 1f)
        }
        return true
    }
}
