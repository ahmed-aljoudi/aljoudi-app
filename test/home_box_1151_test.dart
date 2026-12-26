import 'dart:io';

import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/widget_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  test('١.١٥.١: مربع واحد بالشاشة الرئيسية، يبيّن الأوقات أو الساعة', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.homeBoxKindSaved, isFalse);
    // قبل ما يختار ما نرسل شكل (المربع يبقى مثل ما انضاف)
    expect(WidgetService.build(s).containsKey('kind'), isFalse);
    await s.setHomeBoxKind('clock');
    expect(WidgetService.build(s)['kind'], 'clock');
    await s.setHomeBoxKind('nonsense');
    expect(s.homeBoxKind, 'clock');
    await s.setHomeBoxKind('times');
    expect(WidgetService.build(s)['kind'], 'times');
  });

  test('الأندرويد: كل مربع (أوقات أو ساعة) يرسم حسب الاختيار نفسه', () {
    const dir = 'android/app/src/main/kotlin/com/aljoodi/app';
    final w = File('$dir/PrayerWidget.kt').readAsStringSync();
    final c = File('$dir/PrayerClockWidget.kt').readAsStringSync();
    final m = File('$dir/MainActivity.kt').readAsStringSync();
    expect(w.contains('fun boxKind(ctx: Context): String'), isTrue);
    expect(w.contains('PrayerClockWidget.clockViews(ctx, mgr, id)'), isTrue);
    expect(c.contains('PrayerWidget.timesViews(ctx, mgr, id)'), isTrue);
    expect(c.contains('fun clockViews('), isTrue);
    expect(m.contains('"homeBoxes"'), isTrue);
  });
}
