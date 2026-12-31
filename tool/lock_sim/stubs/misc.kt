@file:Suppress("unused", "UNUSED_PARAMETER")
package android.os
class Build { object VERSION { const val SDK_INT = 34 }
    object VERSION_CODES { const val O = 26; const val O_MR1 = 27; const val S = 31; const val TIRAMISU = 33; const val UPSIDE_DOWN_CAKE = 34 } }
open class Bundle
interface IBinder
class Looper { companion object { fun getMainLooper() = Looper() } }
open class Handler(l: Looper) { fun post(r: Runnable) = true; fun postDelayed(r: Runnable, d: Long) = true; fun removeCallbacks(r: Runnable) {} }
open class PowerManager { open val isInteractive: Boolean get() = android.content.Sim.interactive }
object SystemClock { fun elapsedRealtime(): Long = 0 }
