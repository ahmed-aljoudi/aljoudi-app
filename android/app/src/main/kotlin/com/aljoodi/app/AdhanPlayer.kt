package com.aljoodi.app

import android.app.AlarmManager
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
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.VolumeProvider
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import org.json.JSONArray
import org.json.JSONObject

/**
 * الأذان من التطبيق نفسه (اختياري، «وقف الأذان بأزرار الموبايل»).
 * التطبيق يحفظ هنا أوقات الأذان، وبوقت كل صلاة منبّه دقيق يشغّل [AdhanService]:
 * يشغّل الصوت، وأي زر جانبي (الصوت فوك أو جوه، أو زر التشغيل) يوقفه،
 * حتى لو الشاشة مقفولة. وبالإشعار زر «إيقاف».
 * إذا الموبايل ما سمح يبدي الخدمة، نطلّع إشعار الأذان العادي بصوته بداله.
 */
object AdhanAlarms {
    private const val PREFS = "aljoodi_adhan"
    const val ACTION_FIRE = "com.aljoodi.app.ADHAN_FIRE"

    /** [json] قائمة: t (وقت)، file أو uri (الصوت)، loud، title، body، stop، channel */
    fun save(ctx: Context, json: String) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("alarms", json).apply()
        scheduleNext(ctx)
    }

    private fun alarms(ctx: Context): List<JSONObject> {
        val raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("alarms", "[]") ?: "[]"
        return try {
            val a = JSONArray(raw)
            List(a.length()) { a.getJSONObject(it) }
        } catch (e: Exception) {
            emptyList()
        }
    }

    /** وقت آخر أذان اشتغل. ما نعيد أذان قريب منه (حتى لو انضبط الوقت بعده
     *  بدقايق، أو انعادت الجدولة) حتى ما يطلع الأذان مرتين. */
    private const val SAME_ADHAN_MS = 20 * 60_000L

    private fun lastFired(ctx: Context): Long =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong("lastFired", 0L)

    fun markFired(ctx: Context, t: Long) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putLong("lastFired", t).apply()
    }

    private fun fresh(ctx: Context): List<JSONObject> {
        val last = lastFired(ctx)
        return alarms(ctx).filter { kotlin.math.abs(it.optLong("t") - last) >= SAME_ADHAN_MS }
    }

    /** الأذان اللي وقته هسه (لحد دقيقتين بعد وقته)، إذا بعده ما اشتغل */
    fun due(ctx: Context): JSONObject? {
        val now = System.currentTimeMillis()
        return fresh(ctx).filter { val t = it.optLong("t"); t <= now + 30_000 && t > now - 120_000 }
            .maxByOrNull { it.optLong("t") }
    }

    /** أذان وصل منبّهه متأخر (من دقيقتين لحد ٢٠ دقيقة بعد وقته): التلفون أخّره
     *  لتوفير البطارية أو بعد إعادة تشغيل. ما نشغّل الأذان كامل متأخر، بس
     *  نطلّع إشعار الأذان بصوته حتى ما يفوته الوقت بصمت (أحمد ٢٦ ك١). */
    fun late(ctx: Context): JSONObject? {
        val now = System.currentTimeMillis()
        return fresh(ctx).filter { val t = it.optLong("t"); t <= now - 120_000 && t > now - LATE_MS }
            .maxByOrNull { it.optLong("t") }
    }

    private const val LATE_MS = 20 * 60_000L

    private fun fireIntent(ctx: Context): PendingIntent {
        val i = Intent(ctx, AdhanReceiver::class.java).setAction(ACTION_FIRE)
        return PendingIntent.getBroadcast(
            ctx, 7310, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun scheduleNext(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pi = fireIntent(ctx)
        am.cancel(pi)
        val now = System.currentTimeMillis()
        val next = fresh(ctx).map { it.optLong("t") }.filter { it > now + 1_000 }.minOrNull() ?: return
        try {
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
            if (exact) {
                // منبّه بأعلى أولوية بأندرويد (مثل منبّه الساعة): ما يتأخر بتوفير
                // البطارية، والموبايل يسمح يبدي خدمة الأذان منه حتى بالخلفية
                val show = AdhanService.openApp(ctx)
                am.setAlarmClock(AlarmManager.AlarmClockInfo(next, show), pi)
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
            }
        } catch (e: Exception) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, pi)
        }
    }

    fun canExact(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        return am.canScheduleExactAlarms()
    }

    /** إذا الخدمة ما بدت: إشعار أذان عادي بصوته (قناة خاصة بنفس الصوت) */
    fun fallback(ctx: Context, a: JSONObject) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val uri = a.optString("uri")
        val file = a.optString("file")
        val sound: Uri = when {
            uri.isNotEmpty() -> Uri.parse(uri)
            file.isNotEmpty() -> Uri.parse("android.resource://${ctx.packageName}/raw/$file")
            else -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }
        val loud = a.optBoolean("loud")
        val channel = "aljoodi_fb_" + (if (file.isNotEmpty()) file else if (uri.isNotEmpty()) uri.hashCode().toString() else "default") +
            (if (loud) "_alarm" else "")
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(channel, a.optString("channelName", "الأذان"), NotificationManager.IMPORTANCE_HIGH).apply {
                    setSound(
                        sound,
                        AudioAttributes.Builder()
                            .setUsage(if (loud) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                }
            )
            Notification.Builder(ctx, channel)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(ctx).setSound(sound)
        }
        b.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(a.optString("title"))
            .setContentText(a.optString("body"))
            .setAutoCancel(true)
            .setContentIntent(AdhanService.openApp(ctx))
        try {
            nm.notify(7311, b.build())
        } catch (e: Exception) {
        }
    }
}

class AdhanReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action == AdhanAlarms.ACTION_FIRE) {
            // التلفون يبقى صاحي لحد ما يبدي صوت الأذان (الخدمة تمسك قفلها بعدين)
            try {
                val pm = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
                pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "aljoodi:adhan_start")
                    .acquire(10_000L)
            } catch (e: Exception) {
            }
            val late = if (AdhanAlarms.due(ctx) == null) AdhanAlarms.late(ctx) else null
            if (late != null) {
                AdhanAlarms.markFired(ctx, late.optLong("t"))
                AdhanAlarms.fallback(ctx, late)
            }
            val a = AdhanAlarms.due(ctx)
            if (a != null) {
                AdhanAlarms.markFired(ctx, a.optLong("t"))
                val svc = Intent(ctx, AdhanService::class.java)
                    .setAction(AdhanService.ACTION_PLAY)
                    .putExtra("alarm", a.toString())
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        ctx.startForegroundService(svc)
                    } else {
                        ctx.startService(svc)
                    }
                } catch (e: Exception) {
                    AdhanAlarms.fallback(ctx, a)
                }
            }
        }
        // بعد إعادة التشغيل أو التحديث: نرجع نضبط المنبّه الجاي
        AdhanAlarms.scheduleNext(ctx)
    }
}

class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var session: MediaSession? = null
    private var screenReceiver: BroadcastReceiver? = null
    private var startedAt = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            finish()
            return START_NOT_STICKY
        }
        val a = try {
            JSONObject(intent?.getStringExtra("alarm") ?: "{}")
        } catch (e: Exception) {
            JSONObject()
        }
        try {
            showForeground(a)
        } catch (e: Exception) {
            AdhanAlarms.fallback(this, a)
            stopSelf()
            return START_NOT_STICKY
        }
        release()
        startedAt = SystemClock.elapsedRealtime()
        if (!play(a)) {
            AdhanAlarms.fallback(this, a)
            finish()
            return START_NOT_STICKY
        }
        // الأزرار الجانبية توقفه بس إذا المستخدم اختارها
        if (a.optBoolean("buttons", true)) listenToButtons()
        return START_NOT_STICKY
    }

    private fun showForeground(a: JSONObject) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, a.optString("channelName", "الأذان"), NotificationManager.IMPORTANCE_HIGH)
                    .apply { setSound(null, null); enableVibration(false) }
            )
        }
        val stop = PendingIntent.getService(
            this, 7312, Intent(this, AdhanService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION") Notification.Builder(this)
        }
        b.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(a.optString("title"))
            .setContentText(a.optString("body"))
            .setStyle(Notification.BigTextStyle().bigText(a.optString("body")))
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openApp(this))
            .setDeleteIntent(stop)
            .addAction(stopAction(a.optString("stop", "إيقاف"), stop))
        val n = b.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIF_ID, n)
        }
    }

    @Suppress("DEPRECATION")
    private fun stopAction(label: String, pi: PendingIntent): Notification.Action =
        Notification.Action.Builder(0, label, pi).build()

    private fun play(a: JSONObject): Boolean {
        return try {
            val mp = MediaPlayer()
            // يبقى التلفون صاحي طول ما الأذان يشتغل، حتى والشاشة مطفية
            mp.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(if (a.optBoolean("loud")) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION_EVENT)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            val uri = a.optString("uri")
            val file = a.optString("file")
            when {
                uri.isNotEmpty() -> mp.setDataSource(this, Uri.parse(uri))
                file.isNotEmpty() -> {
                    val id = resources.getIdentifier(file, "raw", packageName)
                    if (id == 0) return false
                    resources.openRawResourceFd(id).use { fd ->
                        mp.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                    }
                }
                else -> mp.setDataSource(
                    this, RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                )
            }
            mp.setOnCompletionListener { finish() }
            mp.setOnErrorListener { _, _, _ -> finish(); true }
            mp.prepare()
            // صوت الأذان من داخل التطبيق (١ = كامل)
            val vol = a.optDouble("vol", 1.0).toFloat().coerceIn(0f, 1f)
            mp.setVolume(vol, vol)
            mp.start()
            player = mp
            // الأذان المنزّل محفوظ بملفه الأصلي: بدايته الهادئة هنا وقت التشغيل
            if (a.optBoolean("fade")) Fade.rampUp(mp, vol) { player === mp }
            true
        } catch (e: Exception) {
            false
        }
    }

    /** أي زر جانبي يوقف الأذان: الصوت عن طريق جلسة الوسائط، والتشغيل عن طريق تشغيل/إطفاء الشاشة */
    private fun listenToButtons() {
        try {
            val s = MediaSession(this, "aljoodi_adhan")
            s.setPlaybackToRemote(object : VolumeProvider(VOLUME_CONTROL_RELATIVE, 1, 1) {
                override fun onAdjustVolume(direction: Int) {
                    finish()
                }
            })
            s.setCallback(object : MediaSession.Callback() {
                override fun onMediaButtonEvent(mediaButtonIntent: Intent): Boolean {
                    finish()
                    return true
                }
                override fun onStop() = finish()
                override fun onPause() = finish()
            })
            s.setPlaybackState(
                PlaybackState.Builder()
                    .setActions(PlaybackState.ACTION_STOP or PlaybackState.ACTION_PAUSE)
                    .setState(PlaybackState.STATE_PLAYING, 0, 1f)
                    .build()
            )
            s.isActive = true
            session = s
        } catch (e: Exception) {
        }
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context, i: Intent) {
                // أول ثواني الشاشة ممكن تضوي من الإشعار نفسه، فما نحسبها
                if (SystemClock.elapsedRealtime() - startedAt < 3_000) return
                finish()
            }
        }
        val f = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(r, f, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(r, f)
            }
            screenReceiver = r
        } catch (e: Exception) {
        }
    }

    private fun release() {
        try { player?.stop() } catch (e: Exception) {}
        try { player?.release() } catch (e: Exception) {}
        player = null
        try { session?.isActive = false; session?.release() } catch (e: Exception) {}
        session = null
        try { screenReceiver?.let { unregisterReceiver(it) } } catch (e: Exception) {}
        screenReceiver = null
    }

    private fun finish() {
        release()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION") stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }

    companion object {
        const val ACTION_PLAY = "com.aljoodi.app.ADHAN_PLAY"
        const val ACTION_STOP = "com.aljoodi.app.ADHAN_STOP"
        private const val CHANNEL = "aljoodi_adhan_playing"
        private const val NOTIF_ID = 7313

        fun openApp(ctx: Context): PendingIntent? =
            ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
                PendingIntent.getActivity(
                    ctx, 7314, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            }
    }
}
