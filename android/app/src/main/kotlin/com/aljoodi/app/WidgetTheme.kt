package com.aljoodi.app

import android.graphics.Color

/**
 * ألوان الويدجت وساعة الصلاة وصورة قفل الشاشة. المستخدم يختار وحدة من التطبيق
 * (الإعدادات ← الويدجت وقفل الشاشة). نفس المفاتيح بملف widget_themes.dart.
 */
data class WidgetTheme(
    val bg: Int,          // خلفية الويدجت (ملف drawable)
    val dialLight: Int,   // وسط دائرة الساعة
    val dialDark: Int,    // حافة دائرة الساعة
    val text: Int,        // الكتابة العادية
    val strong: Int,      // الصلاة الجاية
    val cellHl: Int,      // مربع الصلاة الجاية
) {
    companion object {
        private fun c(s: String) = Color.parseColor(s)

        private val ALL = mapOf(
            "warm" to WidgetTheme(R.drawable.widget_bg, c("#E8A07A"), c("#C2622F"),
                c("#FCEBC4"), Color.WHITE, R.drawable.widget_cell_hl),
            "night" to WidgetTheme(R.drawable.widget_bg_night, c("#4A5D8F"), c("#1B2A49"),
                c("#E3E9FA"), c("#FFE2A6"), R.drawable.widget_cell_hl),
            "green" to WidgetTheme(R.drawable.widget_bg_green, c("#6FB59C"), c("#1F5A4A"),
                c("#E6F5EE"), Color.WHITE, R.drawable.widget_cell_hl),
            "blue" to WidgetTheme(R.drawable.widget_bg_blue, c("#7DBDE0"), c("#1E5F8C"),
                c("#E6F3FC"), Color.WHITE, R.drawable.widget_cell_hl),
            "rose" to WidgetTheme(R.drawable.widget_bg_rose, c("#E8A0B4"), c("#9C3D5C"),
                c("#FFEFF4"), Color.WHITE, R.drawable.widget_cell_hl),
            "sand" to WidgetTheme(R.drawable.widget_bg_sand, c("#FBF5E8"), c("#E3CFA8"),
                c("#6B4C2C"), c("#2E1E0E"), R.drawable.widget_cell_hl_dark),
            "dark" to WidgetTheme(R.drawable.widget_bg_dark, c("#3A3A3A"), c("#141414"),
                c("#D9D9D9"), c("#FFD27A"), R.drawable.widget_cell_hl),
            "gold" to WidgetTheme(R.drawable.widget_bg_gold, c("#E6C77A"), c("#8A6420"),
                c("#FFF6DE"), c("#FFFFFF"), R.drawable.widget_cell_hl),
            "purple" to WidgetTheme(R.drawable.widget_bg_purple, c("#A890D6"), c("#3E2A6B"),
                c("#F1EBFF"), c("#FFFFFF"), R.drawable.widget_cell_hl),
            "teal" to WidgetTheme(R.drawable.widget_bg_teal, c("#7CC9C0"), c("#0F4C5C"),
                c("#E4F7F4"), c("#FFFFFF"), R.drawable.widget_cell_hl),
            "olive" to WidgetTheme(R.drawable.widget_bg_olive, c("#B2C27A"), c("#3F4A1E"),
                c("#F3F7E4"), c("#FFFFFF"), R.drawable.widget_cell_hl),
            "maroon" to WidgetTheme(R.drawable.widget_bg_maroon, c("#D08A92"), c("#5A1A24"),
                c("#FFECEE"), c("#FFE2A6"), R.drawable.widget_cell_hl),
        )

        fun of(key: String?): WidgetTheme = ALL[key] ?: ALL.getValue("warm")

        /** حجم الكتابة اللي اختاره المستخدم: عادي، كبير (الافتراضي)، كبير جداً */
        fun textScale(size: String?): Float = when (size) {
            "normal" -> 1.0f
            "xl" -> 1.4f
            else -> 1.2f
        }

        /** أسماء الصلوات على وجه الساعة (تتصغّر وحدها إذا ما وسعت) */
        fun dialScale(size: String?): Float = when (size) {
            "normal" -> 1.0f
            "xl" -> 1.35f
            else -> 1.18f
        }
    }
}
