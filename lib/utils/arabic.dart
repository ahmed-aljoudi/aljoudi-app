import 'package:intl/intl.dart';

import '../l10n/lang_base.dart';

/// أدوات بسيطة للنص العربي والأرقام والأوقات
class Arabic {
  Arabic._();

  static const _digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  /// يحوّل الأرقام الإنكليزية إلى أرقام عربية (١٢٣)
  static String digits(Object value) {
    final s = value.toString();
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        b.write(_digits[code - 48]);
      } else {
        b.write(ch);
      }
    }
    return b.toString();
  }

  /// وقت بنظام ١٢ ساعة مع ص / م
  static String time12(DateTime t) {
    var h = t.hour % 12;
    if (h == 0) h = 12;
    final m = t.minute.toString().padLeft(2, '0');
    final suffix = t.hour < 12 ? 'ص' : 'م';
    return '${digits('$h:$m')} $suffix';
  }

  /// مدة على شكل ساعات:دقائق:ثواني
  /// [arabicDigits] = false يرجعها بأرقام إنكليزية (للواجهة الإنكليزية)
  static String countdown(Duration d, {bool arabicDigits = true}) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    final text = '$h:$m:$s';
    return arabicDigits ? digits(text) : text;
  }

  static const _weekdays = [
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];
  static const _months = [
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];

  static const _weekdaysEn = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _monthsEn = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _weekdaysTr = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  static const _monthsTr = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  /// أسماء الأشهر الهجرية بالإنكليزي (بالعربي نستخدم أسماء مكتبة hijri)
  static const hijriMonthsEn = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  static String weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// اسم اليوم بالإنكليزي
  static String weekdayEn(DateTime d) => _weekdaysEn[d.weekday - 1];

  /// اسم اليوم حسب لغة الواجهة ('ar' أو 'en')
  static String weekdayFor(DateTime d, String lang) => isArabicBase(lang)
      ? weekday(d)
      : lang == 'tr'
      ? _weekdaysTr[d.weekday - 1]
      : _intl(lang, (l) => DateFormat.EEEE(l).format(d)) ?? weekdayEn(d);

  /// تاريخ ميلادي بالأسماء العراقية للأشهر
  static String gregorian(DateTime d) =>
      '${digits(d.day)} ${_months[d.month - 1]} ${digits(d.year)}';

  /// تاريخ ميلادي بالإنكليزي، مثل: 15 December 2026
  static String gregorianEn(DateTime d) =>
      '${d.day} ${_monthsEn[d.month - 1]} ${d.year}';

  /// تاريخ ميلادي حسب لغة الواجهة ('ar' أو 'en')
  static String gregorianFor(DateTime d, String lang) => isArabicBase(lang)
      ? gregorian(d)
      : lang == 'tr'
      ? '${d.day} ${_monthsTr[d.month - 1]} ${d.year}'
      : _intl(lang, (l) => DateFormat.yMMMMd(l).format(d)) ?? gregorianEn(d);

  /// اسم اليوم والتاريخ بلغة الشخص من مكتبة intl (إذا عدها بيانات اللغة
  /// ومحمّلة)، وإلا نرجع للإنكليزي.
  static String? _intl(String lang, String Function(String) f) {
    if (lang == 'en') return null;
    try {
      if (!DateFormat.localeExists(lang)) return null;
      return f(lang);
    } catch (_) {
      return null;
    }
  }

  /// اسم الشهر الهجري بالإنكليزي، [month] من ١ إلى ١٢
  static String hijriMonthEn(int month) => hijriMonthsEn[(month - 1) % 12];

  /// يشيل التشكيل والتطويل ويوحّد الألف والياء والتاء المربوطة، حتى البحث يصير سهل
  static String normalize(String input) {
    var s = input.replaceAll(RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]'), '');
    s = s
        .replaceAll(RegExp('[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .trim();
    if (s.startsWith('ال')) s = s.substring(2);
    return s.replaceAll(' ', '');
  }

  /// مفتاح بحث متسامح بالآيات: يشيل التشكيل والهمزات والألفات والمسافات،
  /// حتى "الرحمن" و"الرحمان" و"ان الانسان" بدون همزات كلها تلگى الآية.
  static String looseKey(String input) {
    var s = input.replaceAll(RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]'), '');
    s = s
        .replaceAll(RegExp('[إأآٱاءٕٔ]'), '')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'[^ء-ي]'), '');
    return s;
  }
}
