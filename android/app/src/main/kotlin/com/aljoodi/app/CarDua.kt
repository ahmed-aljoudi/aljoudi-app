package com.aljoodi.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothClass
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build

/**
 * تذكير دعاء الركوب: لما الموبايل يرتبط ببلوتوث السيارة يطلع إشعار هادئ بالدعاء.
 * اختياري ومطفي بالأساس، ويشتغل بس إذا المستخدم شغّله وسمح بإذن "الأجهزة القريبة".
 * ما نرسل أي شي لأي مكان: اسم الجهاز وعنوانه يبقون بالموبايل.
 */
object CarDua {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val OWN_PREFS = "aljoodi_car"
    private const val CHANNEL = "aljoodi_car_dua"
    private const val NOTIF_ID = 7310
    private const val COOLDOWN_MS = 2L * 60 * 60 * 1000 // مرة كل ساعتين بالأكثر
    private const val OFF_NOTIF_ID = 7312
    private const val OFF_COOLDOWN_MS = 30L * 60 * 1000 // انقطاع قصير ما يكرر التذكير

    /** هل عندنا إذن نعرف أجهزة البلوتوث؟ (قبل أندرويد ١٢ ما يحتاج إذن) */
    fun allowed(ctx: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            ctx.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) ==
            PackageManager.PERMISSION_GRANTED

    private fun adapter(ctx: Context): BluetoothAdapter? =
        (ctx.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    /** صنف الجهاز سماعة سيارة أو نظام تكلّم بدون يد */
    @SuppressLint("MissingPermission")
    fun looksLikeCar(d: BluetoothDevice): Boolean = try {
        val c = d.bluetoothClass?.deviceClass
        c == BluetoothClass.Device.AUDIO_VIDEO_CAR_AUDIO ||
            c == BluetoothClass.Device.AUDIO_VIDEO_HANDSFREE
    } catch (e: SecurityException) {
        false
    }

    /** الأجهزة المقترنة: الاسم والعنوان وهل يبين سيارة */
    @SuppressLint("MissingPermission")
    fun paired(ctx: Context): List<Map<String, Any>> {
        if (!allowed(ctx)) return emptyList()
        return try {
            val set = adapter(ctx)?.bondedDevices ?: return emptyList()
            set.map {
                mapOf(
                    "name" to (it.name ?: it.address),
                    "address" to it.address,
                    "car" to looksLikeCar(it)
                )
            }
        } catch (e: SecurityException) {
            emptyList()
        }
    }

    fun onConnected(ctx: Context, dev: BluetoothDevice) {
        val p = ctx.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        if (!p.getBoolean("flutter.carDuaOn", false)) return
        if (!allowed(ctx)) return
        val chosen = (p.getString("flutter.carDevices", "") ?: "")
            .split(",").map { it.trim() }.filter { it.isNotEmpty() }
        val match = if (chosen.isNotEmpty()) chosen.contains(dev.address) else looksLikeCar(dev)
        if (!match) return
        val own = ctx.getSharedPreferences(OWN_PREFS, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        if (now - own.getLong("last", 0L) < COOLDOWN_MS) return
        own.edit().putLong("last", now).apply()
        val title = p.getString("flutter.carDuaTitle", null) ?: "دعاء الركوب"
        val text = p.getString("flutter.carDuaText", null) ?: ""
        show(ctx, title, text)
    }

    /** يطلع الإشعار هسه حتى يشوف المستخدم شلون يبين (بدون سيارة) */
    fun preview(ctx: Context): Boolean {
        val p = ctx.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val title = p.getString("flutter.carDuaTitle", null) ?: "دعاء الركوب"
        val text = p.getString("flutter.carDuaText", null) ?: ""
        show(ctx, title, text)
        return true
    }

    /** لما ينقطع بلوتوث السيارة: دعاء النزول بمكان (اختياري ومطفي بالأساس) */
    fun onDisconnected(ctx: Context, dev: BluetoothDevice) {
        val p = ctx.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        if (!p.getBoolean("flutter.carDuaOn", false)) return
        if (!p.getBoolean("flutter.carOffOn", false)) return
        if (!allowed(ctx)) return
        val chosen = (p.getString("flutter.carDevices", "") ?: "")
            .split(",").map { it.trim() }.filter { it.isNotEmpty() }
        val match = if (chosen.isNotEmpty()) chosen.contains(dev.address) else looksLikeCar(dev)
        if (!match) return
        val own = ctx.getSharedPreferences(OWN_PREFS, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        if (now - own.getLong("lastOff", 0L) < OFF_COOLDOWN_MS) return
        own.edit().putLong("lastOff", now).apply()
        val title = p.getString("flutter.carOffTitle", null) ?: "لما تنزل"
        val text = p.getString("flutter.carOffText", null) ?: ""
        show(ctx, title, text, OFF_NOTIF_ID)
    }

    private fun show(ctx: Context, title: String, text: String, id: Int = NOTIF_ID) {
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val b: Notification.Builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL, title, NotificationManager.IMPORTANCE_DEFAULT)
            ch.setSound(null, null)
            ch.enableVibration(false)
            nm.createNotificationChannel(ch)
            Notification.Builder(ctx, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(ctx)
        }
        b.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
        ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
            b.setContentIntent(
                PendingIntent.getActivity(
                    ctx, 7311, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
        }
        try {
            nm.notify(id, b.build())
        } catch (e: Exception) {
            // ما عنده إذن التنبيهات: ما نسوي شي
        }
    }
}

/** يستلم من النظام لما يرتبط أي جهاز بلوتوث */
class CarReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action != BluetoothDevice.ACTION_ACL_CONNECTED &&
            action != BluetoothDevice.ACTION_ACL_DISCONNECTED
        ) return
        val dev: BluetoothDevice? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra<BluetoothDevice>(BluetoothDevice.EXTRA_DEVICE)
        }
        try {
            if (action == BluetoothDevice.ACTION_ACL_CONNECTED) {
                CarDua.onConnected(context, dev ?: return)
            } else {
                CarDua.onDisconnected(context, dev ?: return)
            }
        } catch (e: Exception) {
        }
    }
}
