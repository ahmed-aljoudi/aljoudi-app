import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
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
      expect(s.lockTimesShown, isFalse);
    },
  );
}
