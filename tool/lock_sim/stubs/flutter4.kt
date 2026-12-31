@file:Suppress("unused", "UNUSED_PARAMETER")
package io.flutter.embedding.android
import io.flutter.embedding.engine.FlutterEngine
open class FlutterActivity : android.app.Activity() {
    open val flutterEngine: FlutterEngine? get() = null
    open fun onFlutterUiDisplayed() {}; open fun onWindowFocusChanged(h: Boolean) {}
    open fun onStart() {}; open fun onStop() {}; open fun onDestroy() {}; open fun onResume() {}
    open fun onCreate(b: android.os.Bundle?) {}
    open fun provideFlutterEngine(context: android.content.Context): FlutterEngine? = null
    open fun shouldDestroyEngineWithHost(): Boolean = true
    open fun configureFlutterEngine(flutterEngine: FlutterEngine) {} }
