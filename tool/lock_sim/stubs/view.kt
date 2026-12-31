@file:Suppress("unused", "UNUSED_PARAMETER")
package android.view
open class View(c: android.content.Context)
open class Window { fun addFlags(f: Int) {} }
interface WindowManager { fun addView(v: View, p: LayoutParams); fun removeView(v: View)
    class LayoutParams(w: Int, h: Int, t: Int, f: Int, fmt: Int) { var x = 0; var y = 0
        companion object { const val TYPE_APPLICATION_OVERLAY = 1; const val FLAG_NOT_FOCUSABLE = 1; const val FLAG_NOT_TOUCHABLE = 2
            const val FLAG_LAYOUT_NO_LIMITS = 4; const val FLAG_SHOW_WHEN_LOCKED = 8 } } }
