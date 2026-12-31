@file:Suppress("unused", "UNUSED_PARAMETER")
package io.flutter.plugin.common
class MethodCall { val method = ""; val arguments: Any? = null; fun <T> argument(k: String): T? = null }
class MethodChannel(m: Any, n: String) {
    fun setMethodCallHandler(h: (MethodCall, Result) -> Unit) {}
    fun invokeMethod(m: String, a: Any?) {}
    fun invokeMethod(m: String, a: Any?, r: Result) {}
    interface Result { fun success(value: Any?); fun error(code: String, message: String?, details: Any?); fun notImplemented() } }
