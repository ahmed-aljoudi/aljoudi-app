import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/fasting_data.dart';
import '../l10n/strings.dart';
import '../utils/arabic.dart';
import 'prayer_service.dart';
import 'settings_service.dart';
import 'system_service.dart';

/// ويدجت الشاشة الرئيسية (أندرويد): نجهّز أوقات أسبوعين والتاريخ الهجري
/// مكتوبة جاهزة، والويدجت يختار اليوم والصلاة الجاية وحده بدون ما يفتح التطبيق.
class WidgetService {
  WidgetService._();
  static const _channel = MethodChannel('aljoodi/system');
  static const int _days = 14;

  static Future<void> update(SettingsService s) async {
    if (!SystemService.android) return;
    try {
      await _channel.invokeMethod('updateWidget', {
        'data': jsonEncode(build(s)),
      });
    } catch (_) {}
  }

  /// يضيف مربع أوقات الصلاة للشاشة الرئيسية
  static Future<bool> pinBox(SettingsService s) async {
    await update(s);
    return pin();
  }

  /// يطلب من الموبايل يضيف الويدجت للشاشة الرئيسية (أندرويد ٨ وفوق)
  static Future<bool> pin() async {
    if (!SystemService.android) return false;
    try {
      return await _channel.invokeMethod<bool>('pinWidget') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// يطلب من الموبايل يضيف ويدجت الساعة
  static Future<bool> pinClock() async {
    if (!SystemService.android) return false;
    try {
      return await _channel.invokeMethod<bool>('pinClock') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// يرسم صور ساعة قفل الشاشة. [specs] كل وحدة: id و t (أوقات) و next.
  /// ترجع مسار كل صورة بنفس الترتيب، أو null إذا ما اشتغل.
  /// قائمة فارغة تمسح الصور القديمة.
  static Future<List<String>?> lockDials(
    List<Map<String, Object>> specs,
    List<String> names,
    String theme, {
    String size = 'large',
    String clock = 'ring',
    String marker = 'dot',
  }) async {
    if (!SystemService.android) return null;
    try {
      final r = await _channel.invokeMethod<List<Object?>>('lockDials', {
        'specs': specs,
        'names': names,
        'theme': theme,
        'size': size,
        'clock': clock,
        'marker': marker,
      });
      return r?.map((e) => '${e ?? ''}').toList();
    } catch (_) {
      return null;
    }
  }

  static Map<String, Object> build(SettingsService s) {
    final lang = s.language;
    final ar = isArabicBase(lang);
    String t(String k, [Map<String, Object?>? a]) => Strings.get(lang, k, a);
    String n(Object v) => ar ? Arabic.digits(v) : '$v';
    String clock(DateTime d) {
      if (ar) return Arabic.time12(d);
      var h = d.hour % 12;
      if (h == 0) h = 12;
      return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
    }

    final prayers = [
      for (final p in PrayerName.values)
        if (p.isPrayer) p,
    ];
    final now = PrayerService.now();
    final days = <Map<String, Object>>[];
    for (var i = 0; i < _days; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      final times = PrayerService.forDate(day, s);
      final h = Fasting.hijri(day, s.hijriOffset);
      days.add({
        'h': h == null
            ? ''
            : t('home_hijri_date', {
                'd': n(h.hDay),
                'm': ar ? h.longMonthName : Arabic.hijriMonthEn(h.hMonth),
                'y': n(h.hYear),
              }),
        't': [for (final p in prayers) times.times[p]!.millisecondsSinceEpoch],
        's': [for (final p in prayers) clock(times.times[p]!)],
      });
    }
    return {
      'theme': s.widgetTheme,
      'size': s.widgetSize,
      'clock': s.clockStyle,
      'marker': s.clockMarker,
      // ١.١٥.١ (أحمد: «ساعة داخليه شيلها... خلي بس بالقفل»): مربع الشاشة
      // الرئيسية أوقات الصلاة بس. مربع ساعة قديم يبيّن الأوقات هم.
      'kind': 'times',
      'city': s.city.localName(lang),
      'rtl': ar,
      'next': t('widget_next'),
      'left': t('widget_left'),
      'open': t('widget_open_app'),
      'labels': [for (final p in prayers) t('prayer_${p.key}')],
      'days': days,
    };
  }
}
