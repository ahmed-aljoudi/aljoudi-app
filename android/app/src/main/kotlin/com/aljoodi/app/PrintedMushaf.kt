package com.aljoodi.app

import android.app.Activity
import com.google.android.play.core.assetpacks.AssetPackManager
import com.google.android.play.core.assetpacks.AssetPackManagerFactory
import com.google.android.play.core.assetpacks.model.AssetPackStatus
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * صفحات المصحف المطبوع (مصحف المدينة من مجمع الملك فهد) تنزل من Google Play
 * بس لمن يختارها (حزمة "mushaf_pages" عند الطلب)، حتى حجم التطبيق يبقى صغير.
 * الصفحات تنحفظ بمجلد على الموبايل، والتطبيق يقراها من هناك.
 */
object PrintedMushaf {
    private const val PACK = "mushaf_pages"

    fun register(activity: Activity, engine: FlutterEngine) {
        val manager: AssetPackManager by lazy {
            AssetPackManagerFactory.getInstance(activity.applicationContext)
        }
        MethodChannel(engine.dartExecutor.binaryMessenger, "aljoodi/printed_mushaf")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        // مجلد الصفحات إذا نزلت، وإلا null
                        "path" -> result.success(manager.getPackLocation(PACK)?.assetsPath())
                        "state" -> manager.getPackStates(listOf(PACK))
                            .addOnSuccessListener { states ->
                                val reply = try {
                                    val st = states.packStates()[PACK]
                                    if (st == null) {
                                        mapOf("status" to "none")
                                    } else {
                                        mapOf(
                                            "status" to statusName(st.status()),
                                            "done" to st.bytesDownloaded(),
                                            "total" to st.totalBytesToDownload(),
                                            "error" to st.errorCode(),
                                        )
                                    }
                                } catch (e: Throwable) {
                                    mapOf("status" to "none")
                                }
                                result.success(reply)
                            }
                            // نسخة ما منزلة من Google Play (نسخة تجربة مثلاً)
                            .addOnFailureListener { result.success(mapOf("status" to "none")) }
                        "fetch" -> manager.fetch(listOf(PACK))
                            .addOnSuccessListener { result.success(true) }
                            .addOnFailureListener { result.success(false) }
                        // نزول بالبيانات (مو واي فاي) يحتاج موافقة الشخص من نافذة Google Play
                        "confirm" -> manager.showConfirmationDialog(activity)
                            .addOnSuccessListener { code -> result.success(code == Activity.RESULT_OK) }
                            .addOnFailureListener { result.success(false) }
                        "cancel" -> {
                            manager.cancel(listOf(PACK))
                            result.success(true)
                        }
                        "remove" -> manager.removePack(PACK)
                            .addOnSuccessListener { result.success(true) }
                            .addOnFailureListener { result.success(false) }
                        else -> result.notImplemented()
                    }
                } catch (e: Throwable) {
                    // أي خلل بمكتبة Google Play (حتى لو مو Exception) ما يسكّر التطبيق
                    try {
                        result.error("printed_mushaf", e.message, null)
                    } catch (ignored: Throwable) {
                    }
                }
            }
    }

    private fun statusName(s: Int): String = when (s) {
        AssetPackStatus.PENDING -> "pending"
        AssetPackStatus.DOWNLOADING -> "downloading"
        AssetPackStatus.TRANSFERRING -> "transferring"
        AssetPackStatus.COMPLETED -> "completed"
        AssetPackStatus.FAILED -> "failed"
        AssetPackStatus.CANCELED -> "canceled"
        AssetPackStatus.WAITING_FOR_WIFI -> "wifi"
        AssetPackStatus.REQUIRES_USER_CONFIRMATION -> "confirm"
        AssetPackStatus.NOT_INSTALLED -> "not_installed"
        else -> "unknown"
    }
}
