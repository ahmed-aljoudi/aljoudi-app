@file:Suppress("unused", "UNUSED_PARAMETER")
package android.app
import android.content.*
open class KeyguardManager {
    open val isKeyguardLocked: Boolean get() = Sim.locked
    fun requestDismissKeyguard(a: Activity, cb: KeyguardDismissCallback?) {}
    abstract class KeyguardDismissCallback { open fun onDismissSucceeded() {} }
}
open class Activity : Context() { private var fin = false
    open fun finish() { if (!fin) { fin = true; Sim.finished++ } }; open val isFinishing: Boolean get() = fin
    private val w = android.view.Window()
    open val window: android.view.Window get() = w; open fun setShowWhenLocked(b: Boolean) {}
    fun setTranslucent(b: Boolean): Boolean { if (!b) Sim.opaque++; return true } }
class Notification {
    companion object { const val VISIBILITY_PUBLIC = 1; const val CATEGORY_STATUS = "s" }
    class Builder { constructor(c: Context, ch: String); constructor(c: Context)
        fun setSmallIcon(i: Int) = this; fun setOngoing(b: Boolean) = this; fun setOnlyAlertOnce(b: Boolean) = this
        fun setShowWhen(b: Boolean) = this; fun setVisibility(v: Int) = this; fun setCategory(c: String) = this
        fun setContentIntent(p: PendingIntent) = this; fun setCustomContentView(r: android.widget.RemoteViews) = this
        fun setCustomBigContentView(r: android.widget.RemoteViews) = this; fun setStyle(s: Any) = this
        fun setContentTitle(t: String) = this; fun build(): Notification = Notification() }
    class DecoratedCustomViewStyle
}
class NotificationChannel(id: String, n: String, imp: Int) { fun setShowBadge(b: Boolean) {}; var lockscreenVisibility = 0
    fun setSound(a: Any?, b: Any?) {}; fun enableVibration(b: Boolean) {} }
open class NotificationManager { companion object { const val IMPORTANCE_LOW = 2 }
    fun getNotificationChannel(id: String): NotificationChannel? = null
    fun createNotificationChannel(c: NotificationChannel) {}; fun notify(id: Int, n: Notification) {} }
class PendingIntent { companion object { const val FLAG_UPDATE_CURRENT = 1; const val FLAG_IMMUTABLE = 2
    fun getActivity(c: Context, r: Int, i: Intent, f: Int): PendingIntent = PendingIntent()
    fun getBroadcast(c: Context, r: Int, i: Intent, f: Int): PendingIntent = PendingIntent() } }
open class AlarmManager { companion object { const val ELAPSED_REALTIME_WAKEUP = 2 }
    fun canScheduleExactAlarms() = true; fun setExactAndAllowWhileIdle(t: Int, at: Long, p: PendingIntent) { Sim.alarms.add(at) }
    fun setAndAllowWhileIdle(t: Int, at: Long, p: PendingIntent) { Sim.alarms.add(at) }; fun cancel(p: PendingIntent) { Sim.cancels++ } }
abstract class Service : Context() { companion object { const val START_NOT_STICKY = 2; const val START_STICKY = 1 }
    open fun onCreate() {}; open fun onDestroy() {}; open fun onTrimMemory(level: Int) {}
    open fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = 0
    abstract fun onBind(intent: Intent?): android.os.IBinder?
    fun startForeground(id: Int, n: Notification) {}; fun startForeground(id: Int, n: Notification, t: Int) {}
    fun stopSelf() {} }
