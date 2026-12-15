package com.aljoodi.app

import android.content.ComponentName
import android.content.pm.PackageManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity حتى تشتغل التلاوة بالخلفية وتظهر أزرار التحكم بالإشعار
class MainActivity : AudioServiceActivity() {

    // أسماء الأيقونات (لازم تطابق activity-alias بـ AndroidManifest.xml)
    private val icons = listOf("default", "jabal", "name", "mushaf", "qubba", "qubba_name")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
}
