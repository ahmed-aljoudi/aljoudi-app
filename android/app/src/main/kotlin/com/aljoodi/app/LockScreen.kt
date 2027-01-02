package com.aljoodi.app

import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import android.view.View
import android.view.WindowManager
import android.widget.RemoteViews
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.RenderMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin
import org.json.JSONObject

/**
 * «شاشة الجودي» فوق قفل الموبايل (اختيارية، مطفأة بالأصل).
 * خدمة صغيرة تبين إشعار الصلاة القادمة بخط كبير، وكل ما ينطفي الموبايل
 * تحضّر شاشة الجودي حتى تطلع أول ما يشتغل (فوق القفل، بدون ما تفتحه).
 * تحتاج إذن «الظهور فوق التطبيقات» حتى تقدر تفتح الشاشة والموبايل مقفول.
 */
object LockScreen {
    const val NOTIF_ID = 7430
    private const val CHANNEL = "aljoodi_lock_screen"

    private fun prefs(ctx: Context) =
        ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    /** «شاشة الجودي» شغّالة (لازم تطابق AppConfig.lockScreenFeature بالدارت) */
    const val FEATURE = true

    fun isOn(ctx: Context): Boolean =
        FEATURE && prefs(ctx).getBoolean("flutter.lockScreenOn", false)

    fun canOverlay(ctx: Context): Boolean = Settings.canDrawOverlays(ctx)

    fun start(ctx: Context) {
        val i = Intent(ctx, LockScreenService::class.java)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i)
            else ctx.startService(i)
        } catch (ignored: Throwable) {
        }
    }

    /**
     * ٢٦ ك١ (أحمد): «مرات تشتغل ومرات ماكو». بعض التلفونات (HONOR وهواوي)
     * تسكّر الخدمة حتى توفّر البطارية، وكانت ما ترجع إلا بعد فتح التطبيق.
     * هسه ترجع وحدها مع تحديث الأوقات اليومي وتحديث الويدجت وتغيّر الوقت.
     */
    fun ensureRunning(ctx: Context) {
        if (LockScreenService.instance != null) return
        if (!isOn(ctx) || !canOverlay(ctx)) return
        start(ctx)
    }

    fun stop(ctx: Context) {
        try {
            ctx.stopService(Intent(ctx, LockScreenService::class.java))
        } catch (ignored: Throwable) {
        }
    }

    fun openOverlaySettings(ctx: Context) {
        val i = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:${ctx.packageName}")
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            ctx.startActivity(i)
        } catch (e: Exception) {
            try {
                ctx.startActivity(
                    Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
            } catch (ignored: Exception) {
            }
        }
    }

    // ---------- المحرّك (يبقى جاهز حتى الشاشة تطلع فوراً) ----------
    @Volatile private var engine: FlutterEngine? = null

    fun engine(ctx: Context): FlutterEngine {
        engine?.let { return it }
        val app = ctx.applicationContext
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(app)
        loader.ensureInitializationComplete(app, null)
        // بدون تسجيل كل الإضافات تلقائياً: لو تتسجّل كلها (منها مشغّل التلاوة
        // بالخلفية) بمحرّك ثاني بنفس العملية، التطبيق نفسه يعلك عند الفتح.
        // شاشة القفل تحتاج بس الإعدادات المحفوظة (نفس طريقة BackgroundRefresh).
        val e = FlutterEngine(app, null, false)
        e.plugins.add(SharedPreferencesPlugin())
        e.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "lockMain")
        )
        engine = e
        return e
    }

    /**
     * ٢٨ ك١ (أحمد، «تعلك بقفل الشاشة»): نجهّز المحرّك من وقت ما يكون التلفون
     * مفتوح (تشغيل الخدمة، أو بعد فتح القفل)، حتى وقت انطفاء الشاشة ما نشغّل
     * محرّك جديد والتلفون يحاول يرجع. إذا المحرّك انشال، يتجهّز بنفس الطريقة.
     */
    fun warm(ctx: Context) {
        if (engine != null || !isOn(ctx) || !canOverlay(ctx)) return
        try {
            engine(ctx)
        } catch (ignored: Throwable) {
        }
    }

    /** وقت آخر مرة رسمت «شاشة الجودي» فعلاً (للتطبيق يبينه بصفحتها) */
    fun markShown(ctx: Context) {
        try {
            prefs(ctx).edit().putLong("flutter.lockScreenLastShown", System.currentTimeMillis()).apply()
        } catch (ignored: Throwable) {
        }
    }

    fun releaseEngine() {
        try {
            engine?.destroy()
        } catch (ignored: Exception) {
        }
        engine = null
    }

    // ---------- الإشعار الكبير ----------
    private data class Next(
        val name: String, val time: String, val at: Long, val rows: String, val until: Long
    )

    /** الصلاة القادمة من بيانات الويدجت (التطبيق يكتبها لأسبوعين) */
    private fun next(ctx: Context): Next? = try {
        val d: JSONObject = PrayerWidget.data(ctx) ?: return null
        val now = System.currentTimeMillis()
        val days = d.getJSONArray("days")
        val labels = d.getJSONArray("labels")
        var found: Next? = null
        for (i in 0 until days.length()) {
            val day = days.getJSONObject(i)
            val t = day.getJSONArray("t")
            val s = day.getJSONArray("s")
            val n = minOf(5, t.length())
            var k = -1
            for (j in 0 until n) if (t.getLong(j) > now) { k = j; break }
            if (k < 0) continue
            val rows = StringBuilder()
            for (j in 0 until n) {
                if (rows.isNotEmpty()) rows.append('\n')
                rows.append(if (j == k) "◀ " else "    ")
                    .append(labels.optString(j)).append("  ·  ").append(s.optString(j))
            }
            found = Next(labels.optString(k), s.optString(k), t.getLong(k), rows.toString(), t.getLong(k))
            break
        }
        found
    } catch (e: Exception) {
        null
    }

    fun notification(ctx: Context): Notification {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(CHANNEL) == null) {
            val ar = (prefs(ctx).getString("flutter.language", "ar") ?: "ar") == "ar"
            val ch = NotificationChannel(
                CHANNEL,
                if (ar) "شاشة الجودي فوق القفل" else "Aljoodi lock screen",
                NotificationManager.IMPORTANCE_LOW
            )
            ch.setShowBadge(false)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            ch.setSound(null, null)
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
        }
        val open = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
            PendingIntent.getActivity(
                ctx, 7431, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
            Notification.Builder(ctx, CHANNEL) else @Suppress("DEPRECATION") Notification.Builder(ctx)
        b.setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_STATUS)
        if (open != null) b.setContentIntent(open)
        val n = next(ctx)
        if (n != null) {
            val base = SystemClock.elapsedRealtime() + (n.at - System.currentTimeMillis())
            val small = RemoteViews(ctx.packageName, R.layout.lock_notif)
            small.setTextViewText(R.id.ln_name, n.name)
            small.setTextViewText(R.id.ln_time, n.time)
            small.setChronometer(R.id.ln_left, base, null, true)
            small.setChronometerCountDown(R.id.ln_left, true)
            val big = RemoteViews(ctx.packageName, R.layout.lock_notif_big)
            big.setTextViewText(R.id.lb_name, n.name)
            big.setTextViewText(R.id.lb_time, n.time)
            big.setChronometer(R.id.lb_left, base, null, true)
            big.setChronometerCountDown(R.id.lb_left, true)
            big.setTextViewText(R.id.lb_rows, n.rows)
            b.setCustomContentView(small)
                .setCustomBigContentView(big)
                .setStyle(Notification.DecoratedCustomViewStyle())
                .setContentTitle("${n.name} ${n.time}")
        } else {
            b.setContentTitle(ctx.getString(R.string.widget_label))
        }
        return b.build()
    }

    /** الصلاة القادمة الجاية (حتى نحدّث الإشعار بوقتها) */
    fun nextAt(ctx: Context): Long? = next(ctx)?.until

    /** التلفون مقفول فعلاً (القفل ظاهر أو راح يطلع وياه) */
    fun locked(ctx: Context): Boolean {
        val km = ctx.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager ?: return true
        return km.isKeyguardLocked
    }

    fun interactive(ctx: Context): Boolean {
        val pm = ctx.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return true
        return pm.isInteractive
    }

    // ---------- انتظار القفل بالمنبّه (مو بعدّاد التطبيق) ----------
    /** فحوصات بعد انطفاء الشاشة والتلفون بعده مو مقفول: بعد ٥ و١٥ و٤٠ ثانية */
    private val CHECK_AFTER_MS = longArrayOf(5_000L, 15_000L, 40_000L)
    const val EXTRA_TRY = "try"

    private fun checkIntent(ctx: Context, attempt: Int): PendingIntent =
        PendingIntent.getBroadcast(
            ctx, 7432,
            Intent(ctx, LockCheckReceiver::class.java).putExtra(EXTRA_TRY, attempt),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    /**
     * ٣١ ك١ (أحمد، الرمشة السودة وقت التصفح والفيديو، وما صارت لما طفّى
     * «شاشة الجودي»): الشاشة تنطفي وحدها والتلفون بعده مو مقفول، وإحنا كنا
     * نفتح شاشتنا (خلفيتها سودة) فوق تطبيقه، وأول ما يرجّع الشاشة تتسكّر:
     * رمشة سودة، وتطبيقه (الفيديو) يوقف ويرجع. هسه ما نفتح شي إلا والتلفون
     * مقفول فعلاً. إذا القفل يجي بعد شوية، نفحص بمنبّه النظام (هواتف HONOR
     * توقف عدّادات التطبيق والشاشة منطفية، بس المنبّه يشتغل).
     */
    fun scheduleCheck(ctx: Context, attempt: Int) {
        if (attempt >= CHECK_AFTER_MS.size) return
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? android.app.AlarmManager ?: return
        val at = SystemClock.elapsedRealtime() + CHECK_AFTER_MS[attempt]
        val pi = checkIntent(ctx, attempt)
        try {
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
            if (exact) am.setExactAndAllowWhileIdle(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pi)
            else am.setAndAllowWhileIdle(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pi)
        } catch (ignored: Throwable) {
        }
    }

    fun cancelCheck(ctx: Context) {
        try {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as? android.app.AlarmManager ?: return
            am.cancel(checkIntent(ctx, 0))
        } catch (ignored: Throwable) {
        }
    }

    /**
     * ١ ك٢ ٢٠٢٧ (أحمد، 1.17.3: «شاشة جودي بلفقل الشاشة ميشتغل»): بهواتف HONOR
     * القفل ما يبين «مقفول» وقت انطفاء الشاشة (يتسجّل بعدين)، والفحص بالمنبّه
     * يتأخر دقايق إذا إذن «المنبّهات الدقيقة» مو مفعّل، فكانت ما تطلع أبد.
     * أندرويد ١١ وفوق: نفتح الشاشة وقت الانطفاء مثل 1.14.4 بس مخفية تماماً
     * (شفافة، ما تنلمس، التطبيق اللي تحتها يبين)، وأول ما ترجع الشاشة نقرر:
     * مقفول = تبين، مو مقفول = تتسكّر بدون ما يشوف شي (فما ترجع الرمشة السودة).
     */
    fun hiddenStart(): Boolean = false

    /**
     * ٢ ك٢ ٢٠٢٧ (أحمد، 1.18.0: «قفل الشاشة الجودي لا يعمل... كل لي منزله»):
     * طريقة 1.17.4 (نافذة شفافة مخفية وقت الانطفاء) ما تشتغل: أندرويد ما يخلي
     * نافذة شفافة تغطي القفل، فقفل الموبايل يبقى فوكها وهي ما تبين. هسه الشاشة
     * دائماً نافذة عادية (مو شفافة). إذا القفل يتسجّل بعد انطفاء الشاشة (HONOR)،
     * تنفتح أول ما ترجع الشاشة والتلفون مقفول. إذا رجعت والتلفون مو مقفول، ما
     * تنفتح أبد (فما ترجع الرمشة السودة).
     */
    val WAKE_RECHECK_MS = longArrayOf(150L, 300L)

    fun inCall(ctx: Context): Boolean {
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        return am.mode == AudioManager.MODE_IN_CALL || am.mode == AudioManager.MODE_IN_COMMUNICATION ||
            am.mode == AudioManager.MODE_RINGTONE
    }
}

class LockScreenService : Service() {
    companion object {
        /** الخدمة الشغّالة هسه (null = مطفية) */
        @Volatile
        var instance: LockScreenService? = null

        /**
         * ٢٥ ك١ (أحمد): «الاوقات يطابق الاوقات مع البرنامج وما الصلاة لي باعلا
         * فقل الشاشة». التطبيق كتب أوقات جديدة (غيّر المدينة أو الطريقة أو
         * الدقائق): إشعار الصلاة الجاية فوق القفل يتحدّث هسه، مو بعدين.
         */
        fun timesChanged() {
            val s = instance ?: return
            s.main.post { s.refreshNow() }
        }
    }

    private val main = Handler(Looper.getMainLooper())

    fun refreshNow() = refresh()
    private val tick = object : Runnable {
        override fun run() {
            refresh()
        }
    }

    /**
     * ٢٦ ك١ (أحمد): 1.14.5 و1.14.7 انتظرن القفل بعد انطفاء الشاشة، و«اول
     * مره فتح بعدها هسه لا». هواتف HONOR توقف عدّادات التطبيق وقفل التشغيل
     * والشاشة منطفية، فالانتظار ما يكمل أبد وما تطلع. نرجع لطريقة 1.14.4
     * اللي كانت تشتغل زين: نفتحها وقت انطفاء الشاشة مباشرة، وإذا رجّع
     * الشاشة والتلفون مو مقفول تتسكّر وحدها (closeIfUnlocked). وقت تشغيل
     * الشاشة ما نفتح أي شي.
     */
    private fun showLock(ctx: Context) {
        pendingWake = false
        if (!LockScreen.isOn(ctx) || !LockScreen.canOverlay(ctx) || LockScreen.inCall(ctx)) return
        // التلفون مو مقفول (الشاشة انطفت وحدها، أو حسّاس القرب، أو القفل
        // يجي بعد شوية): ما نفتح فوق تطبيقه. نفحص بعدين بالمنبّه، ولما ترجع الشاشة.
        if (LockScreen.locked(ctx)) {
            launch(ctx)
            return
        }
        pendingWake = true
        LockScreen.scheduleCheck(ctx, 0)
    }

    /** الشاشة انطفت والتلفون بعده مو مقفول: نقرر لما ترجع الشاشة */
    private var pendingWake = false
    private var wakeTries = 0
    private val wakeCheck = object : Runnable {
        override fun run() {
            onWake(this@LockScreenService)
        }
    }

    /** الشاشة رجعت: إذا انقفل بعد الانطفاء، تنفتح هسه (نافذة عادية فوق القفل) */
    private fun onWake(ctx: Context) {
        if (!pendingWake) return
        if (LockActivity.showing || !LockScreen.isOn(ctx) || !LockScreen.canOverlay(ctx) ||
            LockScreen.inCall(ctx)
        ) {
            pendingWake = false
            return
        }
        if (LockScreen.locked(ctx)) {
            pendingWake = false
            launch(ctx)
            return
        }
        // القفل ممكن يتسجّل لحظة بعد رجوع الشاشة: فحصين قصار، وبعدها نترك
        if (wakeTries < LockScreen.WAKE_RECHECK_MS.size) {
            main.removeCallbacks(wakeCheck)
            main.postDelayed(wakeCheck, LockScreen.WAKE_RECHECK_MS[wakeTries++])
        } else {
            pendingWake = false
        }
    }

    /** من فحص المنبّه: الشاشة بعدها منطفية والتلفون صار مقفول */
    fun showFromCheck(ctx: Context, attempt: Int) {
        if (!LockScreen.isOn(ctx) || !LockScreen.canOverlay(ctx) || LockScreen.inCall(ctx)) return
        if (LockScreen.interactive(ctx) || LockActivity.showing) return
        if (LockScreen.locked(ctx)) {
            pendingWake = false
            launch(ctx)
        } else {
            LockScreen.scheduleCheck(ctx, attempt + 1)
        }
    }

    private fun launch(ctx: Context) {
        try {
            LockScreen.engine(ctx)
            ctx.startActivity(
                Intent(ctx, LockActivity::class.java).addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_ANIMATION or
                        Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
                )
            )
        } catch (ignored: Exception) {
        }
    }

    private val warmTask = Runnable { LockScreen.warm(this) }

    private val screen = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_OFF -> showLock(ctx)
                // الشاشة رجعت: فحوصات القفل ما عاد إلها داعي
                Intent.ACTION_SCREEN_ON -> {
                    LockScreen.cancelCheck(ctx)
                    LockActivity.current?.decide()
                    wakeTries = 0
                    main.removeCallbacks(wakeCheck)
                    onWake(ctx)
                }
                // فتح القفل: نجهّز المحرّك بعد ثواني (مو وقت الرجوع)
                Intent.ACTION_USER_PRESENT -> {
                    LockScreen.cancelCheck(ctx)
                    pendingWake = false
                    main.removeCallbacks(wakeCheck)
                    LockActivity.current?.closeIfHidden()
                    main.removeCallbacks(warmTask)
                    main.postDelayed(warmTask, 3000)
                }
            }
        }
    }

    /**
     * التلفون ناقصه ذاكرة: نشيل المحرّك الثاني (والشاشة مو ظاهرة)، ويتجهّز
     * من جديد بعد فتح القفل الجاي. ما نشيله لمجرد إن التطبيق راح للخلفية.
     */
    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        @Suppress("DEPRECATION")
        val low = level == android.content.ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL ||
            level >= android.content.ComponentCallbacks2.TRIM_MEMORY_MODERATE
        if (low && !LockActivity.showing) LockScreen.releaseEngine()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // نقطة شفافة صغيرة (١×١) فوق التطبيقات: أندرويد ١٥ وفوق يسمح يفتح الشاشة
    // من الخلفية بس إذا التطبيق عنده نافذة ظاهرة فوق التطبيقات (بإذن المستخدم).
    // ما تنشاف ولا تنلمس.
    private var dot: View? = null

    private fun addDot() {
        if (dot != null || !LockScreen.canOverlay(this)) return
        try {
            val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val p = WindowManager.LayoutParams(
                1, 1,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT
            )
            p.x = 0
            p.y = 0
            val v = View(this)
            wm.addView(v, p)
            dot = v
        } catch (ignored: Exception) {
        }
    }

    private fun removeDot() {
        val v = dot ?: return
        try {
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(v)
        } catch (ignored: Exception) {
        }
        dot = null
    }

    override fun onCreate() {
        instance = this
        super.onCreate()
        val n = LockScreen.notification(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(LockScreen.NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(LockScreen.NOTIF_ID, n)
        }
        val f = IntentFilter(Intent.ACTION_SCREEN_OFF)
        f.addAction(Intent.ACTION_USER_PRESENT)
        f.addAction(Intent.ACTION_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screen, f, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(screen, f)
        }
        addDot()
        refresh()
        main.postDelayed(warmTask, 2000)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!LockScreen.isOn(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        addDot()
        refresh()
        return START_STICKY
    }

    /** يحدّث الإشعار، ويرجع يحدّثه وقت الصلاة القادمة */
    private fun refresh() {
        main.removeCallbacks(tick)
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(LockScreen.NOTIF_ID, LockScreen.notification(this))
        } catch (ignored: Exception) {
        }
        val at = LockScreen.nextAt(this)
        val delay = if (at != null) (at - System.currentTimeMillis() + 2000).coerceIn(5_000L, 6 * 3600_000L)
        else 15 * 60_000L
        main.postDelayed(tick, delay)
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        main.removeCallbacks(tick)
        main.removeCallbacks(warmTask)
        LockScreen.cancelCheck(this)
        removeDot()
        try {
            unregisterReceiver(screen)
        } catch (ignored: Exception) {
        }
        LockScreen.releaseEngine()
        super.onDestroy()
    }
}

/** الشاشة نفسها: تطلع فوق القفل، والقفل يبقى مثل ما هو تحتها */
class LockActivity : FlutterActivity() {
    companion object {
        /** الشاشة ظاهرة هسه (حتى ما ينشال محرّكها وهي قدّامه) */
        @Volatile
        var showing = false

        /** إذا الشاشة ما رسمت خلال هالمدة بعد اشتغال الشاشة: تتسكّر ويبين القفل العادي */
        const val FIRST_FRAME_MS = 2000L

        /** الشاشة المفتوحة هسه (حتى الخدمة تبلغها وقت ترجع الشاشة) */
        @Volatile
        var current: LockActivity? = null

        /** بعد رجوع الشاشة والتلفون مو مقفول: نعيد الفحص بعد هالمدد قبل ما نتسكّر */
        val RECHECK_MS = longArrayOf(150L, 300L)
    }

    /** مفتوحة ومخفية (شفافة وما تنلمس)، تنتظر رجوع الشاشة حتى نعرف مقفول لو لا */
    var hidden = false
        private set
    private var rechecks = 0
    private val recheck = Runnable { decide() }

    private fun hide() {
        hidden = true
        try {
            val lp = window.attributes
            lp.alpha = 0f
            window.attributes = lp
            window.addFlags(WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE)
        } catch (ignored: Throwable) {
        }
    }

    private fun reveal() {
        if (!hidden) return
        hidden = false
        handler.removeCallbacks(recheck)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) setTranslucent(false)
            val lp = window.attributes
            lp.alpha = 1f
            window.attributes = lp
            window.clearFlags(WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE)
        } catch (ignored: Throwable) {
        }
        startWatchdog()
        try {
            MethodChannel(LockScreen.engine(this).dartExecutor.binaryMessenger, "aljoodi/lock_screen")
                .invokeMethod("refresh", null)
        } catch (ignored: Exception) {
        }
    }

    /** الشاشة رجعت: مقفول = تبين، مو مقفول = تتسكّر (بعد فحصين قصار) */
    fun decide() {
        if (!hidden || isFinishing) return
        if (!LockScreen.interactive(this)) return
        if (LockScreen.locked(this)) {
            reveal()
            return
        }
        if (rechecks < RECHECK_MS.size) {
            handler.removeCallbacks(recheck)
            handler.postDelayed(recheck, RECHECK_MS[rechecks++])
        } else {
            finish()
        }
    }

    /** فتح القفل والشاشة بعدها مخفية: تتسكّر */
    fun closeIfHidden() {
        if (hidden && !isFinishing) finish()
    }

    private val handler = Handler(Looper.getMainLooper())
    private var drawn = false

    private val watchdog = Runnable {
        val shown = drawn || try {
            flutterEngine?.renderer?.isDisplayingFlutterUi == true
        } catch (ignored: Throwable) {
            true
        }
        if (!shown && !isFinishing) finish()
    }

    /** نبدي العدّ بس والشاشة شغّالة (وهي منطفية ما ترسم أصلاً) */
    private fun startWatchdog() {
        if (drawn || hidden) return
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        if (pm != null && !pm.isInteractive) return
        handler.removeCallbacks(watchdog)
        handler.postDelayed(watchdog, FIRST_FRAME_MS)
    }

    override fun onFlutterUiDisplayed() {
        super.onFlutterUiDisplayed()
        drawn = true
        handler.removeCallbacks(watchdog)
        LockScreen.markShown(this)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) startWatchdog()
    }

    override fun onStart() {
        super.onStart()
        showing = true
    }

    override fun onStop() {
        showing = false
        super.onStop()
    }

    override fun onDestroy() {
        handler.removeCallbacks(watchdog)
        handler.removeCallbacks(recheck)
        if (current === this) current = null
        showing = false
        super.onDestroy()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
        }
        super.onCreate(savedInstanceState)
        // حارس ثاني: الشاشة شغّالة والتلفون مو مقفول = المستخدم بتطبيقه.
        // نتسكّر قبل ما تنرسم النافذة، فما يشوف أي رمشة.
        if (LockScreen.interactive(this) && !LockScreen.locked(this)) {
            finish()
            return
        }
        current = this
        // (1.17.4 جانت تبدي مخفية بأندرويد ١١+، وهاي اللي منعتها تبين فوق القفل)
        if (LockScreen.hiddenStart() && !LockScreen.locked(this)) hide()
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine = LockScreen.engine(context)

    /** الرسم داخل نافذة الشاشة نفسها، حتى وهي مخفية ما يبين منها شي */
    override fun getRenderMode(): RenderMode =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) RenderMode.texture else super.getRenderMode()

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aljoodi/lock_screen")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "close" -> {
                        result.success(true)
                        finish()
                    }
                    "openApp" -> {
                        result.success(true)
                        openApp()
                    }
                    else -> result.notImplemented()
                }
            }
        // مربع الاستماع (أحمد ٢٥ ك١): تشغيل وإيقاف وسابق وتالي للتلاوة من
        // فوق القفل. الأوامر تروح لمشغّل التطبيق نفسه (محرّكه الرئيسي)، وإذا
        // التطبيق مسكّر نرجّع null والمربع يطلع زر «افتح الاستماع».
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aljoodi/lock_media")
            .setMethodCallHandler { call, result ->
                val main = MainActivity.mainEngine
                if (main == null) {
                    result.success(null)
                } else {
                    try {
                        MethodChannel(main.dartExecutor.binaryMessenger, "aljoodi/media")
                            .invokeMethod(call.method, call.arguments, object : MethodChannel.Result {
                                override fun success(value: Any?) = result.success(value)
                                override fun error(code: String, message: String?, details: Any?) =
                                    result.success(null)
                                override fun notImplemented() = result.success(null)
                            })
                    } catch (e: Throwable) {
                        result.success(null)
                    }
                }
            }
        // صوت وهزّة المسبحة: نفس قناة الشاشة الرئيسية (بس هذول الثنين)،
        // حتى طقّة الخرزة والهزّة تشتغل فوق القفل مثل داخل التطبيق
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aljoodi/system")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "feel" -> result.success(
                            Feel.vibrate(this, call.argument<String>("level") ?: "light")
                        )
                        "beadClick" -> result.success(
                            Feel.click(
                                this,
                                call.argument<String>("kind") ?: "wood",
                                (call.argument<Double>("vol") ?: 0.7).toFloat(),
                            )
                        )
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("feel", e.message, null)
                }
            }
    }

    /**
     * ٢٥ ك١ (أحمد): الشاشة طلعت فوك فيسبوك وهو يستخدم التلفون، كل ٣-٤ دقايق.
     * السبب: الشاشة تنطفي وحدها (مهلة الشاشة) وإحنا نفتح «شاشة الجودي» وقت
     * انطفاء الشاشة، بس التلفون ما يقفل إلا بعد مدة (أو بالقفل الذكي)، فمن يدك
     * الشاشة ترجع بدون قفل وشاشتنا فوك تطبيقه. هسه: إذا التلفون مو مقفول فعلاً
     * وقت ما تبين، تتسكّر بنفسها وما يشوفها.
     */
    private fun closeIfUnlocked(): Boolean {
        // والشاشة بعدها منطفية: ننتظر لحد ما تشتغل (القفل ممكن يجي بعد شوية)
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        if (pm != null && !pm.isInteractive) return false
        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (km != null && !km.isKeyguardLocked) {
            finish()
            return true
        }
        return false
    }

    override fun onResume() {
        super.onResume()
        if (hidden) {
            decide()
            if (hidden || isFinishing) return
        }
        if (closeIfUnlocked()) return
        startWatchdog()
        // آخر الإعدادات والعدّاد من التطبيق
        try {
            MethodChannel(LockScreen.engine(this).dartExecutor.binaryMessenger, "aljoodi/lock_screen")
                .invokeMethod("refresh", null)
        } catch (ignored: Exception) {
        }
    }

    private fun openApp() {
        val launch = packageManager.getLaunchIntentForPackage(packageName)
            ?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (km != null && km.isKeyguardLocked && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            km.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() {
                    launch?.let { startActivity(it) }
                    finish()
                }
            })
        } else {
            launch?.let { startActivity(it) }
            finish()
        }
    }
}

/** بعد إعادة تشغيل الموبايل أو تحديث التطبيق: ترجع الخدمة إذا كانت مشغّلة */
class LockScreenReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (LockScreen.isOn(context) && LockScreen.canOverlay(context)) LockScreen.start(context)
    }
}

/** فحص القفل بعد انطفاء الشاشة (منبّه النظام، يشتغل حتى بهواتف HONOR) */
class LockCheckReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val attempt = intent.getIntExtra(LockScreen.EXTRA_TRY, 0)
        val s = LockScreenService.instance ?: return
        s.showFromCheck(context, attempt)
    }
}
