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
  static String countdown(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return digits('$h:$m:$s');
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

  static String weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// تاريخ ميلادي بالأسماء العراقية للأشهر
  static String gregorian(DateTime d) =>
      '${digits(d.day)} ${_months[d.month - 1]} ${digits(d.year)}';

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
}
