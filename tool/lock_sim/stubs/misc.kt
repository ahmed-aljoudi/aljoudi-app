@file:Suppress("unused", "UNUSED_PARAMETER")
package android.os
class Build { object VERSION { var SDK_INT = 34 }
    object VERSION_CODES { const val O = 26; const val O_MR1 = 27; const val R = 30; const val S = 31; const val TIRAMISU = 33; const val UPSIDE_DOWN_CAKE = 34 } }
open class Bundle
interface IBinder
class Looper { companion object { fun getMainLooper() = Looper() } }
open class Handler(l: Looper) { fun post(r: Runnable) = true; fun postDelayed(r: Runnable, d: Long): Boolean { android.content.Sim.posted.add(r to d); return true }
    fun removeCallbacks(r: Runnable) { android.content.Sim.posted.removeAll { it.first === r } } }
open class PowerManager { open val isInteractive: Boolean get() = android.content.Sim.interactive }
object SystemClock { fun elapsedRealtime(): Long = 0 }
