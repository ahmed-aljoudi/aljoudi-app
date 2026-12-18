// التقويم الرسمي بالعراق: لازم يطابق مواقيت بغداد المنشورة رسمياً بالدقيقة
// (منشورة يوم الجمعة ١٨ كانون الأول ٢٠٢٦: الفجر ٥:٣٢، الشروق ٧:٠٠،
// الظهر ١٢:٠٤، العصر ٢:٤٣، المغرب ٥:٠١، العشاء ٦:٢١)
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:aljoodi/config/app_config.dart';
import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/settings_service.dart';

String _hm(tz.TZDateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('official Iraq timetable matches Baghdad 2026-12-18 exactly', () {
    final got = PrayerService.compute(
      DateTime(2026, 12, 18),
      lat: 33.3152,
      lng: 44.3661,
      params: PrayerService.paramsFor(methodKey: 'iraq', lat: 33.3152),
      loc: tz.getLocation('Asia/Baghdad'),
    );
    expect(
      [for (final p in PrayerName.values) _hm(got[p]!)],
      ['05:32', '07:00', '12:04', '14:43', '17:01', '18:21'],
    );
  });

  test('manual minute adjustments still apply on top of the official one', () {
    final got = PrayerService.compute(
      DateTime(2026, 12, 18),
      lat: 33.3152,
      lng: 44.3661,
      params: PrayerService.paramsFor(
        methodKey: 'iraq',
        lat: 33.3152,
        offsets: const {'dhuhr': 2},
      ),
      loc: tz.getLocation('Asia/Baghdad'),
    );
    expect(_hm(got[PrayerName.dhuhr]!), '12:06');
  });

  test('Iraq is the default; other countries keep their own method', () {
    expect(AppConfig.defaultCalcMethod, 'iraq');
    expect(SettingsService.defaultMethodFor(null), 'iraq');
    expect(
      SettingsService.defaultMethodFor(
        const City('الموصل', 36.34, 43.13, 'Mosul'),
      ),
      'iraq',
    );
    expect(
      SettingsService.defaultMethodFor(
        const City(
          'القاهرة',
          30.04,
          31.23,
          'Cairo',
          timeZone: 'Africa/Cairo',
          country: 'EG',
        ),
      ),
      'egyptian',
    );
    expect(
      SettingsService.defaultMethodFor(
        const City(
          'Berlin',
          52.52,
          13.40,
          'Berlin',
          timeZone: 'Europe/Berlin',
          country: 'DE',
        ),
      ),
      'mwl',
    );
    expect(kCalcMethods.first.key, 'iraq');
  });
}
