@file:Suppress("unused", "UNUSED_PARAMETER")
package io.flutter
class FlutterInjector { companion object { fun instance() = FlutterInjector() }
    fun flutterLoader() = Loader()
    class Loader { fun startInitialization(c: android.content.Context) {}; fun ensureInitializationComplete(c: android.content.Context, a: Array<String>?) {}
        fun findAppBundlePath() = "" } }
