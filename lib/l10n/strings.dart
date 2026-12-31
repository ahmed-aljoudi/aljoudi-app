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
import 'strings_ur.dart';
import 'strings_fa.dart';
import 'strings_id.dart';
import 'strings_ms.dart';
import 'strings_bn.dart';
import 'strings_hi.dart';
import 'strings_fr.dart';
import 'strings_de.dart';
import 'strings_es.dart';
import 'strings_ru.dart';
import 'strings_so.dart';
import 'strings_ha.dart';
import 'strings_sw.dart';
import 'strings_pt.dart';
import 'strings_zh.dart';
import 'strings_uz.dart';
import 'strings_ps.dart';
import 'strings_az.dart';
import 'strings_ml.dart';
import 'strings_ta.dart';
import 'strings_sq.dart';
import 'strings_bs.dart';
import 'strings_it.dart';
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
  AppLanguage('ur', 'اردو', rtl: true),
  AppLanguage('fa', 'فارسی', rtl: true),
  AppLanguage('id', 'Bahasa Indonesia', rtl: false),
  AppLanguage('ms', 'Bahasa Melayu', rtl: false),
  AppLanguage('bn', 'বাংলা', rtl: false),
  AppLanguage('hi', 'हिन्दी', rtl: false),
  AppLanguage('fr', 'Français', rtl: false),
  AppLanguage('de', 'Deutsch', rtl: false),
  AppLanguage('es', 'Español', rtl: false),
  AppLanguage('ru', 'Русский', rtl: false),
  AppLanguage('so', 'Soomaali', rtl: false),
  AppLanguage('ha', 'Hausa', rtl: false),
  AppLanguage('sw', 'Kiswahili', rtl: false),
  AppLanguage('pt', 'Português', rtl: false),
  AppLanguage('zh', '中文 (简体)', rtl: false),
  AppLanguage('uz', 'Oʻzbekcha', rtl: false),
  AppLanguage('ps', 'پښتو', rtl: true),
  AppLanguage('az', 'Azərbaycanca', rtl: false),
  AppLanguage('ml', 'മലയാളം', rtl: false),
  AppLanguage('ta', 'தமிழ்', rtl: false),
  AppLanguage('sq', 'Shqip', rtl: false),
  AppLanguage('bs', 'Bosanski', rtl: false),
  AppLanguage('it', 'Italiano', rtl: false),
];

/// اسم كل لغة بالعربي، يطلع صغير تحت اسمها الأصلي بقائمة اختيار اللغة
const Map<String, String> kLanguageNamesAr = {
  'ar': 'العربية',
  'en': 'الإنكليزية',
  'ckb': 'الكردية (السورانية)',
  'tr': 'التركية',
  'ur': 'الأردية',
  'fa': 'الفارسية',
  'id': 'الإندونيسية',
  'ms': 'الملايوية',
  'bn': 'البنغالية',
  'hi': 'الهندية',
  'fr': 'الفرنسية',
  'de': 'الألمانية',
  'es': 'الإسبانية',
  'ru': 'الروسية',
  'so': 'الصومالية',
  'ha': 'الهوسا',
  'sw': 'السواحلية',
  'pt': 'البرتغالية',
  'zh': 'الصينية (المبسطة)',
  'uz': 'الأوزبكية',
  'ps': 'البشتو',
  'az': 'الأذربيجانية',
  'ml': 'المالايالامية',
  'ta': 'التاميلية',
  'sq': 'الألبانية',
  'bs': 'البوسنية',
  'it': 'الإيطالية',
};

/// اسم كل لغة بالإنكليزي، تحت اسمها الأصلي لما التطبيق مو بالعربي
const Map<String, String> kLanguageNamesEn = {
  'ar': 'Arabic',
  'en': 'English',
  'ckb': 'Kurdish (Sorani)',
  'tr': 'Turkish',
  'ur': 'Urdu',
  'fa': 'Persian',
  'id': 'Indonesian',
  'ms': 'Malay',
  'bn': 'Bengali',
  'hi': 'Hindi',
  'fr': 'French',
  'de': 'German',
  'es': 'Spanish',
  'ru': 'Russian',
  'so': 'Somali',
  'ha': 'Hausa',
  'sw': 'Swahili',
  'pt': 'Portuguese',
  'zh': 'Chinese (Simplified)',
  'uz': 'Uzbek',
  'ps': 'Pashto',
  'az': 'Azerbaijani',
  'ml': 'Malayalam',
  'ta': 'Tamil',
  'sq': 'Albanian',
  'bs': 'Bosnian',
  'it': 'Italian',
};

/// نصوص الشاشات الأصلية (strings_core_*) + نصوص الإضافات الجديدة (strings_*)
const Map<String, Map<String, String>> _tables = {
  'ar': {...kCoreStringsAr, ...kStringsAr},
  'en': {...kCoreStringsEn, ...kStringsEn},
  'ckb': kStringsCkb,
  'tr': kStringsTr,
  'ur': kStringsUr,
  'fa': kStringsFa,
  'id': kStringsId,
  'ms': kStringsMs,
  'bn': kStringsBn,
  'hi': kStringsHi,
  'fr': kStringsFr,
  'de': kStringsDe,
  'es': kStringsEs,
  'ru': kStringsRu,
  'so': kStringsSo,
  'ha': kStringsHa,
  'sw': kStringsSw,
  'pt': kStringsPt,
  'zh': kStringsZh,
  'uz': kStringsUz,
  'ps': kStringsPs,
  'az': kStringsAz,
  'ml': kStringsMl,
  'ta': kStringsTa,
  'sq': kStringsSq,
  'bs': kStringsBs,
  'it': kStringsIt,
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
