import 'dart:io';

import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/widget_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  test('١.١٥.١: مربع الشاشة الرئيسية أوقات الصلاة بس', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(WidgetService.build(s)['kind'], 'times');
  });

  test('١.١٥.١: ساعة قفل الشاشة مفصولة عن المربع', () async {
    SharedPreferences.setMockInitialValues({
      'clockStyle': 'hourglass',
      'widgetTheme': 'green',
      'widgetSize': 'xl',
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    // قبل أي تغيير: ساعة القفل تبقى مثل ما جانت
    expect(s.lockDialStyle, 'hourglass');
    expect(s.lockDialTheme, 'green');
    expect(s.lockDialSize, 'xl');
    // يغيّر المربع: ساعة القفل ما تتغيّر
    await s.setWidgetTheme('night');
    await s.setWidgetSize('normal');
    await s.setClock(style: 'ring');
    expect(s.lockDialTheme, 'green');
    expect(s.lockDialSize, 'xl');
    expect(s.lockDialStyle, 'hourglass');
    // يغيّر ساعة القفل: المربع ما يتغيّر
    final key = s.notificationKey;
    await s.setLockDial(style: 'digital', theme: 'gold', size: 'large');
    expect(s.lockDialStyle, 'digital');
    expect(s.lockDialTheme, 'gold');
    expect(s.lockDialSize, 'large');
    expect(s.widgetTheme, 'night');
    expect(s.widgetSize, 'normal');
    expect(s.clockStyle, 'ring');
    expect(s.notificationKey, isNot(key));
    // «علامة الصلاة» انشالت: نقطة دائمًا
    expect(s.clockMarker, 'dot');
    expect(s.lockDialMarker, 'dot');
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
