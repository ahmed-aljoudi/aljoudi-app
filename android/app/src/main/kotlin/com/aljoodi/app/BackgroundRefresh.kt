package com.aljoodi.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import com.dexterous.flutterlocalnotifications.FlutterLocalNotificationsPlugin
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin

/**
 * تعبئة جدول الأذان والتذكيرات بالخلفية، حتى لو المستخدم ما فتح التطبيق أيام.
 * يشتغل: كل يوم تقريباً (منبّه خفيف)، بعد إعادة تشغيل الموبايل، بعد تحديث التطبيق،
 * ولما يتغيّر وقت الجهاز أو منطقته الزمنية.
 * يشغّل دالة دارت صغيرة (backgroundReschedule) بدون واجهة، تجدول وتسكّر.
 */
object BackgroundRefresh {
    const val ACTION_REFRESH = "com.aljoodi.app.REFRESH"
    private const val EVERY_MS = 20L * 60 * 60 * 1000 // كل ٢٠ ساعة تقريباً
    private const val TIMEOUT_MS = 40_000L
    @Volatile private var running = false

    /** المنبّه الجاي للتعبئة (منبّه واحد يتجدّد كل مرة) */
    fun scheduleNext(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(ctx, RefreshReceiver::class.java).setAction(ACTION_REFRESH)
        val pi = PendingIntent.getBroadcast(
            ctx, 7302, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        am.cancel(pi)
        val at = System.currentTimeMillis() + EVERY_MS
        try {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (e: Exception) {
            try { am.set(AlarmManager.RTC_WAKEUP, at, pi) } catch (ignored: Exception) {}
        }
    }

    fun run(ctx: Context, done: () -> Unit) {
        if (running) { done(); return }
        running = true
        val app = ctx.applicationContext
        val main = Handler(Looper.getMainLooper())
        main.post {
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(app)
                loader.ensureInitializationCompleteAsync(app, null, main) {
                    var engine: FlutterEngine? = null
                    var finished = false
                    val finish: () -> Unit = {
                        if (!finished) {
                            finished = true
                            try { engine?.destroy() } catch (ignored: Exception) {}
                            running = false
                            done()
                        }
                    }
                    try {
                        // نسجّل بس الإضافات اللي يحتاجها الجدول (بدون مشغّل الصوت وغيره)
                        val e = FlutterEngine(app, null, false)
                        engine = e
                        e.plugins.add(SharedPreferencesPlugin())
                        e.plugins.add(FlutterLocalNotificationsPlugin())
                        MethodChannel(e.dartExecutor.binaryMessenger, "aljoodi/system")
                            .setMethodCallHandler { call, result ->
                                try {
                                    when (call.method) {
                                        "setAdhanAlarms" -> {
                                            val list = call.argument<List<Map<String, Any?>>>("alarms") ?: emptyList()
                                            AdhanAlarms.save(app, org.json.JSONArray(list.map { org.json.JSONObject(it) }).toString())
                                            result.success(true)
                                        }
                                        "setSilentWindows" -> {
                                            val list = (call.argument<List<Any>>("windows") ?: emptyList())
                                                .map { (it as Number).toLong() }
                                            SilentScheduler.save(app, list, call.argument<String>("mode") ?: "vibrate")
                                            result.success(true)
                                        }
                                        "lockDials" -> {
                                            @Suppress("UNCHECKED_CAST")
                                            val specs = (call.argument<List<Map<String, Any?>>>("specs") ?: emptyList())
                                            val names = call.argument<List<String>>("names") ?: emptyList()
                                            if (specs.isEmpty()) {
                                                LockDial.clear(app)
                                                result.success(emptyList<String>())
                                            } else {
                                                result.success(
                                                    LockDial.render(
                                                        app, specs, names,
                                                        call.argument<String>("theme"),
                                                        call.argument<String>("size"),
                                                        call.argument<String>("clock"),
                                                        call.argument<String>("marker"),
                                                    )
                                                )
                                            }
                                        }
                                        "updateWidget" -> {
                                            PrayerWidget.save(app, call.argument<String>("data") ?: "")
                                            result.success(true)
                                        }
                                        "scheduleRefresh" -> {
                                            scheduleNext(app)
                                            result.success(true)
                                        }
                                        else -> result.notImplemented()
                                    }
                                } catch (ex: Exception) {
                                    result.error("bg", ex.message, null)
                                }
                            }
                        MethodChannel(e.dartExecutor.binaryMessenger, "aljoodi/background")
                            .setMethodCallHandler { _, result ->
                                result.success(null)
                                main.post { finish() }
                            }
                        main.postDelayed({ finish() }, TIMEOUT_MS)
                        e.dartExecutor.executeDartEntrypoint(
                            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "backgroundReschedule")
                        )
                    } catch (ex: Exception) {
                        finish()
                    }
                }
            } catch (ex: Exception) {
                running = false
                done()
            }
        }
    }
}

class RefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // نضمن المنبّه الجاي أول شي، حتى لو فشلت هالمرة
        BackgroundRefresh.scheduleNext(context)
        // «شاشة الجودي»: إذا التلفون سكّر خدمتها، ترجع هنا
        try {
            LockScreen.ensureRunning(context)
        } catch (ignored: Throwable) {
        }
        val pending = goAsync()
        BackgroundRefresh.run(context) {
            try { pending.finish() } catch (ignored: Exception) {}
        }
    }
}
