@file:Suppress("unused", "UNUSED_PARAMETER")
package com.aljoodi.app
object PrayerWidget { fun data(c: android.content.Context): org.json.JSONObject? = null }
object R { object mipmap { const val ic_launcher = 1 }; object layout { const val lock_notif = 1; const val lock_notif_big = 2 }
    object id { const val ln_name = 1; const val ln_time = 2; const val ln_left = 3; const val lb_name = 4; const val lb_time = 5; const val lb_left = 6; const val lb_rows = 7 }
    object string { const val widget_label = 1 } }
object Feel { fun vibrate(c: android.content.Context, l: String) = true; fun click(c: android.content.Context, k: String, v: Float) = true }
class MainActivity { companion object { var mainEngine: io.flutter.embedding.engine.FlutterEngine? = null } }
