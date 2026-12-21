package com.aljoodi.app

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import java.io.File
import java.io.FileOutputStream

/**
 * صور الساعة لإشعار قفل الشاشة: صورة لكل فترة بين صلاتين، تنحفظ بملفات
 * داخل التطبيق، والإشعار المجدول ياخذ صورته وقت ما يطلع.
 * الصور القديمة اللي ما بقت بالجدول تنمسح.
 */
object LockDial {
    private const val SIZE = 480

    /**
     * [specs] كل وحدة: id (اسم الملف)، t (أوقات الخمس صلوات)، next (رقم الجاية).
     * ترجع مسار كل صورة بنفس الترتيب (فارغ إذا فشلت).
     */
    fun render(
        ctx: Context,
        specs: List<Map<String, Any?>>,
        names: List<String>,
        theme: String?,
        size: String? = null,
        face: String? = null,
        marker: String? = null,
    ): List<String> {
        val dir = File(ctx.filesDir, "lock_dials").apply { mkdirs() }
        val th = WidgetTheme.of(theme)
        val keep = HashSet<String>()
        val out = ArrayList<String>(specs.size)
        for (spec in specs) {
            try {
                val id = (spec["id"] as? String)?.filter { it.isLetterOrDigit() || it == '_' } ?: ""
                if (id.isEmpty()) { out.add(""); continue }
                @Suppress("UNCHECKED_CAST")
                val times = ((spec["t"] as? List<Any?>) ?: emptyList()).map { (it as Number).toLong() }.toLongArray()
                val next = (spec["next"] as? Number)?.toInt() ?: -1
                val at = (spec["at"] as? Number)?.toLong() ?: System.currentTimeMillis()
                val f = File(dir, "$id.png")
                val dial = PrayerClockWidget.dial(
                    times, names, next, th, SIZE, WidgetTheme.dialScale(size),
                    face = face ?: "ring", marker = marker ?: "dot", at = at,
                )
                // صورة الإشعار الكبيرة عريضة (٢ على ١)، فنحط الساعة بالنص
                // وبكامل الارتفاع حتى ما تنقص ولا تطلع صغيرة على صفحة
                val bmp = Bitmap.createBitmap(SIZE * 2, SIZE, Bitmap.Config.ARGB_8888)
                val side = SIZE.toFloat()
                val left = (SIZE * 2 - side) / 2f
                Canvas(bmp).drawBitmap(
                    dial,
                    null,
                    RectF(left, 0f, left + side, side),
                    Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG),
                )
                dial.recycle()
                FileOutputStream(f).use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
                bmp.recycle()
                keep.add(f.name)
                out.add(f.absolutePath)
            } catch (e: Exception) {
                out.add("")
            }
        }
        dir.listFiles()?.forEach { if (it.name !in keep) it.delete() }
        return out
    }

    /** يمسح كل الصور (إذا انطفت الساعة بقفل الشاشة) */
    fun clear(ctx: Context) {
        File(ctx.filesDir, "lock_dials").listFiles()?.forEach { it.delete() }
    }
}
