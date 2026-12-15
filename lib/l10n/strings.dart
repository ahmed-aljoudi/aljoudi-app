import 'package:flutter/widgets.dart';

import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../utils/arabic.dart';
import 'lang_base.dart';
import 'strings_ar.dart';
import 'strings_ckb.dart';
import 'strings_core_ar.dart';
import 'strings_core_en.dart';
import 'strings_en.dart';
import 'strings_tr.dart';
import 'surah_names_en.dart';

export 'lang_base.dart';
export 'surah_names_en.dart';

/// ============================================================
///  لغات التطبيق
/// ============================================================
///
/// كل نصوص الواجهة موجودة بملفات strings_ar.dart و strings_en.dart.
/// حتى تضيف لغة جديدة:
///   ١. انسخ strings_en.dart باسم جديد (مثلاً strings_tr.dart) وترجم النصوص
///   ٢. أضفها بالقائمة [kLanguages] وبالخريطة [_tables] تحت
class AppLanguage {
  final String code;
  final String nativeName;
  final bool rtl;
  const AppLanguage(this.code, this.nativeName, {required this.rtl});
}

const List<AppLanguage> kLanguages = [
  AppLanguage('ar', 'العربية', rtl: true),
  AppLanguage('en', 'English', rtl: false),
  AppLanguage('ckb', 'کوردی (سۆرانی)', rtl: true),
  AppLanguage('tr', 'Türkçe', rtl: false),
];

/// نصوص الشاشات الأصلية (strings_core_*) + نصوص الإضافات الجديدة (strings_*)
const Map<String, Map<String, String>> _tables = {
  'ar': {...kCoreStringsAr, ...kStringsAr},
  'en': {...kCoreStringsEn, ...kStringsEn},
  'ckb': kStringsCkb,
  'tr': kStringsTr,
};

class Strings {
  Strings._();

  /// ترجمة مفتاح. إذا الترجمة ناقصة نرجع للعربي.
  /// [args] تبدّل {name} بالنص، مثلاً tr('x', {'n': 5})
  static String get(String lang, String key, [Map<String, Object?>? args]) {
    var text =
        _tables[lang]?[key] ??
        _tables[baseLanguage(lang)]![key] ??
        _tables['ar']![key] ??
        key;
    if (args != null) {
      args.forEach((k, v) => text = text.replaceAll('{$k}', '$v'));
    }
    return text;
  }

  static bool isRtl(String lang) => kLanguages
      .firstWhere((l) => l.code == lang, orElse: () => kLanguages[0])
      .rtl;
}

extension TrX on BuildContext {
  /// النص باللغة اللي مختارها المستخدم
  String tr(String key, [Map<String, Object?>? args]) =>
      Strings.get(AppScope.of(this).language, key, args);

  String get lang => AppScope.of(this).language;

  /// صحيح للعربي واللغات اللي أساسها العربي (مثل الكردية): الأرقام
  /// العربية وأسماء البيانات العربية
  bool get isAr => isArabicBase(AppScope.of(this).language);

  /// الأرقام: عربية (١٢٣) بالواجهة العربية، وإنكليزية (123) بالإنكليزية
  String num(Object value) => isAr ? Arabic.digits(value) : '$value';

  /// اسم السورة حسب اللغة
  String surahName(int n, String arName) =>
      isAr ? 'سورة $arName' : 'Surah ${kSurahNamesEn[n - 1]}';

  /// اسم الصلاة حسب اللغة
  String prayer(PrayerName p) => tr('prayer_${p.key}');

  /// الوقت: ٤:٣٠ م بالعربي، 4:30 PM بالإنكليزي
  String time(DateTime t) {
    if (isAr) return Arabic.time12(t);
    var h = t.hour % 12;
    if (h == 0) h = 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
  }
}
