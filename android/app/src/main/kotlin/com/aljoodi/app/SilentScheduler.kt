package com.aljoodi.app

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build

/**
 * الصامت التلقائي وقت الصلاة (اختياري).
 * التطبيق يحفظ أوقات [بداية، نهاية] لكل صلاة، وهنا نضبط منبّه واحد للتبديلة الجاية.
 * وقت البداية: نحفظ وضع الرنين الحالي ونخليه اهتزاز (أو صامت إذا عنده إذن عدم الإزعاج).
 * وقت النهاية: نرجّع الوضع القديم، بس إذا المستخدم ما غيّره بنفسه بالنص.
 * الأذان نفسه ما يتأثر: يبدي الصامت بعد الأذان، وصوت الأذان على قناة المنبّه.
 */
object SilentScheduler {
    private const val PREFS = "aljoodi_silent"
    const val ACTION_TICK = "com.aljoodi.app.SILENT_TICK"

    fun save(ctx: Context, windows: List<Long>, mode: String) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        p.edit()
            .putString("windows", windows.joinToString(","))
            .putString("mode", mode)
            .apply()
        apply(ctx)
        scheduleNext(ctx)
    }

    private fun windows(ctx: Context): List<Pair<Long, Long>> {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString("windows", "") ?: ""
        val nums = raw.split(",").mapNotNull { it.trim().toLongOrNull() }
        return nums.chunked(2).filter { it.size == 2 }.map { it[0] to it[1] }
    }

    /** يطبّق الوضع الصحيح لهاللحظة */
    fun apply(ctx: Context) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val audio = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val now = System.currentTimeMillis()
        val inside = windows(ctx).any { now >= it.first - 30_000 && now < it.second }
        val active = p.getBoolean("active", false)
        try {
            if (inside && !active) {
                val current = audio.ringerMode
                if (current != AudioManager.RINGER_MODE_NORMAL) return // هو أصلاً صامت أو اهتزاز
                val wantSilent = p.getString("mode", "vibrate") == "silent" && dndAccess(ctx)
                val target = if (wantSilent) AudioManager.RINGER_MODE_SILENT
                             else AudioManager.RINGER_MODE_VIBRATE
                audio.ringerMode = target
                p.edit().putBoolean("active", true)
                    .putInt("previous", current)
                    .putInt("applied", target)
                    .apply()
            } else if (!inside && active) {
                if (audio.ringerMode == p.getInt("applied", -1)) {
                    audio.ringerMode = p.getInt("previous", AudioManager.RINGER_MODE_NORMAL)
                }
                p.edit().putBoolean("active", false).apply()
            }
        } catch (e: Exception) {
            // بدون إذن أو الجهاز رفض: ما نسوي شي
        }
    }

    fun scheduleNext(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(ctx, SilentReceiver::class.java).setAction(ACTION_TICK)
        val pi = PendingIntent.getBroadcast(
            ctx, 7301, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
        val now = System.currentTimeMillis()
        val next = windows(ctx).flatMap { listOf(it.first, it.second) }
            .filter { it > now }.minOrNull() ?: return
        try {
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
            if (exact) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
            }
        } catch (e: Exception) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        }
    }

    fun dndAccess(ctx: Context): Boolean {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return false
        return nm.isNotificationPolicyAccessGranted
    }
}

class SilentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        SilentScheduler.apply(context)
        SilentScheduler.scheduleNext(context)
    }
}
