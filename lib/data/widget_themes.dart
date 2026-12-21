import 'package:flutter/painting.dart';

/// ألوان الويدجت وساعة الصلاة وصورة قفل الشاشة.
/// نفس المفاتيح والألوان بملف WidgetTheme.kt بالأندرويد.
class WidgetThemeOption {
  const WidgetThemeOption(this.key, this.from, this.to, this.text);
  final String key;
  final Color from; // بداية تدرّج الخلفية
  final Color to; // نهاية تدرّج الخلفية
  final Color text; // لون الكتابة
}

const List<WidgetThemeOption> kWidgetThemes = [
  WidgetThemeOption(
    'warm',
    Color(0xFFB4501A),
    Color(0xFFE58FA4),
    Color(0xFFFCEBC4),
  ),
  WidgetThemeOption(
    'night',
    Color(0xFF1B2A49),
    Color(0xFF4A5D8F),
    Color(0xFFE3E9FA),
  ),
  WidgetThemeOption(
    'green',
    Color(0xFF1F5A4A),
    Color(0xFF5FA88E),
    Color(0xFFE6F5EE),
  ),
  WidgetThemeOption(
    'blue',
    Color(0xFF1E5F8C),
    Color(0xFF6BB3D9),
    Color(0xFFE6F3FC),
  ),
  WidgetThemeOption(
    'rose',
    Color(0xFF9C3D5C),
    Color(0xFFE8A0B4),
    Color(0xFFFFEFF4),
  ),
  WidgetThemeOption(
    'sand',
    Color(0xFFE3CFA8),
    Color(0xFFFAF3E3),
    Color(0xFF6B4C2C),
  ),
  WidgetThemeOption(
    'dark',
    Color(0xFF121212),
    Color(0xFF2C2C2C),
    Color(0xFFD9D9D9),
  ),
  WidgetThemeOption(
    'gold',
    Color(0xFF7A5418),
    Color(0xFFE6C77A),
    Color(0xFFFFF6DE),
  ),
  WidgetThemeOption(
    'purple',
    Color(0xFF3E2A6B),
    Color(0xFFA890D6),
    Color(0xFFF1EBFF),
  ),
  WidgetThemeOption(
    'teal',
    Color(0xFF0F4C5C),
    Color(0xFF7CC9C0),
    Color(0xFFE4F7F4),
  ),
  WidgetThemeOption(
    'olive',
    Color(0xFF3F4A1E),
    Color(0xFFB2C27A),
    Color(0xFFF3F7E4),
  ),
  WidgetThemeOption(
    'maroon',
    Color(0xFF5A1A24),
    Color(0xFFD08A92),
    Color(0xFFFFECEE),
  ),
];

WidgetThemeOption widgetThemeOf(String key) => kWidgetThemes.firstWhere(
  (t) => t.key == key,
  orElse: () => kWidgetThemes.first,
);
