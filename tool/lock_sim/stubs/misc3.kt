@file:Suppress("unused", "UNUSED_PARAMETER")
package android.media
open class AudioManager { companion object { const val MODE_IN_CALL = 2; const val MODE_IN_COMMUNICATION = 3; const val MODE_RINGTONE = 1 }
    open val mode: Int get() = if (android.content.Sim.inCall) MODE_IN_CALL else 0 }
