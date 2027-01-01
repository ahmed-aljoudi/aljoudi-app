package com.aljoodi.app

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity حتى تشتغل التلاوة بالخلفية وتظهر أزرار التحكم بالإشعار
class MainActivity : AudioServiceActivity() {

    // اختيار صوت أذان من ملفات الموبايل: ننتظر النتيجة بـ onActivityResult
    private var pendingAdhan: MethodChannel.Result? = null
    private var pendingFade = false
    private val adhanRequest = 7401

    // إذن "الأجهزة القريبة" لتذكير دعاء الركوب بالسيارة
    private var pendingCar: MethodChannel.Result? = null
    private val carRequest = 7402

    // أسماء الأيقونات (لازم تطابق activity-alias بـ AndroidManifest.xml)
    private val icons = listOf("default", "jabal", "name", "mushaf", "qubba", "classic")

    companion object {
        /** محرّك التطبيق الرئيسي (اللي بيه مشغّل التلاوة)، حتى شاشة القفل تتحكم بيه */
        @Volatile
        var mainEngine: FlutterEngine? = null
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (mainEngine === flutterEngine) mainEngine = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        mainEngine = flutterEngine
        systemChannel(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aljoodi/lock_screen")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "canOverlay" -> result.success(LockScreen.canOverlay(this))
                        "openOverlaySettings" -> {
                            LockScreen.openOverlaySettings(this)
                            result.success(true)
                        }
                        "start" -> {
                            LockScreen.start(this)
                            result.success(true)
                        }
                        "stop" -> {
                            LockScreen.stop(this)
                            result.success(true)
                        }
                        // ٢٨ ك١: هل الخدمة شغّالة فعلاً، ووقت آخر ظهور للشاشة
                        "status" -> result.success(
                            mapOf(
                                "running" to (LockScreenService.instance != null),
                                "lastShown" to getSharedPreferences(
                                    "FlutterSharedPreferences", MODE_PRIVATE
                                ).getLong("flutter.lockScreenLastShown", 0L),
                            )
                        )
                        else -> result.notImplemented()
                    }
                } catch (e: Throwable) {
                    try {
                        result.error("lock_screen", e.message, null)
                    } catch (ignored: Throwable) {
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aljoodi/app_icon")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "get" -> result.success(currentIcon())
                        "set" -> {
                            val name = call.argument<String>("name") ?: "default"
                            if (!icons.contains(name)) {
                                result.success(false)
                            } else {
                                setIcon(name)
                                result.success(true)
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("icon", e.message, null)
                }
            }
    }

    // معلومات بسيطة عن الجهاز وفتح إعدادات البطارية (لدليل "الأذان ما يتأخر")
    private fun systemChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aljoodi/system")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "manufacturer" -> result.success(Build.MANUFACTURER ?: "")
                        "batteryUnrestricted" -> {
                            val pm = getSystemService(POWER_SERVICE) as PowerManager
                            result.success(pm.isIgnoringBatteryOptimizations(packageName))
                        }
                        "openBatterySettings" -> result.success(
                            tryStart(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) ||
                                tryStart(appDetails())
                        )
                        "openAutostart" -> result.success(openAutostart() || tryStart(appDetails()))
                        "setSilentWindows" -> {
                            val list = (call.argument<List<Any>>("windows") ?: emptyList())
                                .map { (it as Number).toLong() }
                            SilentScheduler.save(this, list, call.argument<String>("mode") ?: "vibrate")
                            result.success(true)
                        }
                        "lockDials" -> {
                            @Suppress("UNCHECKED_CAST")
                            val specs = (call.argument<List<Map<String, Any?>>>("specs") ?: emptyList())
                            val names = call.argument<List<String>>("names") ?: emptyList()
                            val theme = call.argument<String>("theme")
                            val size = call.argument<String>("size")
                            Thread {
                                val paths = try {
                                    if (specs.isEmpty()) {
                                        LockDial.clear(applicationContext)
                                        emptyList()
                                    } else {
                                        LockDial.render(
                                            applicationContext, specs, names, theme, size,
                                            call.argument<String>("clock"), call.argument<String>("marker"),
                                        )
                                    }
                                } catch (e: Exception) {
                                    emptyList<String>()
                                }
                                runOnUiThread { result.success(paths) }
                            }.start()
                        }
                        "updateWidget" -> {
                            PrayerWidget.save(this, call.argument<String>("data") ?: "")
                            result.success(true)
                        }
                        "pinWidget" -> result.success(PrayerWidget.requestPin(this))
                        "pinClock" -> result.success(PrayerClockWidget.requestPin(this))
                        "homeBoxes" -> {
                            val m = android.appwidget.AppWidgetManager.getInstance(this)
                            result.success(
                                mapOf(
                                    "times" to m.getAppWidgetIds(ComponentName(this, PrayerWidget::class.java)).size,
                                    "clock" to m.getAppWidgetIds(ComponentName(this, PrayerClockWidget::class.java)).size,
                                )
                            )
                        }
                        "scheduleRefresh" -> {
                            BackgroundRefresh.scheduleNext(this)
                            result.success(true)
                        }
                        "importAdhan" -> startAdhanImport(call.argument<Boolean>("fade") ?: false, result)
                        "importAdhanFile" -> importAdhanFile(
                            call.argument<String>("path") ?: "",
                            call.argument<String>("name") ?: "adhan",
                            call.argument<Boolean>("fade") ?: false,
                            result
                        )
                        "makeTakbeer" -> makeTakbeer(result)
                        // «اسمعه»: نشغّل الصوت بنفس مشغّل الأذان (مو بالإشعار)،
                        // حتى اللي يسمعه هو نفسه اللي يطلع وقت الصلاة
                        "previewSound" -> result.success(
                            SoundPreview.toggle(
                                this,
                                call.argument<String>("uri") ?: "",
                                call.argument<String>("file") ?: "",
                                call.argument<Boolean>("loud") ?: false,
                                call.argument<Boolean>("fade") ?: false,
                            )
                        )
                        "previewPlaying" -> result.success(SoundPreview.playing())
                        "stopPreview" -> {
                            SoundPreview.stop()
                            result.success(true)
                        }
                        "deleteSound" -> {
                            AdhanImporter.delete(this, call.argument<String>("uri") ?: "")
                            result.success(true)
                        }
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
                        "tasbeehLock" -> {
                            if (TasbeehLock.isOn(this)) TasbeehLock.show(this) else TasbeehLock.cancel(this)
                            result.success(true)
                        }
                        "carAllowed" -> result.success(CarDua.allowed(this))
                        "carPaired" -> result.success(CarDua.paired(this))
                        "carRequest" -> requestCarPermission(result)
                        "carTest" -> result.success(CarDua.preview(this))
                        // هل صوت الأذان المحفوظ داخل التطبيق موجود فعلاً بـ res/raw؟
                        "hasRaw" -> result.success(
                            hasRawSound(call.argument<String>("name") ?: "")
                        )
                        "dndAccess" -> result.success(SilentScheduler.dndAccess(this))
                        "exactAlarms" -> result.success(AdhanAlarms.canExact(this))
                        "onWifi" -> result.success(onWifi())
                        "setAdhanAlarms" -> {
                            val list = call.argument<List<Map<String, Any?>>>("alarms") ?: emptyList()
                            AdhanAlarms.save(this, org.json.JSONArray(list.map { org.json.JSONObject(it) }).toString())
                            result.success(true)
                        }
                        "openDndSettings" -> result.success(
                            tryStart(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)) ||
                                tryStart(appDetails())
                        )
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("system", e.message, null)
                }
            }
    }

    private fun requestCarPermission(result: MethodChannel.Result) {
        if (CarDua.allowed(this) || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            result.success(CarDua.allowed(this))
            return
        }
        pendingCar?.success(false)
        pendingCar = result
        requestPermissions(arrayOf(android.Manifest.permission.BLUETOOTH_CONNECT), carRequest)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != carRequest) return
        val r = pendingCar ?: return
        pendingCar = null
        r.success(CarDua.allowed(this))
    }

    @Suppress("DiscouragedApi")
    private fun hasRawSound(name: String): Boolean =
        name.isNotEmpty() && resources.getIdentifier(name, "raw", packageName) != 0

    // «الله أكبر الله أكبر» بس، مقصوصة من الأذان الهادئ اللي داخل التطبيق
    private fun makeTakbeer(r: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            r.error("old_android", "needs Android 10", null)
            return
        }
        Thread {
            try {
                val uri = AdhanImporter.makeTakbeer(applicationContext, "adhan_builtin")
                runOnUiThread {
                    if (uri == null) r.error("missing", "no built-in adhan", null)
                    else r.success(uri)
                }
            } catch (e: Exception) {
                runOnUiThread { r.error("failed", e.message, null) }
            }
        }.start()
    }

    // أذان نزّلناه داخل التطبيق: نجهّزه مثل ملف المستخدم (بداية هادئة إذا اختار)
    private fun importAdhanFile(path: String, name: String, fade: Boolean, r: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            r.error("old_android", "needs Android 10", null)
            return
        }
        Thread {
            try {
                val src = Uri.fromFile(java.io.File(path))
                val (uri, n) = AdhanImporter.importFile(applicationContext, src, fade, name)
                runOnUiThread { r.success(mapOf("uri" to uri, "name" to n)) }
            } catch (e: Exception) {
                runOnUiThread { r.error("failed", e.message, null) }
            }
        }.start()
    }

    // يفتح اختيار ملف صوت، والنتيجة ترجع بـ onActivityResult
    private fun startAdhanImport(fade: Boolean, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error("old_android", "needs Android 10", null)
            return
        }
        pendingAdhan?.success(null)
        pendingAdhan = result
        pendingFade = fade
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("audio/*")
            // يكدر يختار أكثر من ملف مرة وحدة
            .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        try {
            startActivityForResult(intent, adhanRequest)
        } catch (e: Exception) {
            pendingAdhan = null
            result.error("failed", e.message, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != adhanRequest) return
        val r = pendingAdhan ?: return
        pendingAdhan = null
        // ملف واحد يرجع بـ data، وأكثر من ملف يرجعون بـ clipData
        val picked = mutableListOf<Uri>()
        val clip = data?.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let { picked.add(it) }
        } else {
            data?.data?.let { picked.add(it) }
        }
        if (resultCode != android.app.Activity.RESULT_OK || picked.isEmpty()) {
            r.success(null)
            return
        }
        val fade = pendingFade
        Thread {
            val items = mutableListOf<Map<String, Any>>()
            var failed = 0
            for (src in picked) {
                try {
                    val low = AdhanImporter.isLowQuality(applicationContext, src)
                    val tags = AdhanImporter.tags(applicationContext, src)
                    val (uri, name) = AdhanImporter.importFile(applicationContext, src, fade)
                    items.add(
                        mapOf(
                            "uri" to uri, "name" to name, "low" to low,
                            "title" to (tags["title"] ?: ""), "artist" to (tags["artist"] ?: "")
                        )
                    )
                } catch (e: Exception) {
                    failed++
                }
            }
            runOnUiThread {
                if (items.isEmpty()) r.error("failed", "no file imported", null)
                else r.success(mapOf("items" to items, "failed" to failed))
            }
        }.start()
    }

    private fun appDetails() = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.parse("package:$packageName")
    )

    private fun tryStart(intent: Intent): Boolean = try {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        true
    } catch (e: Exception) {
        false
    }

    // صفحة "التشغيل التلقائي" بأجهزة شاومي وهواوي وأوبو وفيفو (إذا موجودة)
    private fun openAutostart(): Boolean {
        val targets = listOf(
            "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.optimize.process.ProtectActivity",
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.optimize.process.ProtectActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
            "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
            "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"
        )
        for ((pkg, cls) in targets) {
            if (tryStart(Intent().setComponent(ComponentName(pkg, cls)))) return true
        }
        return false
    }

    private fun alias(name: String) = ComponentName(packageName, "com.aljoodi.app.Icon_$name")

    private fun currentIcon(): String {
        for (n in icons) {
            if (n == "default") continue
            if (packageManager.getComponentEnabledSetting(alias(n)) ==
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            ) return n
        }
        return "default"
    }

    // نشغّل الأيقونة الجديدة أول، بعدين نطفي الباقي، حتى ما يختفي التطبيق من الشاشة
    private fun setIcon(name: String) {
        val pm = packageManager
        pm.setComponentEnabledSetting(
            alias(name),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
        for (n in icons) {
            if (n == name) continue
            pm.setComponentEnabledSetting(
                alias(n),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP
            )
        }
    }

    /// الموبايل على واي فاي (أو شبكة بلا حساب بيانات)
    private fun onWifi(): Boolean = try {
        val cm = getSystemService(android.content.Context.CONNECTIVITY_SERVICE) as android.net.ConnectivityManager
        val caps = cm.getNetworkCapabilities(cm.activeNetwork)
        caps != null &&
            (caps.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI) ||
                caps.hasCapability(android.net.NetworkCapabilities.NET_CAPABILITY_NOT_METERED))
    } catch (e: Exception) {
        false
    }
}
