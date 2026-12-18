package com.aljoodi.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar
import kotlin.math.cos
import kotlin.math.sin

/**
 * ويدجت على شكل ساعة: دائرة اليوم (٢٤ ساعة، الظهر فوك) وعليها الخمس صلوات،
 * الصلاة الجاية مأشّرة، وبالنص اسمها وعدّاد الوقت الباقي.
 * ياخذ نفس بيانات ويدجت أوقات الصلاة، ويتحدّث بوقت كل صلاة.
 * اختياري: المستخدم يضيفه بنفسه من ويدجتات الموبايل.
 */
class PrayerClockWidget : AppWidgetProvider() {

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        refreshAll(ctx)
    }

    override fun onReceive(ctx: Context, intent: Intent) {
        super.onReceive(ctx, intent)
        if (intent.action == ACTION_REFRESH) refreshAll(ctx)
    }

    override fun onDisabled(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        am.cancel(refreshIntent(ctx))
    }

    companion object {
        const val ACTION_REFRESH = "com.aljoodi.app.CLOCK_WIDGET_REFRESH"
        private const val SIZE = 420

        /** يطلب من الموبايل يضيف ويدجت الساعة (أندرويد ٨ وفوق) */
        fun requestPin(ctx: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val mgr = AppWidgetManager.getInstance(ctx)
            if (!mgr.isRequestPinAppWidgetSupported) return false
            return mgr.requestPinAppWidget(ComponentName(ctx, PrayerClockWidget::class.java), null, null)
        }

        fun refreshAll(ctx: Context) {
            val mgr = AppWidgetManager.getInstance(ctx)
            val ids = mgr.getAppWidgetIds(ComponentName(ctx, PrayerClockWidget::class.java))
            if (ids.isEmpty()) return
            val views = build(ctx)
            for (id in ids) mgr.updateAppWidget(id, views)
            scheduleNext(ctx)
        }

        /** زاوية الوقت على دائرة ٢٤ ساعة: نص الليل جوه والظهر فوك (بالدرجات من فوك، مع عقارب الساعة) */
        private fun angleOf(ms: Long): Float {
            val c = Calendar.getInstance().apply { timeInMillis = ms }
            val minutes = c.get(Calendar.HOUR_OF_DAY) * 60 + c.get(Calendar.MINUTE)
            return ((minutes / 1440f) * 360f + 180f) % 360f
        }

        private fun build(ctx: Context): RemoteViews {
            val v = RemoteViews(ctx.packageName, R.layout.widget_clock)
            ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
                val pi = PendingIntent.getActivity(
                    ctx, 1, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                v.setOnClickPendingIntent(R.id.clock_root, pi)
            }
            val d = PrayerWidget.data(ctx)
            val th = WidgetTheme.of(d?.optString("theme"))
            v.setTextColor(R.id.clock_next, th.strong)
            v.setTextColor(R.id.clock_count, th.strong)
            v.setTextColor(R.id.clock_time, th.text)
            try {
                val now = System.currentTimeMillis()
                var day: org.json.JSONObject? = null
                if (d != null) {
                    val days = d.getJSONArray("days")
                    for (i in 0 until days.length()) {
                        val t = days.getJSONObject(i).getJSONArray("t")
                        if (t.getLong(t.length() - 1) > now) { day = days.getJSONObject(i); break }
                    }
                }
                if (d == null || day == null) {
                    v.setImageViewBitmap(R.id.clock_dial, dial(LongArray(0), emptyList(), -1, th))
                    v.setTextViewText(R.id.clock_next, d?.optString("open") ?: "")
                    v.setViewVisibility(R.id.clock_count, View.GONE)
                    v.setTextViewText(R.id.clock_time, "")
                    return v
                }
                val labels = d.getJSONArray("labels")
                val tj = day.getJSONArray("t")
                val sj = day.getJSONArray("s")
                val n = minOf(5, tj.length())
                val times = LongArray(n) { tj.getLong(it) }
                val names = List(n) { labels.optString(it) }
                var next = -1
                for (i in 0 until n) if (times[i] > now) { next = i; break }
                v.setImageViewBitmap(R.id.clock_dial, dial(times, names, next, th))
                if (next >= 0) {
                    v.setTextViewText(R.id.clock_next, names[next])
                    v.setTextViewText(R.id.clock_time, sj.optString(next))
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        val base = SystemClock.elapsedRealtime() + (times[next] - now)
                        v.setChronometer(R.id.clock_count, base, null, true)
                        v.setChronometerCountDown(R.id.clock_count, true)
                        v.setViewVisibility(R.id.clock_count, View.VISIBLE)
                    } else {
                        v.setViewVisibility(R.id.clock_count, View.GONE)
                    }
                }
            } catch (e: Exception) {
                // بيانات ناقصة: يبقى الشكل الافتراضي
            }
            return v
        }

        /** يرسم وجه الساعة كصورة (يستعمله الويدجت وصورة قفل الشاشة) */
        fun dial(
            times: LongArray,
            names: List<String>,
            next: Int,
            th: WidgetTheme,
            size: Int = SIZE,
        ): Bitmap {
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            val half = size / 2f
            val cream = th.text
            val white = th.strong

            // الخلفية: دائرة بتدرّج دافي مثل ويدجت أوقات الصلاة
            val bg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = RadialGradient(
                    half, half * 0.8f, half,
                    th.dialLight, th.dialDark,
                    Shader.TileMode.CLAMP
                )
            }
            c.drawCircle(half, half, half * 0.98f, bg)

            val ringR = half * 0.56f
            val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = half * 0.035f
                color = cream
                alpha = 110
            }
            c.drawCircle(half, half, ringR, ring)

            // علامات الساعات (٢٤) داخل الحلقة حتى ما تتداخل ويا الأسماء
            val tick = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = cream; alpha = 150 }
            for (h in 0 until 24) {
                val a = Math.toRadians((h * 15.0 + 180.0) % 360.0)
                val long = h % 6 == 0
                val r1 = ringR - half * 0.05f
                val r2 = ringR - half * (if (long) 0.11f else 0.08f)
                tick.strokeWidth = half * (if (long) 0.022f else 0.012f)
                c.drawLine(
                    half + r1 * sin(a).toFloat(), half - r1 * cos(a).toFloat(),
                    half + r2 * sin(a).toFloat(), half - r2 * cos(a).toFloat(), tick
                )
            }

            if (times.isEmpty()) return bmp

            // القوس من الصلاة اللي فاتت لحد الجاية
            if (next >= 0) {
                val prev = if (next == 0) times.size - 1 else next - 1
                val a0 = angleOf(times[prev])
                val a1 = angleOf(times[next])
                val sweep = ((a1 - a0) + 360f) % 360f
                val arc = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.STROKE
                    strokeWidth = half * 0.06f
                    strokeCap = Paint.Cap.ROUND
                    color = white
                    alpha = 220
                }
                val box = RectF(half - ringR, half - ringR, half + ringR, half + ringR)
                c.drawArc(box, a0 - 90f, sweep, false, arc)
            }

            // نقاط الصلوات وأسماؤها
            val dot = Paint(Paint.ANTI_ALIAS_FLAG)
            val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                textSize = half * 0.115f
            }
            for (i in times.indices) {
                val a = Math.toRadians(angleOf(times[i]).toDouble())
                val hl = i == next
                dot.color = if (hl) white else cream
                val x = half + ringR * sin(a).toFloat()
                val y = half - ringR * cos(a).toFloat()
                c.drawCircle(x, y, half * (if (hl) 0.075f else 0.05f), dot)
                if (hl) {
                    dot.color = th.dialDark
                    c.drawCircle(x, y, half * 0.035f, dot)
                }
                // الاسم يطلع لبرّه: باليمين يبدي من النقطة ويروح يمين، باليسار بالعكس
                val lr = ringR + half * 0.12f
                label.color = if (hl) white else cream
                label.typeface = if (hl) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
                val sx = sin(a).toFloat()
                label.textAlign = when {
                    sx > 0.35f -> Paint.Align.LEFT
                    sx < -0.35f -> Paint.Align.RIGHT
                    else -> Paint.Align.CENTER
                }
                val lx = half + lr * sx
                val ly = half - lr * cos(a).toFloat() + label.textSize * 0.35f
                if (i < names.size) c.drawText(names[i], lx, ly, label)
            }
            return bmp
        }

        private fun refreshIntent(ctx: Context): PendingIntent {
            val i = Intent(ctx, PrayerClockWidget::class.java).setAction(ACTION_REFRESH)
            return PendingIntent.getBroadcast(
                ctx, 7303, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        /** يتحدّث بوقت الصلاة الجاية حتى ينقل التأشير والقوس */
        private fun scheduleNext(ctx: Context) {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val pi = refreshIntent(ctx)
            am.cancel(pi)
            val d = PrayerWidget.data(ctx) ?: return
            val now = System.currentTimeMillis()
            var next = Long.MAX_VALUE
            try {
                val days = d.getJSONArray("days")
                for (i in 0 until days.length()) {
                    val t = days.getJSONObject(i).getJSONArray("t")
                    for (j in 0 until t.length()) {
                        val x = t.getLong(j) + 30_000
                        if (x > now && x < next) next = x
                    }
                }
            } catch (e: Exception) {
                return
            }
            if (next == Long.MAX_VALUE) return
            am.setAndAllowWhileIdle(AlarmManager.RTC, next, pi)
        }
    }
}
