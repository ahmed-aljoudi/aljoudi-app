@file:Suppress("unused", "UNUSED_PARAMETER")
package io.flutter.embedding.engine
import io.flutter.embedding.engine.dart.DartExecutor
open class FlutterEngine(c: android.content.Context, a: Array<String>?, b: Boolean) {
    val plugins = Plugins(); val dartExecutor = DartExecutor(); fun destroy() {}
    val renderer = Renderer()
    class Plugins { fun add(p: Any) {} }
    class Renderer { val isDisplayingFlutterUi = true } }
