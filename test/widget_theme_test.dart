import 'dart:io';

import 'package:aljoodi/data/widget_themes.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:aljoodi/services/widget_service.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// ملاحظة أحمد: الويدجت بلون واحد بس، ويريد ألوان أكثر، وقفل الشاشة
/// ويا الويدجت بنفس المكان، وساعة بقفل الشاشة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  test('ألوان الويدجت: نفس المفاتيح بالأندرويد، وكل لون إله اسم', () {
    final kt = File(
      'android/app/src/main/kotlin/com/aljoodi/app/WidgetTheme.kt',
    ).readAsStringSync();
    expect(kWidgetThemes.length, greaterThanOrEqualTo(6));
    for (final t in kWidgetThemes) {
      expect(kt.contains('"${t.key}" to WidgetTheme('), isTrue, reason: t.key);
      for (final l in kLanguages) {
        expect(
          Strings.get(l.code, 'wtheme_${t.key}'),
          isNot('wtheme_${t.key}'),
        );
      }
    }
    for (final m in RegExp(r'R\.drawable\.(\w+)').allMatches(kt)) {
      expect(
        File('android/app/src/main/res/drawable/${m[1]}.xml').existsSync(),
        isTrue,
        reason: m[1],
      );
    }
    expect(widgetThemeOf('nothing').key, 'warm');
  });

  test(
    'اللون المختار ينحفظ ويروح للويدجت، والساعة بالقفل أول مرة شغالة',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final s = SettingsService(prefs);
      expect(s.widgetTheme, 'warm');
      // الأصل أرقام واضحة، والساعة اختيار
      expect(s.lockClock, isFalse);
      expect(s.lockTimesOn, isFalse);
      final key = s.notificationKey;
      await s.setWidgetTheme('night');
      await s.setExtras(lockClockOn: true);
      final s2 = SettingsService(prefs);
      expect(s2.widgetTheme, 'night');
      expect(s2.lockClock, isTrue);
      expect(s2.notificationKey, isNot(key));
      expect(WidgetService.build(s2)['theme'], 'night');
    },
  );

  test('قفل الشاشة والساعة ينادون صور الساعة بالأندرويد بالمكانين', () {
    final main = File(
      'android/app/src/main/kotlin/com/aljoodi/app/MainActivity.kt',
    ).readAsStringSync();
    final bg = File(
      'android/app/src/main/kotlin/com/aljoodi/app/BackgroundRefresh.kt',
    ).readAsStringSync();
    expect(main.contains('"lockDials"'), isTrue);
    expect(bg.contains('"lockDials"'), isTrue);
    expect(main.contains('"pinClock"'), isTrue);
  });

  testWidgets('شاشة الويدجت: تختار لون، وتشغّل قفل الشاشة وتبين الساعة', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    await tester.binding.setSurfaceSize(const Size(420, 2600));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: WidgetScreen(),
          ),
        ),
      ),
    );
    // ١.١٥.١: بطاقة الشرح انشالت، والمربع أوقات الصلاة بس (الساعة بالقفل بس)
    expect(find.byKey(const ValueKey('widget_what')), findsNothing);
    expect(find.byKey(const ValueKey('home_box_times')), findsNothing);
    expect(find.byKey(const ValueKey('home_box_clock')), findsNothing);
    expect(find.byKey(const ValueKey('clock_style_card')), findsNothing);
    expect(find.byKey(const ValueKey('home_box_add')), findsOneWidget);
    expect(find.byKey(const ValueKey('widget_add_times')), findsNothing);
    expect(find.byKey(const ValueKey('widget_add_clock')), findsNothing);
    expect(WidgetService.build(s)['kind'], 'times');
    // قفل الشاشة مو بهاي الصفحة بعد
    expect(find.byKey(const ValueKey('lock_times_switch')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('wtheme_green')));
    await tester.pump();
    expect(s.widgetTheme, 'green');
    // صفحة قفل الشاشة لوحدها
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: LockSettingsScreen(),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('home_box_add')), findsNothing);
    expect(find.byKey(const ValueKey('lock_clock_switch')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('lock_times_switch')));
    await tester.pump();
    expect(s.lockTimesOn, isTrue);
    expect(find.byKey(const ValueKey('lock_clock_switch')), findsOneWidget);
    // اختيارات ساعة القفل (أندرويد) تظهر بس لما الساعة مختارة، ومفصولة عن المربع
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await tester.binding.setSurfaceSize(const Size(420, 6000));
    await tester.pump();
    expect(find.byKey(const ValueKey('lock_dial_style_card')), findsNothing);
    tester
        .widget<ChoiceChip>(find.byKey(const ValueKey('lock_face_clock')))
        .onSelected!(true);
    await tester.pump();
    expect(find.byKey(const ValueKey('lock_dial_style_card')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('lockdial_theme_night')));
    await tester.tap(find.byKey(const ValueKey('lockdial_theme_night')));
    await tester.pump();
    expect(s.lockDialTheme, 'night');
    expect(s.widgetTheme, 'green');
  });
}
