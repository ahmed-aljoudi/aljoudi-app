import 'dart:io';

import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/services/feel_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// «شاشة الجودي» فوق قفل الموبايل
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
  });

  Future<SettingsService> settingsWith(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  Future<void> pump(WidgetTester t, SettingsService s, Widget child) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: child),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
  }

  testWidgets('الأشكال الثلاثة تنرسم، والصلاة القادمة كبيرة', (t) async {
    for (final f in LockScreenPage.faces) {
      final s = await settingsWith({'lockScreenFace': f});
      await pump(t, s, const LockScreenPage());
      expect(find.byKey(ValueKey('lock_$f')), findsOneWidget, reason: f);
      expect(find.text(kStringsAr['lock_next_title']!), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('سحبة لفوق تسكّر الشاشة', (t) async {
    final s = await settingsWith({});
    var closed = 0;
    await pump(t, s, LockScreenPage(onClose: () => closed++));
    await t.drag(find.byType(PageView), const Offset(0, -300));
    await t.pump();
    expect(closed, 1);
  });

  testWidgets('المسبحة بقفل الشاشة تعدّ بنفس عدّاد التطبيق', (t) async {
    final s = await settingsWith({'tasbeehLook': 'amber'});
    await pump(t, s, const LockScreenPage());
    await t.tap(find.byKey(const ValueKey('lock_switch_page')));
    await t.pumpAndSettle();
    final before = s.tasbeehCount('subhan');
    await t.tap(find.byKey(const ValueKey('lock_tasbeeh')));
    await t.pump();
    expect(s.tasbeehCount('subhan'), before + 1);
  });

  testWidgets('الإعداد: بدون الإذن يفتح صفحة الإذن وما يشتغل', (t) async {
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('aljoodi/lock_screen'),
      (c) async {
        calls.add(c.method);
        return c.method == 'canOverlay' ? false : true;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('aljoodi/lock_screen'),
        null,
      ),
    );
    final s = await settingsWith({});
    await pump(
      t,
      s,
      const Scaffold(body: SingleChildScrollView(child: LockScreenCard())),
    );
    await t.tap(find.byKey(const ValueKey('lock_screen_switch')));
    await t.pump();
    expect(calls, contains('openOverlaySettings'));
    expect(s.lockScreenOn, isFalse);
  });

  test(
    'لما شاشة الجودي شغالة، إشعار الأوقات العادي يختفي (ما يطلع مرتين)',
    () async {
      final s = await settingsWith({'lockTimesOn': true});
      expect(s.lockTimesShown, isTrue);
      await s.setLockScreen(on: true);
      // ١.١٥.٠: «شاشة الجودي» مؤجلة، فإشعار الأوقات يبقى (ما ينطفي بلا بديل)
      expect(s.lockTimesShown, AppConfig.lockScreenFeature ? isFalse : isTrue);
    },
  );

  test(
    '١.١٥.١: «شاشة الجودي» رجعت: بالـManifest ويا إذنيها، والكود شغّال',
    () async {
      expect(AppConfig.lockScreenFeature, isTrue);
      final m = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      for (final k in [
        'android:name=".LockActivity"',
        'android:name=".LockScreenService"',
        'android:name=".LockScreenReceiver"',
        'SYSTEM_ALERT_WINDOW"/>',
        'FOREGROUND_SERVICE_SPECIAL_USE"/>',
        'android:foregroundServiceType="specialUse"',
      ]) {
        expect(m.contains(k), isTrue, reason: k);
      }
      final kt = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
      ).readAsStringSync();
      expect(kt.contains('const val FEATURE = true'), isTrue);
      // تشغيلها يبقى محفوظ ولا ينطفي وحده
      final s = await settingsWith({'lockScreenOn': true});
      await s.dropLockScreenIfOff();
      expect(s.lockScreenOn, isTrue);
    },
  );

  // 1.10.3: محرّك شاشة القفل ما يسجّل كل الإضافات (مشغّل التلاوة بالخلفية
  // بمحرّكين بنفس العملية كان يعلّك التطبيق عند الفتح)
  test('lock engine registers only the plugins it needs', () {
    final kt = File(
      'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
    ).readAsStringSync();
    expect(kt.contains('FlutterEngine(app, null, false)'), isTrue);
    expect(kt.contains('e.plugins.add(SharedPreferencesPlugin())'), isTrue);
    expect(RegExp(r'FlutterEngine\(app\)').hasMatch(kt), isFalse);
    expect(kt.contains('GeneratedPluginRegistrant'), isFalse);
    expect(kt.contains('provideFlutterEngine'), isTrue);
  });

  test('app start never waits forever on the player', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(
      main.contains('PlayerService.init().timeout(const Duration(seconds: 6))'),
      isTrue,
    );
  });

  // 1.10.3: الويدجت يتحدّث بوقت الصلاة بالضبط (العدّاد ما يكمل بالسالب)
  test('widgets refresh exactly at prayer time', () {
    final w = File(
      'android/app/src/main/kotlin/com/aljoodi/app/PrayerWidget.kt',
    ).readAsStringSync();
    final c = File(
      'android/app/src/main/kotlin/com/aljoodi/app/PrayerClockWidget.kt',
    ).readAsStringSync();
    expect(
      w.contains('setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP'),
      isTrue,
    );
    expect(
      c.contains('PrayerWidget.setRefreshAlarm(ctx, am, next, pi)'),
      isTrue,
    );
    expect(w.contains('+ 30_000'), isFalse);
    expect(c.contains('+ 30_000'), isFalse);
  });

  testWidgets('تصفير مسبحة القفل: ضغطة وتأكيد، والمجموع يبين مرة وحدة', (
    t,
  ) async {
    final s = await settingsWith({
      'tasbeehLook': 'amber',
      'tasbeeh_subhan': 131,
    });
    await pump(t, s, const LockScreenPage());
    await t.tap(find.byKey(const ValueKey('lock_switch_page')));
    await t.pumpAndSettle();
    if (s.tasbeehCount('subhan') == 0) {
      for (var i = 0; i < 5; i++) {
        await t.tap(find.byKey(const ValueKey('lock_tasbeeh')));
        await t.pump();
      }
    }
    final before = s.tasbeehCount('subhan');
    expect(before, greaterThan(0));
    expect(
      find.textContaining('/ ${kStringsAr['tasbeeh_total']}'),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('lock_tasbeeh_total')), findsOneWidget);
    // بس عدّاد ومجموع: بدون «/ ٣٣»
    expect(find.textContaining('/'), findsNothing);
    // الضغطة الأولى تفتح التأكيد بس، ما تصفّر
    await t.tap(find.byKey(const ValueKey('lock_tasbeeh_reset')));
    await t.pumpAndSettle();
    expect(s.tasbeehCount('subhan'), before);
    await t.tap(find.text('صفّر'));
    await t.pumpAndSettle();
    expect(s.tasbeehCount('subhan'), 0);
    expect(t.takeException(), isNull);
  });

  test(
    'lock screen engine answers the tasbeeh sound and vibration channel',
    () {
      final kt = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
      ).readAsStringSync();
      final lock = kt.substring(kt.indexOf('class LockActivity'));
      expect(lock.contains('"aljoodi/system"'), isTrue);
      expect(lock.contains('"beadClick"'), isTrue);
      expect(lock.contains('"feel"'), isTrue);
    },
  );

  testWidgets(
    'مسبحة القفل: طقّة الخرزة شغّالة من الأساس وتطفّى من نفس الشاشة',
    (t) async {
      FeelService.debugLog = [];
      addTearDown(() => FeelService.debugLog = null);
      final s = await settingsWith({'lockScreenOn': true});
      expect(s.beadSound, 'off');
      expect(s.lockTasbeehBead, 'wood');
      await pump(t, s, const LockScreenPage());
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('lock_tasbeeh')));
      await t.pump();
      expect(FeelService.debugLog, contains('click'));
      await t.tap(find.byKey(const ValueKey('lock_tasbeeh_sound')));
      await t.pumpAndSettle();
      expect(s.lockTasbeehSound, isFalse);
      FeelService.debugLog!.clear();
      await t.tap(find.byKey(const ValueKey('lock_tasbeeh')));
      await t.pump();
      expect(FeelService.debugLog, isNot(contains('click')));
      expect(t.takeException(), isNull);
    },
  );
}
