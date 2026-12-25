// 1.14.3: فحص بالضغط لكل شي جديد (أحمد ٢٥ ك١: «اهم شي مابي اغلاط»)
import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/services/alert_sounds.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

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
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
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

  test('تسع تصاميم، والأصلي هو الافتراضي', () async {
    expect(LockStyle.all.map((e) => e.id).toList(), [
      'classic',
      'youth',
      'men',
      'women',
      'neon',
      'gold',
      'day',
      'glass',
      'soft',
    ]);
    final s = await settingsWith({});
    expect(s.lockScreenStyle, 'classic');
    for (final st in LockStyle.all) {
      final name = kStringsAr['lockscreen_style_${st.id}'];
      expect(name, isNotNull, reason: st.id);
      expect(name!.contains('گ') || name.contains('چ'), isFalse);
    }
  });

  testWidgets('كل تصميم: الساعة تنرسم، والمسبحة تعدّ بالدكّة، بلا أخطاء', (
    t,
  ) async {
    for (final st in LockStyle.all) {
      final s = await settingsWith({'lockScreenStyle': st.id});
      await pump(t, s, const LockScreenPage());
      expect(find.byKey(ValueKey('lock_style_${st.id}')), findsOneWidget);
      expect(find.text(kStringsAr['lock_next_title']!), findsOneWidget);
      expect(t.takeException(), isNull, reason: '${st.id} clock');
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pumpAndSettle();
      final before = s.tasbeehCount('subhan');
      await t.tap(find.byKey(const ValueKey('lock_tasbeeh')));
      await t.pump();
      expect(s.tasbeehCount('subhan'), before + 1, reason: st.id);
      expect(t.takeException(), isNull, reason: '${st.id} tasbeeh');
    }
  });

  testWidgets('«مربعات»: العداد بالعربي الساعة يمين، والأزرار تفتح قسمها', (
    t,
  ) async {
    final s = await settingsWith({'lockScreenStyle': 'soft'});
    var opened = 0;
    await pump(t, s, LockScreenPage(onOpenApp: () => opened++));
    final h = t.getCenter(find.text(kStringsAr['soft_hours']!));
    final sec = t.getCenter(find.text(kStringsAr['soft_seconds']!));
    expect(h.dx > sec.dx, isTrue, reason: 'الساعة يمين الثانية');
    for (final sec in ['quran', 'tasbeeh', 'qibla', 'adhkar']) {
      await t.tap(find.byKey(ValueKey('soft_q_$sec')));
      await t.pump();
      expect(await s.takeLockOpen(), sec);
    }
    expect(opened, 4);
    expect(find.byKey(const ValueKey('soft_sunrise_card')), findsOneWidget);
    expect(find.byKey(const ValueKey('soft_prayers')), findsOneWidget);
  });

  testWidgets('الإعدادات: اختيار التصميم يتغيّر بالضغط', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('aljoodi/lock_screen'),
      (c) async => true,
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('aljoodi/lock_screen'),
        null,
      ),
    );
    final s = await settingsWith({'lockScreenOn': true});
    await pump(
      t,
      s,
      const Scaffold(body: SingleChildScrollView(child: LockScreenCard())),
    );
    for (final st in LockStyle.all.reversed) {
      final chip = find.byKey(ValueKey('lockscreen_style_${st.id}'));
      await t.ensureVisible(chip);
      await t.tap(chip);
      await t.pump();
      expect(s.lockScreenStyle, st.id);
    }
  });

  test('الأذانين الجداد: الاسم والبلد، وأذان الفجر للفجر بس', () {
    final ids = MediaConfig.adhanVoices.map((v) => v.id).toList();
    expect(ids, containsAll(['fajr_besim', 'asim']));
    AlertSounds.missingBuiltIn = {};
    final besim = AlertSounds.adhanVoices.firstWhere(
      (a) => a.file == 'adhan_besim',
    );
    expect(besim.fajrOnly, isTrue);
    expect(besim.nameAr.contains('بسيم عزمي'), isTrue);
    expect(besim.nameAr.contains('السويد'), isTrue);
    final asim = AlertSounds.adhanVoices.firstWhere(
      (a) => a.file == 'adhan_asim',
    );
    expect(asim.fajrOnly, isFalse);
    expect(asim.nameAr.contains('عاصم جاويد'), isTrue);
    // ولا مذهب بالأسماء
    for (final v in MediaConfig.adhanVoices) {
      expect(RegExp('سني|شيعي|سنة|شيعة').hasMatch(v.nameAr), isFalse);
    }
  });

  testWidgets('خط مكبّر (كبار السن): كل التصاميم بلا نقص', (t) async {
    for (final st in LockStyle.all) {
      final s = await settingsWith({'lockScreenStyle': st.id});
      t.view.physicalSize = const Size(360 * 3, 720 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 720),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: const LockScreenPage(),
              ),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(t.takeException(), isNull, reason: '${st.id} clock');
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: '${st.id} tasbeeh');
    }
  });
}
