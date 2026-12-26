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

    /** «شاشة الجودي» مؤجلة بهاي النسخة (مثل AppConfig.lockScreenFeature بالدارت) */
    const val FEATURE = false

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

    fun inCall(ctx: Context): Boolean {
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return false
        return am.mode == AudioManager.MODE_IN_CALL || am.mode == AudioManager.MODE_IN_COMMUNICATION ||
            am.mode == AudioManager.MODE_RINGTONE
    }
}

class LockScreenService : Service() {
    companion object {
        /** أطول مدة ننتظر بيها القفل بعد انطفاء الشاشة */
        private const val WAIT_MAX = 15_000L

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
     * ٢٦ ك١ (أحمد، 1.14.6): «تلفوني يعلك بقفل الشاشة» و«ماتطلع مع العلم
     * مشغلها»، و«قبل اخر تحديث كان يعمل جيد». السبب بتصليح 1.14.5: بعد
     * انطفاء الشاشة كنا ننتظر القفل بعدّاد عادي (Handler)، والتلفون من ينام
     * يوقف هذا العدّاد، فما نفتح شي والشاشة منطفية، ونلحك نفتحها وقت ما
     * يشغّل الشاشة (SCREEN_ON) بنص حركة القفل: هذا التعليق، وأحياناً النظام
     * يرفض الفتح بهاللحظة فما تطلع أبد.
     * هسه: نفتحها دائماً والشاشة بعدها منطفية (مثل 1.14.4 اللي كان زين):
     * - إذا التلفون مقفول فعلاً وقت الانطفاء: نفتحها فوراً.
     * - إذا بعده ما قفل (مهلة الشاشة): ننتظر القفل لحد ١٥ ثانية ونخلي
     *   المعالج صاحي بقفل تشغيل قصير، وبعدها نفتحها على كل حال (إذا رجّع
     *   الشاشة والتلفون مو مقفول تتسكّر وحدها بـ closeIfUnlocked).
     * - وقت تشغيل الشاشة ما نفتح أي شي أبداً.
     */
    private var waitSince = 0L
    private var waiting = false
    private var wake: PowerManager.WakeLock? = null

    private fun holdWake() {
        try {
            if (wake == null) {
                val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
                wake = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "aljoodi:lockwait").apply {
                    setReferenceCounted(false)
                }
            }
            wake?.acquire(WAIT_MAX + 2_000L)
        } catch (ignored: Throwable) {
        }
    }

    private fun dropWake() {
        try {
            if (wake?.isHeld == true) wake?.release()
        } catch (ignored: Throwable) {
        }
    }

    private fun stopWaiting() {
        waiting = false
        main.removeCallbacks(waitLock)
        dropWake()
    }

    private val waitLock = object : Runnable {
        override fun run() {
            if (!waiting) return
            val ctx = this@LockScreenService
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
            // الشاشة رجعت تشتغل: يستخدم التلفون، ما نفتح شي
            if (pm != null && pm.isInteractive) {
                stopWaiting()
                return
            }
            val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            val gone = SystemClock.elapsedRealtime() - waitSince
            if (km == null || km.isKeyguardLocked || gone >= WAIT_MAX) {
                stopWaiting()
                showLock(ctx)
                return
            }
            main.postDelayed(this, 300L)
        }
    }

    private fun showLock(ctx: Context) {
        if (!LockScreen.isOn(ctx) || !LockScreen.canOverlay(ctx) || LockScreen.inCall(ctx)) return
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

    private val screen = object : BroadcastReceiver() {
        override fun onReceive(ctx: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    stopWaiting()
                    if (!LockScreen.isOn(ctx) || !LockScreen.canOverlay(ctx) || LockScreen.inCall(ctx)) return
                    // المحرّك يتجهّز هسه والشاشة منطفية، مو وقت ما يشغّلها
                    try {
                        LockScreen.engine(ctx)
                    } catch (ignored: Throwable) {
                    }
                    val km = ctx.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                    if (km == null || km.isKeyguardLocked) {
                        showLock(ctx)
                        return
                    }
                    waitSince = SystemClock.elapsedRealtime()
                    waiting = true
                    holdWake()
                    main.postDelayed(waitLock, 300L)
                }
                // تشغيل الشاشة: نوقف الانتظار بس، وما نفتح أي شي بهاللحظة
                Intent.ACTION_SCREEN_ON -> stopWaiting()
            }
        }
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
        val f = IntentFilter(Intent.ACTION_SCREEN_OFF).apply {
            addAction(Intent.ACTION_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screen, f, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(screen, f)
        }
        addDot()
        refresh()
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
        stopWaiting()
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
    override fun onCreate(savedInstanceState: Bundle?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
        }
        super.onCreate(savedInstanceState)
    }

    override fun provideFlutterEngine(context: Context): FlutterEngine = LockScreen.engine(context)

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
        if (closeIfUnlocked()) return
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
