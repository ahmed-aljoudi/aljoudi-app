@file:Suppress("unused", "UNUSED_PARAMETER")
package android.content
object Sim { var on = true; var locked = false; var interactive = true; var inCall = false
    val launches = mutableListOf<String>(); val alarms = mutableListOf<Long>(); var cancels = 0
    val receivers = mutableListOf<BroadcastReceiver>(); var finished = 0
    var opaque = 0; var alpha = 1f; var notTouchable = false
    val posted = mutableListOf<Pair<Runnable, Long>>()
    /** يشغّل المؤجّلات القصيرة (أقل من ثانية) مثل إعادة الفحص، مو الحارس ولا التجهيز */
    fun runShort() { while (true) { val p = posted.firstOrNull { it.second < 1000 } ?: break; posted.remove(p); p.first.run() } }
    fun reset() { on = true; locked = false; interactive = true; inCall = false; launches.clear(); alarms.clear(); cancels = 0; receivers.clear(); finished = 0
        opaque = 0; alpha = 1f; notTouchable = false; posted.clear(); android.os.Build.VERSION.SDK_INT = 34 } }
open class Context {
    companion object {
        const val MODE_PRIVATE = 0; const val NOTIFICATION_SERVICE = "n"; const val AUDIO_SERVICE = "a"
        const val KEYGUARD_SERVICE = "k"; const val POWER_SERVICE = "p"; const val WINDOW_SERVICE = "w"
        const val ALARM_SERVICE = "al"; const val RECEIVER_NOT_EXPORTED = 4
    }
    open val applicationContext: Context get() = this
    open val packageName: String get() = ""
    open val packageManager: android.content.pm.PackageManager get() = android.content.pm.PackageManager()
    open fun getSharedPreferences(n: String, m: Int): SharedPreferences = object : SharedPreferences {
        override fun getBoolean(k: String, d: Boolean) = if (k == "flutter.lockScreenOn") Sim.on else d
        override fun getString(k: String, d: String?) = d
        override fun edit() = object : SharedPreferences.Editor { override fun putLong(k: String, v: Long) = this; override fun apply() {} } }
    open fun startForegroundService(i: Intent): Any? = null
    open fun startService(i: Intent): Any? = null
    open fun stopService(i: Intent): Boolean = true
    open fun startActivity(i: Intent) { Sim.launches.add(i.target ?: "?") }
    open fun getSystemService(n: String): Any? = when (n) {
        KEYGUARD_SERVICE -> android.app.KeyguardManager(); POWER_SERVICE -> android.os.PowerManager()
        AUDIO_SERVICE -> android.media.AudioManager(); ALARM_SERVICE -> android.app.AlarmManager()
        NOTIFICATION_SERVICE -> android.app.NotificationManager()
        WINDOW_SERVICE -> object : android.view.WindowManager { override fun addView(v: android.view.View, p: android.view.WindowManager.LayoutParams) {}; override fun removeView(v: android.view.View) {} }
        else -> null }
    open fun getString(id: Int): String = ""
    open fun registerReceiver(r: BroadcastReceiver, f: IntentFilter): Intent? { Sim.receivers.add(r); return null }
    open fun registerReceiver(r: BroadcastReceiver, f: IntentFilter, flags: Int): Intent? { Sim.receivers.add(r); return null }
    open fun unregisterReceiver(r: BroadcastReceiver) {}
}
interface SharedPreferences {
    fun getBoolean(k: String, d: Boolean): Boolean
    fun getString(k: String, d: String?): String?
    fun edit(): Editor
    interface Editor { fun putLong(k: String, v: Long): Editor; fun apply() }
}
abstract class BroadcastReceiver { abstract fun onReceive(context: Context, intent: Intent) }
open class Intent {
    var target: String? = null; private var act: String? = null; private val extras = HashMap<String, Int>()
    constructor(a: String) { act = a }; constructor(a: String, u: android.net.Uri) { act = a }; constructor(c: Context, k: Class<*>) { target = k.simpleName }
    companion object {
        const val FLAG_ACTIVITY_NEW_TASK = 1; const val FLAG_ACTIVITY_NO_ANIMATION = 2
        const val FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS = 4; const val ACTION_SCREEN_OFF = "off"
        const val ACTION_SCREEN_ON = "on"; const val ACTION_USER_PRESENT = "up"
    }
    open val action: String? get() = act
    fun addFlags(f: Int): Intent = this
    fun putExtra(k: String, v: Int): Intent { extras[k] = v; return this }
    fun getIntExtra(k: String, d: Int): Int = extras[k] ?: d
}
open class IntentFilter(a: String) { fun addAction(a: String) {} }
interface ComponentCallbacks2 { companion object { const val TRIM_MEMORY_RUNNING_CRITICAL = 15; const val TRIM_MEMORY_MODERATE = 60 } }
