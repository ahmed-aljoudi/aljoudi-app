package com.aljoodi.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

// المسبحة بقفل الشاشة (اختيارية، مطفأة بالأصل): إشعار ثابت بيه الذكر والعدد،
// وزر +١، وزر «التالي» يبدّل الذكر من القائمة اللي اختارها المستخدم، وزر إغلاق.
// العدد ينحفظ بنفس مكان عدّاد المسبحة بالتطبيق، فالتطبيق يشوفه من يرجع يفتح.
object TasbeehLock {
    private const val CHANNEL = "tasbeeh_lock"
    private const val NOTIF_ID = 7420
    const val ACTION_PLUS = "com.aljoodi.app.TASBEEH_PLUS"
    const val ACTION_NEXT = "com.aljoodi.app.TASBEEH_NEXT"
    const val ACTION_CLOSE = "com.aljoodi.app.TASBEEH_CLOSE"

    private fun prefs(ctx: Context) =
        ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    private fun cfg(ctx: Context): JSONObject? = try {
        JSONObject(prefs(ctx).getString("flutter.tasbeehLockCfg", null) ?: return null)
    } catch (e: Exception) {
        null
    }

    fun isOn(ctx: Context): Boolean = prefs(ctx).getBoolean("flutter.tasbeehLockOn", false)

    private fun items(c: JSONObject): JSONArray = c.optJSONArray("list") ?: JSONArray()

    private fun index(ctx: Context, size: Int): Int {
        if (size <= 0) return 0
        val i = prefs(ctx).getLong("flutter.tasbeehLockIdx", 0L).toInt()
        return ((i % size) + size) % size
    }

    private fun counts(ctx: Context): JSONObject = try {
        JSONObject(prefs(ctx).getString("flutter.tasbeeh", null) ?: "{}")
    } catch (e: Exception) {
        JSONObject()
    }

    private fun dayKey(): String {
        val c = Calendar.getInstance()
        return String.format(
            "%04d-%02d-%02d",
            c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH)
        )
    }

    // لا نترك الإشعار إذا التنبيهات مطفأة أو ما بيه قائمة
    fun show(ctx: Context) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val c = cfg(ctx)
        if (!isOn(ctx) || c == null || items(c).length() == 0) {
            nm.cancel(NOTIF_ID)
            return
        }
        val list = items(c)
        val item = list.optJSONObject(index(ctx, list.length())) ?: return
        val key = item.optString("k")
        val target = item.optInt("n", 33).coerceAtLeast(1)
        val total = counts(ctx).optInt(key, 0)
        val inRound = total % target
        val rounds = total / target
        val labels = c.optJSONObject("labels") ?: JSONObject()
        val countLine = buildString {
            append(digits(c, inRound)).append(" / ").append(digits(c, target))
            if (rounds > 0) {
                append("   •   ").append(labels.optString("rounds", "الدورات")).append(" ")
                    .append(digits(c, rounds))
            }
        }

        val b: Notification.Builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL, labels.optString("channel", "المسبحة"), NotificationManager.IMPORTANCE_LOW
            )
            ch.setSound(null, null)
            ch.enableVibration(false)
            ch.setShowBadge(false)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            nm.createNotificationChannel(ch)
            Notification.Builder(ctx, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(ctx).setPriority(Notification.PRIORITY_LOW)
        }
        b.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(item.optString("t"))
            .setContentText(countLine)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(action(ctx, ACTION_PLUS, 1, labels.optString("plus", "+١")))
            .addAction(action(ctx, ACTION_NEXT, 2, labels.optString("next", "التالي")))
            .addAction(action(ctx, ACTION_CLOSE, 3, labels.optString("close", "إغلاق")))
        ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
            b.setContentIntent(
                PendingIntent.getActivity(
                    ctx, 7421, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
        }
        try {
            nm.notify(NOTIF_ID, b.build())
        } catch (e: Exception) {
            // ما عنده إذن التنبيهات
        }
    }

    fun cancel(ctx: Context) {
        (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager)?.cancel(NOTIF_ID)
    }

    // أرقام عربية إذا التطبيق بالعربي (Dart يحدد)
    private fun digits(c: JSONObject, n: Int): String {
        val s = n.toString()
        if (!c.optBoolean("arabicDigits", false)) return s
        val ar = "٠١٢٣٤٥٦٧٨٩"
        return s.map { if (it in '0'..'9') ar[it - '0'] else it }.joinToString("")
    }

    @Suppress("DEPRECATION")
    private fun action(ctx: Context, act: String, code: Int, label: String): Notification.Action {
        val i = Intent(ctx, TasbeehLockReceiver::class.java).setAction(act)
        val pi = PendingIntent.getBroadcast(
            ctx, 7430 + code, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        return Notification.Action.Builder(null, label, pi).build()
    }

    fun handle(ctx: Context, act: String?) {
        val p = prefs(ctx)
        val c = cfg(ctx) ?: return
        val list = items(c)
        when (act) {
            ACTION_CLOSE -> {
                p.edit().putBoolean("flutter.tasbeehLockOn", false).apply()
                cancel(ctx)
                return
            }
            ACTION_NEXT -> {
                if (list.length() > 0) {
                    p.edit().putLong("flutter.tasbeehLockIdx", ((index(ctx, list.length()) + 1) % list.length()).toLong()).apply()
                }
                Feel.vibrate(ctx, "light")
            }
            ACTION_PLUS -> {
                val item = list.optJSONObject(index(ctx, list.length())) ?: return
                val key = item.optString("k")
                val target = item.optInt("n", 33).coerceAtLeast(1)
                val m = counts(ctx)
                val next = m.optInt(key, 0) + 1
                m.put(key, next)
                val log = try {
                    JSONObject(p.getString("flutter.tasbeehLog", null) ?: "{}")
                } catch (e: Exception) {
                    JSONObject()
                }
                val day = dayKey()
                log.put(day, log.optInt(day, 0) + 1)
                p.edit()
                    .putString("flutter.tasbeeh", m.toString())
                    .putString("flutter.tasbeehLog", log.toString())
                    .apply()
                val haptic = c.optString("haptic", "light")
                if (next % target == 0) {
                    Feel.vibrate(ctx, "pulse")
                } else if (haptic != "off") {
                    Feel.vibrate(ctx, haptic)
                }
                val sound = c.optString("sound", "off")
                if (sound != "off") Feel.click(ctx, sound, c.optDouble("vol", 0.7).toFloat())
            }
        }
        show(ctx)
    }
}

/** أزرار إشعار المسبحة، وإرجاعه بعد إعادة تشغيل الموبايل */
class TasbeehLockReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED ->
                if (TasbeehLock.isOn(context)) TasbeehLock.show(context)
            else -> TasbeehLock.handle(context, intent.action)
        }
    }
}
