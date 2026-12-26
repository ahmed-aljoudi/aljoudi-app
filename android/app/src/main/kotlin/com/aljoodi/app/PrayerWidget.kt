package com.aljoodi.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * ويدجت الشاشة الرئيسية: أوقات الصلاة والتاريخ الهجري والصلاة الجاية.
 * التطبيق يحفظ أوقات أسبوعين جاهزة، والويدجت يختار منها وحده،
 * ويتحدّث بوقت كل صلاة حتى يأشّر على الصلاة الجاية.
 */
class PrayerWidget : AppWidgetProvider() {

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        for (id in ids) mgr.updateAppWidget(id, viewsFor(ctx, mgr, id))
        scheduleNext(ctx)
        if (boxKind(ctx) == "clock") PrayerClockWidget.scheduleNext(ctx)
        try {
            LockScreen.ensureRunning(ctx)
        } catch (ignored: Throwable) {
        }
    }

    /** المستخدم كبّر أو صغّر الويدجت: نختار الشكل والكتابة المناسبة للحجم الجديد */
    override fun onAppWidgetOptionsChanged(ctx: Context, mgr: AppWidgetManager, id: Int, opts: Bundle) {
        mgr.updateAppWidget(id, viewsFor(ctx, mgr, id))
    }

    override fun onReceive(ctx: Context, intent: Intent) {
        super.onReceive(ctx, intent)
        if (intent.action == ACTION_REFRESH) {
            refreshAll(ctx)
            try {
                LockScreen.ensureRunning(ctx)
            } catch (ignored: Throwable) {
            }
        }
    }

    override fun onDisabled(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        am.cancel(refreshIntent(ctx))
    }

    companion object {
        private const val PREFS = "aljoodi_widget"
        const val ACTION_REFRESH = "com.aljoodi.app.WIDGET_REFRESH"
        private val NAMES = intArrayOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4)
        private val TIMES = intArrayOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4)
        private val CELLS = intArrayOf(R.id.c0, R.id.c1, R.id.c2, R.id.c3, R.id.c4)

        fun save(ctx: Context, json: String) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("data", json).apply()
            refreshAll(ctx)
            PrayerClockWidget.refreshAll(ctx)
            // نفس الأوقات بإشعار الصلاة الجاية فوق القفل
            LockScreenService.timesChanged()
        }

        fun refreshAll(ctx: Context) {
            val mgr = AppWidgetManager.getInstance(ctx)
            val ids = mgr.getAppWidgetIds(ComponentName(ctx, PrayerWidget::class.java))
            if (ids.isEmpty()) return
            for (id in ids) mgr.updateAppWidget(id, viewsFor(ctx, mgr, id))
            scheduleNext(ctx)
            if (boxKind(ctx) == "clock") PrayerClockWidget.scheduleNext(ctx)
        }

        /**
         * مربع الشاشة الرئيسية واحد (١.١٥.١): المستخدم يختار بالتطبيق شنو يبيّن،
         * "times" أوقات الصلاة أو "clock" الساعة، وكل المربعات المضافة تبيّن نفس
         * الاختيار. قبل ما يختار: إذا عنده مربع ساعة بس، يبقى ساعة.
         */
        fun boxKind(ctx: Context): String {
            val k = data(ctx)?.optString("kind") ?: ""
            if (k == "times" || k == "clock") return k
            return try {
                val m = AppWidgetManager.getInstance(ctx)
                val t = m.getAppWidgetIds(ComponentName(ctx, PrayerWidget::class.java)).size
                val c = m.getAppWidgetIds(ComponentName(ctx, PrayerClockWidget::class.java)).size
                if (c > 0 && t == 0) "clock" else "times"
            } catch (e: Exception) {
                "times"
            }
        }

        /**
         * الشكل حسب حجم الويدجت: قصير = الخمس صلوات بصف واحد، طويل = كل صلاة
         * بسطر وكتابة أكبر. بأندرويد ١٢ وفوق الموبايل يختار وحده لما يتغيّر الحجم.
         */
        private fun viewsFor(ctx: Context, mgr: AppWidgetManager, id: Int): RemoteViews {
            if (boxKind(ctx) == "clock") return PrayerClockWidget.clockViews(ctx, mgr, id)
            return timesViews(ctx, mgr, id)
        }

        /** شكل أوقات الصلاة نفسه (بدون النظر لاختيار المربع) */
        fun timesViews(ctx: Context, mgr: AppWidgetManager, id: Int): RemoteViews {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                return RemoteViews(
                    mapOf(
                        SizeF(110f, 100f) to build(ctx, R.layout.widget_prayer),
                        SizeF(180f, 175f) to build(ctx, R.layout.widget_prayer_tall),
                    )
                )
            }
            val o = mgr.getAppWidgetOptions(id)
            val h = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            return build(ctx, if (h >= 175) R.layout.widget_prayer_tall else R.layout.widget_prayer)
        }

        private fun sp(v: RemoteViews, id: Int, size: Float) =
            v.setTextViewTextSize(id, TypedValue.COMPLEX_UNIT_SP, size)

        /** يطلب من الموبايل يضيف الويدجت للشاشة (أندرويد ٨ وفوق) */
        fun requestPin(ctx: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val mgr = AppWidgetManager.getInstance(ctx)
            if (!mgr.isRequestPinAppWidgetSupported) return false
            return mgr.requestPinAppWidget(ComponentName(ctx, PrayerWidget::class.java), null, null)
        }

        fun data(ctx: Context): JSONObject? = try {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("data", null)?.let { JSONObject(it) }
        } catch (e: Exception) {
            null
        }

        private fun build(ctx: Context, layout: Int): RemoteViews {
            val v = RemoteViews(ctx.packageName, layout)
            val tall = layout == R.layout.widget_prayer_tall
            ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
                val pi = PendingIntent.getActivity(
                    ctx, 0, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                v.setOnClickPendingIntent(R.id.widget_root, pi)
            }
            val d = data(ctx) ?: return v
            val th = WidgetTheme.of(d.optString("theme"))
            // الصف القصير ضيّق، فالكتابة تكبر بس شوية حتى ما تنقص الأوقات
            val k = WidgetTheme.textScale(d.optString("size")).let { if (tall) it else minOf(it, 1.15f) }
            sp(v, R.id.hijri, (if (tall) 14f else 13f) * k)
            sp(v, R.id.city, (if (tall) 14f else 13f) * k)
            sp(v, R.id.next_line, (if (tall) 20f else 18f) * k)
            sp(v, R.id.next_count, (if (tall) 20f else 16f) * k)
            sp(v, R.id.next_left, (if (tall) 20f else 16f) * k)
            // مربعات الصف القصير ضيقة: الأوقات تبقى بحجمها حتى ما تنقص
            for (i in 0 until 5) {
                sp(v, NAMES[i], if (tall) 16f * k else 12f)
                sp(v, TIMES[i], if (tall) 18f * k else 13f)
            }
            v.setInt(R.id.widget_root, "setBackgroundResource", th.bg)
            v.setTextColor(R.id.hijri, th.text)
            v.setTextColor(R.id.city, th.text)
            v.setTextColor(R.id.next_line, th.strong)
            v.setTextColor(R.id.next_count, th.strong)
            v.setTextColor(R.id.next_left, th.text)
            try {
                val now = System.currentTimeMillis()
                val days = d.getJSONArray("days")
                // اليوم الحالي = أول يوم عشاه بعدها ما فاتت (بعد العشاء نعرض باچر)
                var day: JSONObject? = null
                for (i in 0 until days.length()) {
                    val t = days.getJSONObject(i).getJSONArray("t")
                    if (t.getLong(t.length() - 1) > now) { day = days.getJSONObject(i); break }
                }
                v.setTextViewText(R.id.city, d.optString("city"))
                if (day == null) {
                    v.setTextViewText(R.id.next_line, d.optString("open"))
                    v.setTextViewText(R.id.hijri, "")
                    return v
                }
                v.setTextViewText(R.id.hijri, day.optString("h"))
                val labels = d.getJSONArray("labels")
                val t = day.getJSONArray("t")
                val s = day.getJSONArray("s")
                var next = -1
                for (i in 0 until t.length()) if (t.getLong(i) > now) { next = i; break }
                for (i in 0 until minOf(5, t.length())) {
                    v.setTextViewText(NAMES[i], labels.optString(i))
                    v.setTextViewText(TIMES[i], s.optString(i))
                    val hl = i == next
                    v.setInt(CELLS[i], "setBackgroundResource",
                        if (hl) th.cellHl else R.drawable.widget_cell)
                    v.setTextColor(NAMES[i], if (hl) th.strong else th.text)
                    v.setTextColor(TIMES[i], if (hl) th.strong else th.text)
                }
                if (next >= 0) {
                    v.setTextViewText(R.id.next_line,
                        "${d.optString("next")} ${labels.optString(next)} • ${s.optString(next)}")
                    v.setViewVisibility(R.id.next_line, View.VISIBLE)
                    // عدّاد الوقت الباقي للصلاة الجاية (ينحسب بالموبايل نفسه بدون تحديث)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        val base = SystemClock.elapsedRealtime() + (t.getLong(next) - now)
                        v.setChronometer(R.id.next_count, base, null, true)
                        v.setChronometerCountDown(R.id.next_count, true)
                        v.setViewVisibility(R.id.next_count, View.VISIBLE)
                        val left = d.optString("left")
                        if (left.isNotEmpty()) {
                            v.setTextViewText(R.id.next_left, left)
                            v.setViewVisibility(R.id.next_left, View.VISIBLE)
                        }
                    }
                } else {
                    v.setViewVisibility(R.id.next_count, View.GONE)
                    v.setViewVisibility(R.id.next_left, View.GONE)
                }
            } catch (e: Exception) {
                // بيانات ناقصة: يبقى الشكل الافتراضي
            }
            return v
        }

        private fun refreshIntent(ctx: Context): PendingIntent {
            val i = Intent(ctx, PrayerWidget::class.java).setAction(ACTION_REFRESH)
            return PendingIntent.getBroadcast(
                ctx, 7302, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        /** منبّه هادئ بوقت الصلاة الجاية حتى الويدجت يحرّك التأشير */
        private fun scheduleNext(ctx: Context) {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val pi = refreshIntent(ctx)
            am.cancel(pi)
            val d = data(ctx) ?: return
            val now = System.currentTimeMillis()
            var next = Long.MAX_VALUE
            try {
                val days = d.getJSONArray("days")
                for (i in 0 until days.length()) {
                    val t = days.getJSONObject(i).getJSONArray("t")
                    for (j in 0 until t.length()) {
                        val x = t.getLong(j) + 2_000
                        if (x > now && x < next) next = x
                    }
                }
            } catch (e: Exception) {
                return
            }
            if (next == Long.MAX_VALUE) return
            setRefreshAlarm(ctx, am, next, pi)
        }

        /**
         * منبّه تحديث الويدجت بوقت الصلاة بالضبط (حتى لو الموبايل نايم):
         * بدونه، العدّاد يوصل صفر ويكمل بالسالب والتأشير يبقى على الصلاة اللي فاتت
         * لحد ما الموبايل يصحى ويسمح (وبعض الموبايلات تأخّره كثير).
         */
        fun setRefreshAlarm(ctx: Context, am: AlarmManager, at: Long, pi: PendingIntent) {
            try {
                val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
                if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            } catch (e: Exception) {
                try {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                } catch (ignored: Exception) {
                }
            }
        }
    }
}
