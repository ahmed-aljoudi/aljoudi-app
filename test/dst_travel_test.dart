import 'package:aljoodi/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// التوقيت الصيفي والسفر: الأوقات تنحسب لكل يوم بمنطقته، فيوم تغيير
/// الساعة الوقت يمشي ساعة بالساعة المحلية بس اللحظة نفسها ما تتغير.
void main() {
  setUpAll(tzdata.initializeTimeZones);

  Map<PrayerName, tz.TZDateTime> at(
    String zone,
    double lat,
    double lng,
    String method,
    DateTime d,
  ) => PrayerService.compute(
    d,
    lat: lat,
    lng: lng,
    params: PrayerService.paramsFor(methodKey: method, lat: lat),
    loc: tz.getLocation(zone),
  );

  void dstCheck(
    String name,
    String zone,
    double lat,
    double lng,
    String method,
    DateTime before,
    DateTime after,
    int jumpHours,
  ) {
    test('$name: يوم تغيير الساعة', () {
      final a = at(zone, lat, lng, method, before);
      final b = at(zone, lat, lng, method, after);
      for (final p in PrayerName.values) {
        final ta = a[p]!, tb = b[p]!;
        expect(ta.day, before.day, reason: '$p');
        expect(tb.day, after.day, reason: '$p');
        // اللحظة الحقيقية: يوم كامل تقريباً (فرق دقايق بسيطة بين يومين)
        final real = tb.toUtc().difference(ta.toUtc()).inMinutes;
        expect(
          (real - 24 * 60 * (after.difference(before).inDays)).abs(),
          lessThan(6),
          reason: '$p real',
        );
        // الساعة المحلية: تقفز بمقدار تغيير التوقيت
        final local = (tb.hour * 60 + tb.minute) - (ta.hour * 60 + ta.minute);
        expect((local - jumpHours * 60).abs(), lessThan(6), reason: '$p local');
      }
    });
  }

  // نيويورك: الساعة تتقدم ٨ آذار ٢٠٢٦ وترجع ١ تشرين٢ ٢٠٢٦
  dstCheck(
    'New York spring',
    'America/New_York',
    40.7128,
    -74.0060,
    'isna',
    DateTime(2026, 3, 7),
    DateTime(2026, 3, 9),
    1,
  );
  dstCheck(
    'New York fall',
    'America/New_York',
    40.7128,
    -74.0060,
    'isna',
    DateTime(2026, 10, 31),
    DateTime(2026, 11, 2),
    -1,
  );
  // لندن: ٢٩ آذار و٢٥ تشرين١ ٢٠٢٦
  dstCheck(
    'London spring',
    'Europe/London',
    51.5074,
    -0.1278,
    'mwl',
    DateTime(2026, 3, 28),
    DateTime(2026, 3, 30),
    1,
  );
  // بغداد ما بيها توقيت صيفي: ما تقفز
  dstCheck(
    'Baghdad',
    'Asia/Baghdad',
    33.3152,
    44.3661,
    'mwl',
    DateTime(2026, 3, 28),
    DateTime(2026, 3, 30),
    0,
  );

  test('السفر: نفس اللحظة بمدينتين بمنطقتين مختلفتين', () {
    final d = DateTime(2026, 12, 22);
    final baghdad = at('Asia/Baghdad', 33.3152, 44.3661, 'mwl', d);
    final istanbul = at('Europe/Istanbul', 41.0082, 28.9784, 'turkiye', d);
    // الفجر ببغداد قبل الفجر بإسطنبول بالوقت الحقيقي
    expect(
      baghdad[PrayerName.fajr]!.toUtc().isBefore(
        istanbul[PrayerName.fajr]!.toUtc(),
      ),
      isTrue,
    );
    // وكل مدينة تطلع بساعتها المحلية، باليوم الصح
    expect(baghdad[PrayerName.fajr]!.timeZoneOffset, const Duration(hours: 3));
    expect(istanbul[PrayerName.fajr]!.timeZoneOffset, const Duration(hours: 3));
    expect(istanbul[PrayerName.fajr]!.day, 22);
  });
}
