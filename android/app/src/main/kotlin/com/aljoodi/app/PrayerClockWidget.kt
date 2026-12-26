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
import android.os.Bundle
import android.os.SystemClock
import android.util.TypedValue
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

    /** المستخدم كبّر أو صغّر الساعة: الكتابة بالنص تكبر وياها */
    override fun onAppWidgetOptionsChanged(ctx: Context, mgr: AppWidgetManager, id: Int, opts: Bundle) {
        mgr.updateAppWidget(id, viewFor(ctx, mgr, id))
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
        private const val SIZE = 520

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
            if (ids.isNotEmpty()) {
                for (id in ids) mgr.updateAppWidget(id, viewFor(ctx, mgr, id))
                scheduleNext(ctx)
            }
            // مربع أوقات صار يبيّن الساعة: يتحدّث ويّا تحديث الساعة (الساعة الرملية كل ربع ساعة)
            if (PrayerWidget.boxKind(ctx) == "clock") PrayerWidget.refreshAll(ctx)
        }

        /** شكل هذا المربع حسب اختيار المستخدم: الساعة، أو أوقات الصلاة */
        private fun viewFor(ctx: Context, mgr: AppWidgetManager, id: Int): RemoteViews =
            if (PrayerWidget.boxKind(ctx) == "times") PrayerWidget.timesViews(ctx, mgr, id)
            else clockViews(ctx, mgr, id)

        /** شكل الساعة نفسه بحجم المربع */
        fun clockViews(ctx: Context, mgr: AppWidgetManager, id: Int): RemoteViews =
            build(ctx, sideOf(mgr.getAppWidgetOptions(id)))

        /** أصغر ضلع للساعة بالـ dp (الدائرة تاخذه)، أو ١٨٠ إذا ما نعرف */
        private fun sideOf(o: Bundle?): Float {
            val w = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
            val h = o?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0
            val side = listOf(w, h).filter { it > 0 }.minOrNull() ?: 180
            return side.toFloat().coerceIn(100f, 420f)
        }

        /** زاوية الوقت على دائرة ٢٤ ساعة: نص الليل جوه والظهر فوك (بالدرجات من فوك، مع عقارب الساعة) */
        private fun angleOf(ms: Long): Float {
            val c = Calendar.getInstance().apply { timeInMillis = ms }
            val minutes = c.get(Calendar.HOUR_OF_DAY) * 60 + c.get(Calendar.MINUTE)
            return ((minutes / 1440f) * 360f + 180f) % 360f
        }

        private fun build(ctx: Context, side: Float): RemoteViews {
            val v = RemoteViews(ctx.packageName, R.layout.widget_clock)
            ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
                val pi = PendingIntent.getActivity(
                    ctx, 1, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                v.setOnClickPendingIntent(R.id.clock_root, pi)
            }
            val d = PrayerWidget.data(ctx)
            val th = WidgetTheme.of(d?.optString("theme"))
            // الكتابة بالنص تمشي ويا حجم الساعة ويا الحجم اللي اختاره المستخدم،
            // وتبقى داخل الحلقة (أكبر حد للكبير جداً)
            val size = d?.optString("size")
            val k = minOf(WidgetTheme.textScale(size), 1.25f) * (side / 180f)
            v.setTextViewTextSize(R.id.clock_next, TypedValue.COMPLEX_UNIT_SP, 15f * k)
            v.setTextViewTextSize(R.id.clock_count, TypedValue.COMPLEX_UNIT_SP, 17f * k)
            v.setTextViewTextSize(R.id.clock_time, TypedValue.COMPLEX_UNIT_SP, 12.5f * k)
            val ds = WidgetTheme.dialScale(size)
            // شكل الساعة وعلاماتها (يختارها المستخدم من التطبيق)
            val face = d?.optString("clock")?.takeIf { it.isNotEmpty() } ?: "ring"
            val marker = d?.optString("marker")?.takeIf { it.isNotEmpty() } ?: "dot"
            val rtl = d?.optBoolean("rtl", true) ?: true
            val showNow = face != "ring"
            v.setViewVisibility(R.id.clock_now, if (showNow) View.VISIBLE else View.GONE)
            v.setTextColor(R.id.clock_now, th.strong)
            v.setTextViewTextSize(
                R.id.clock_now, TypedValue.COMPLEX_UNIT_SP,
                (if (face == "digital") 30f else 20f) * k
            )
            // بالكلاسيكية الوقت الحالي يكفي بدل سطر وقت الصلاة
            v.setViewVisibility(R.id.clock_time, if (face == "classic") View.GONE else View.VISIBLE)
            // بالأرقام: الكتابة ترتفع شوية حتى ما تغطي صف الصلوات
            val dens = ctx.resources.displayMetrics.density
            v.setViewPadding(
                R.id.clock_center,
                // الرملية على اليسار، فالكتابة تنزاح يمين
                if (face == "hourglass") (side * 0.42f * dens).toInt() else 0,
                0, 0,
                if (face == "digital") (side * 0.30f * dens).toInt() else 0
            )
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
                    v.setImageViewBitmap(R.id.clock_dial, dial(LongArray(0), emptyList(), -1, th, scale = ds, face = face, marker = marker, rtl = rtl, hgText = false))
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
                v.setImageViewBitmap(R.id.clock_dial, dial(times, names, next, th, scale = ds, face = face, marker = marker, rtl = rtl, hgText = false))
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

        /** زاوية الوقت على ساعة ١٢ ساعة (الـ١٢ فوك) */
        private fun angle12(ms: Long): Float {
            val c = Calendar.getInstance().apply { timeInMillis = ms }
            val minutes = (c.get(Calendar.HOUR_OF_DAY) % 12) * 60 + c.get(Calendar.MINUTE)
            return (minutes / 720f) * 360f
        }

        /**
         * يرسم وجه الساعة كصورة (يستعمله الويدجت وصورة قفل الشاشة).
         * [face]: ring = دائرة اليوم (٢٤ ساعة)، classic = ساعة ١٢ ساعة بأرقام،
         * digital = بطاقة وتحتها الصلوات (الوقت والعدّاد بالكتابة فوكها).
         * [marker]: dot = نقطة، star = نجمة، bar = خط.
         */
        fun dial(
            times: LongArray,
            names: List<String>,
            next: Int,
            th: WidgetTheme,
            size: Int = SIZE,
            scale: Float = 1f,
            face: String = "ring",
            marker: String = "dot",
            rtl: Boolean = true,
            at: Long = System.currentTimeMillis(),
            hgText: Boolean = true,
        ): Bitmap {
            val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val c = Canvas(bmp)
            val half = size / 2f
            val cream = th.text
            val white = th.strong

            val bg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = RadialGradient(
                    half, half * 0.8f, half,
                    th.dialLight, th.dialDark,
                    Shader.TileMode.CLAMP
                )
            }
            if (face == "hourglass") {
                c.drawRoundRect(RectF(size * 0.02f, size * 0.02f, size * 0.98f, size * 0.98f),
                    size * 0.12f, size * 0.12f, bg)
                drawHourglass(c, size, times, names, next, th, scale, at, hgText)
                return bmp
            }
            if (face == "digital") {
                c.drawRoundRect(RectF(size * 0.02f, size * 0.02f, size * 0.98f, size * 0.98f),
                    size * 0.12f, size * 0.12f, bg)
                drawDigitalRow(c, size, times, names, next, th, scale, marker)
                return bmp
            }
            c.drawCircle(half, half, half * 0.98f, bg)

            val classic = face == "classic"
            val ringR = half * (if (classic) 0.70f else 0.56f)
            val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE
                strokeWidth = half * 0.035f
                color = cream
                alpha = 110
            }
            c.drawCircle(half, half, ringR, ring)

            // علامات الساعات داخل الحلقة
            val tick = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = cream; alpha = 150 }
            val count = if (classic) 12 else 24
            for (h in 0 until count) {
                val deg = if (classic) h * 30.0 else (h * 15.0 + 180.0) % 360.0
                val a = Math.toRadians(deg)
                val long = if (classic) h % 3 == 0 else h % 6 == 0
                val r1 = ringR - half * 0.05f
                val r2 = ringR - half * (if (long) 0.11f else 0.08f)
                tick.strokeWidth = half * (if (long) 0.022f else 0.012f)
                c.drawLine(
                    half + r1 * sin(a).toFloat(), half - r1 * cos(a).toFloat(),
                    half + r2 * sin(a).toFloat(), half - r2 * cos(a).toFloat(), tick
                )
            }
            if (classic) {
                // الأرقام ١٢ و٣ و٦ و٩ برّه الحلقة
                val num = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = cream
                    textSize = half * 0.12f
                    textAlign = Paint.Align.CENTER
                    typeface = Typeface.DEFAULT_BOLD
                }
                val labels = if (rtl) listOf("١٢", "٣", "٦", "٩") else listOf("12", "3", "6", "9")
                val r = ringR + half * 0.15f
                for (i in 0 until 4) {
                    val a = Math.toRadians(i * 90.0)
                    c.drawText(labels[i], half + r * sin(a).toFloat(),
                        half - r * cos(a).toFloat() + num.textSize * 0.35f, num)
                }
            }

            if (times.isEmpty()) return bmp
            fun ang(ms: Long) = if (classic) angle12(ms) else angleOf(ms)

            // القوس من الصلاة اللي فاتت لحد الجاية
            if (next >= 0) {
                val prev = if (next == 0) times.size - 1 else next - 1
                val a0 = ang(times[prev])
                val a1 = ang(times[next])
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

            // علامات الصلوات وأسماؤها
            val label = Paint(Paint.ANTI_ALIAS_FLAG)
            val baseText = half * (if (classic) 0.10f else 0.115f) * scale
            for (i in times.indices) {
                val deg = ang(times[i])
                val a = Math.toRadians(deg.toDouble())
                val hl = i == next
                val x = half + ringR * sin(a).toFloat()
                val y = half - ringR * cos(a).toFloat()
                drawMarker(c, marker, x, y, deg, half, hl, th)
                if (i >= names.size) continue
                // ساعة الدائرة: الاسم برّه الحلقة. الساعة الكلاسيكية: جوه الحلقة
                val lr = if (classic) ringR - half * 0.20f else ringR + half * 0.12f
                label.color = if (hl) white else cream
                label.typeface = if (hl) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
                val sx = sin(a).toFloat()
                label.textAlign = when {
                    classic -> Paint.Align.CENTER
                    sx > 0.35f -> Paint.Align.LEFT
                    sx < -0.35f -> Paint.Align.RIGHT
                    else -> Paint.Align.CENTER
                }
                val lx = half + lr * sx
                // الاسم يكبر حسب الاختيار، ويتصغّر وحده إذا راح يطلع برّه الصورة
                label.textSize = baseText
                val edge = size * 0.01f
                val room = when (label.textAlign) {
                    Paint.Align.LEFT -> size - edge - lx
                    Paint.Align.RIGHT -> lx - edge
                    else -> 2f * minOf(lx - edge, size - edge - lx)
                }
                val w = label.measureText(names[i])
                if (w > room && room > 0f) label.textSize = baseText * (room / w)
                val ly = half - lr * cos(a).toFloat() + label.textSize * 0.35f
                c.drawText(names[i], lx, ly, label)
            }
            return bmp
        }

        /**
         * ساعة رملية: الرمل اللي فوك هو الباقي للصلاة الجاية، واللي تحت اللي مضى
         * من بعد الصلاة اللي فاتت. وجنبها اسم الجاية ووقتها.
         */
        private fun drawHourglass(
            c: Canvas, size: Int, times: LongArray, names: List<String>, next: Int,
            th: WidgetTheme, scale: Float, at: Long, withText: Boolean,
        ) {
            val s = size.toFloat()
            var frac = 0f
            if (times.isNotEmpty() && next >= 0 && next < times.size) {
                val to = times[next]
                var from = if (next == 0) times[times.size - 1] else times[next - 1]
                if (from >= to) from -= 24L * 3600_000L
                val total = (to - from).toFloat()
                if (total > 0f) frac = ((at - from) / total).coerceIn(0f, 1f)
            }
            // الساعة على اليسار، والكتابة على اليمين
            val gw = s * 0.34f
            val gh = s * 0.80f
            val left = s * 0.10f
            val top = (s - gh) / 2f
            val cap = gh * 0.075f
            val gl = left + gw * 0.08f
            val gr = left + gw * 0.92f
            val gt = top + cap * 0.9f
            val gb = top + gh - cap * 0.9f
            val cx = (gl + gr) / 2f
            val w = (gr - gl) / 2f
            val mid = (gt + gb) / 2f
            val hh = gb - gt
            val neck = w * 0.07f
            val glass = android.graphics.Path().apply {
                moveTo(cx - w * 0.86f, gt); lineTo(cx + w * 0.86f, gt)
                cubicTo(cx + w * 1.06f, gt + hh * 0.20f, cx + w * 0.30f, mid - hh * 0.10f, cx + neck, mid)
                cubicTo(cx + w * 0.30f, mid + hh * 0.10f, cx + w * 1.06f, gb - hh * 0.20f, cx + w * 0.86f, gb)
                lineTo(cx - w * 0.86f, gb)
                cubicTo(cx - w * 1.06f, gb - hh * 0.20f, cx - w * 0.30f, mid + hh * 0.10f, cx - neck, mid)
                cubicTo(cx - w * 0.30f, mid - hh * 0.10f, cx - w * 1.06f, gt + hh * 0.20f, cx - w * 0.86f, gt)
                close()
            }
            val glassFill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x30FFFFFF }
            c.drawPath(glass, glassFill)
            val sandColor = th.strong
            val sand = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = android.graphics.LinearGradient(0f, gt, 0f, gb,
                    intArrayOf(0xFFF6D58E.toInt(), 0xFFE8B04A.toInt(), 0xFFB97A2A.toInt()), null,
                    Shader.TileMode.CLAMP)
            }
            c.save()
            c.clipPath(glass)
            val upH = (mid - gt) * 0.86f
            val remain = 1f - frac
            if (remain > 0.002f) {
                val level = mid - upH * Math.pow(remain.toDouble(), 0.75).toFloat()
                c.drawPath(android.graphics.Path().apply {
                    moveTo(gl, level + 2f); quadTo(cx, level - 3f, gr, level + 2f)
                    lineTo(gr, mid); lineTo(gl, mid); close()
                }, sand)
            }
            val lowH = (gb - mid) * 0.80f
            val peak = gb - lowH * Math.pow(frac.toDouble(), 0.8).toFloat()
            if (frac > 0.002f) {
                val base = gb - lowH * 0.30f * Math.pow(frac.toDouble(), 0.8).toFloat()
                c.drawPath(android.graphics.Path().apply {
                    moveTo(gl, gb); lineTo(gl, base)
                    quadTo(cx - w * 0.25f, peak, cx, peak)
                    quadTo(cx + w * 0.25f, peak, gr, base)
                    lineTo(gr, gb); close()
                }, sand)
            }
            if (frac > 0f && frac < 1f) {
                c.drawLine(cx, mid, cx, peak, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = 0xFFF6D58E.toInt(); strokeWidth = maxOf(1.5f, w * 0.04f)
                })
            }
            c.restore()
            c.drawPath(glass, Paint(Paint.ANTI_ALIAS_FLAG).apply {
                style = Paint.Style.STROKE; strokeWidth = maxOf(1.5f, w * 0.045f); color = 0x99FFFFFF.toInt()
            })
            // لمعة
            c.drawArc(RectF(gl + w * 0.2f, gt + hh * 0.05f, cx, mid - hh * 0.07f), 171f, 81f, false,
                Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    style = Paint.Style.STROKE; strokeCap = Paint.Cap.ROUND
                    strokeWidth = w * 0.08f; color = 0x66FFFFFF
                })
            // الغطاء الخشبي
            val wood = Paint(Paint.ANTI_ALIAS_FLAG)
            for (y in floatArrayOf(top, top + gh - cap)) {
                wood.shader = android.graphics.LinearGradient(0f, y, 0f, y + cap,
                    intArrayOf(0xFFB0805A.toInt(), 0xFF7A4A26.toInt(), 0xFF4E2E16.toInt()), null,
                    Shader.TileMode.CLAMP)
                c.drawRoundRect(RectF(left, y, left + gw, y + cap), cap * 0.45f, cap * 0.45f, wood)
            }
            // الكتابة: اسم الصلاة الجاية ووقتها (بالويدجت الكتابة فوك الصورة)
            if (!withText || next < 0 || next >= times.size) return
            val tx = left + gw + s * 0.06f
            val room = s * 0.96f - tx
            val name = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = sandColor; typeface = Typeface.DEFAULT_BOLD
                textSize = s * 0.12f * scale; textAlign = Paint.Align.LEFT
            }
            val label = if (next < names.size) names[next] else ""
            if (name.measureText(label) > room) name.textSize *= room / name.measureText(label)
            c.drawText(label, tx, s * 0.42f, name)
            val cal = Calendar.getInstance().apply { timeInMillis = times[next] }
            val h12 = (cal.get(Calendar.HOUR_OF_DAY) + 11) % 12 + 1
            val t = String.format("%d:%02d", h12, cal.get(Calendar.MINUTE))
            val tm = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = th.text; textSize = s * 0.11f * scale; textAlign = Paint.Align.LEFT
            }
            c.drawText(t, tx, s * 0.58f, tm)
        }

        /** علامة صلاة: نقطة، نجمة ثمانية، أو خط باتجاه المركز */
        private fun drawMarker(
            c: Canvas, marker: String, x: Float, y: Float, deg: Float,
            half: Float, hl: Boolean, th: WidgetTheme,
        ) {
            val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = if (hl) th.strong else th.text }
            val r = half * (if (hl) 0.075f else 0.05f)
            when (marker) {
                "star" -> {
                    val path = android.graphics.Path()
                    for (k in 0 until 16) {
                        val rr = if (k % 2 == 0) r * 1.25f else r * 0.62f
                        val a = Math.toRadians(k * 22.5)
                        val px = x + rr * sin(a).toFloat()
                        val py = y - rr * cos(a).toFloat()
                        if (k == 0) path.moveTo(px, py) else path.lineTo(px, py)
                    }
                    path.close()
                    c.drawPath(path, p)
                }
                "bar" -> {
                    p.strokeWidth = r * 0.9f
                    p.strokeCap = Paint.Cap.ROUND
                    val a = Math.toRadians(deg.toDouble())
                    val dx = sin(a).toFloat() * r * 1.4f
                    val dy = -cos(a).toFloat() * r * 1.4f
                    c.drawLine(x - dx, y - dy, x + dx, y + dy, p)
                }
                else -> {
                    c.drawCircle(x, y, r, p)
                    if (hl) {
                        p.color = th.dialDark
                        c.drawCircle(x, y, half * 0.035f, p)
                    }
                }
            }
        }

        /** شكل الأرقام: صف الصلوات تحت البطاقة، والجاية مأشّرة */
        private fun drawDigitalRow(
            c: Canvas, size: Int, times: LongArray, names: List<String>,
            next: Int, th: WidgetTheme, scale: Float, marker: String,
        ) {
            val n = minOf(times.size, names.size)
            if (n == 0) return
            val cell = size * 0.9f / n
            val y = size * 0.84f
            val label = Paint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER }
            for (i in 0 until n) {
                // بالعربي الفجر يمين
                val idx = i
                val cx = size * 0.95f - cell * (idx + 0.5f)
                val hl = i == next
                drawMarker(c, marker, cx, y - size * 0.07f, 0f, size / 2f, hl, th)
                label.color = if (hl) th.strong else th.text
                label.typeface = if (hl) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
                label.textSize = size * 0.055f * scale
                val w = label.measureText(names[i])
                if (w > cell * 0.95f) label.textSize *= cell * 0.95f / w
                c.drawText(names[i], cx, y + label.textSize * 0.6f, label)
            }
        }

        private fun refreshIntent(ctx: Context): PendingIntent {
            val i = Intent(ctx, PrayerClockWidget::class.java).setAction(ACTION_REFRESH)
            return PendingIntent.getBroadcast(
                ctx, 7303, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        /** يتحدّث بوقت الصلاة الجاية حتى ينقل التأشير والقوس */
        fun scheduleNext(ctx: Context) {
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
                        val x = t.getLong(j) + 2_000
                        if (x > now && x < next) next = x
                    }
                }
            } catch (e: Exception) {
                return
            }
            if (next == Long.MAX_VALUE) return
            // الساعة الرملية: الرمل ينزل، فنحدّثها كل ربع ساعة تقريباً (بدون ما نصحّي الموبايل)،
            // ووقت الصلاة نفسه بالضبط حتى العدّاد والتأشير ينتقلون للصلاة الجاية
            if (d.optString("clock") == "hourglass" && now + 15 * 60_000L < next) {
                am.setAndAllowWhileIdle(AlarmManager.RTC, now + 15 * 60_000L, pi)
                return
            }
            PrayerWidget.setRefreshAlarm(ctx, am, next, pi)
        }
    }
}
