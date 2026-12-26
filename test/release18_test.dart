import 'dart:io';

import 'package:aljoodi/data/widget_themes.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/widget_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// ملاحظات أحمد بعد تجربة 1.7.0 (٢١ ك١): إيقاف الأذان بالأزرار،
/// ساعة المواقيت بأشكال وألوان، تضوي قبل الأذان، و«قيّم الجودي».
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  String kt(String f) =>
      File('android/app/src/main/kotlin/com/aljoodi/app/$f').readAsStringSync();

  test('الخيارات الجديدة كلها مطفية بالبداية وتنحفظ', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.adhanButtonsStop, isFalse);
    expect(s.beforeWake, isFalse);
    expect(s.clockStyle, 'ring');
    expect(s.clockMarker, 'dot');
    final key = s.notificationKey;
    await s.setAdhanButtonsStop(true);
    await s.setClock(style: 'classic', marker: 'star');
    await s.setClock(style: 'nonsense');
    expect(s.clockStyle, 'classic');
    expect(s.clockMarker, 'dot'); // ١.١٥.١: علامة الصلاة انشالت، نقطة دائمًا
    expect(s.notificationKey, isNot(key));
    final w = WidgetService.build(s);
    expect(w['clock'], 'classic');
    expect(w['marker'], 'dot');
  });

  test('الأذان من التطبيق: خدمة ومستقبل بالأندرويد، والأزرار توقفه', () {
    final m = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(m, contains('android:name=".AdhanService"'));
    expect(m, contains('android:name=".AdhanReceiver"'));
    expect(m, contains('com.aljoodi.app.ADHAN_FIRE'));
    expect(m.contains('USE_FULL_SCREEN_INTENT'), isFalse);
    final a = kt('AdhanPlayer.kt');
    expect(a, contains('VolumeProvider'));
    expect(a, contains('ACTION_SCREEN_ON'));
    expect(a, contains('ACTION_SCREEN_OFF'));
    expect(a, contains('fun fallback'));
    expect(kt('MainActivity.kt'), contains('"setAdhanAlarms"'));
    expect(kt('BackgroundRefresh.kt'), contains('"setAdhanAlarms"'));
  });

  test('ساعة المواقيت: ٣ أشكال و٣ علامات و١٢ لون بالمكانين', () {
    final c = kt('PrayerClockWidget.kt');
    for (final f in ['"digital"', 'classic', '"star"', '"bar"']) {
      expect(c, contains(f));
    }
    expect(kWidgetThemes.length, 12);
    final w = kt('WidgetTheme.kt');
    for (final t in kWidgetThemes) {
      expect(w, contains('"${t.key}" to WidgetTheme('));
      expect(
        File(
          'android/app/src/main/res/drawable/${t.key == 'warm' ? 'widget_bg' : 'widget_bg_${t.key}'}.xml',
        ).existsSync(),
        isTrue,
        reason: t.key,
      );
    }
    expect(
      File(
        'android/app/src/main/res/layout/widget_clock.xml',
      ).readAsStringSync(),
      contains('@+id/clock_now'),
    );
  });

  testWidgets('١.١٥.١: شكل الساعة بصفحة قفل الشاشة بس، والعلامة انشالت', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'lockTimesOn': true,
      'lockFace': 'clock',
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(420, 2200));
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
    final chip = find.byKey(const ValueKey('lockdial_clock_digital'));
    expect(chip, findsOneWidget);
    tester.widget<ChoiceChip>(chip).onSelected!(true);
    await tester.pump();
    expect(s.lockDialStyle, 'digital');
    // ١.١٥.١: اختيار «علامة الصلاة» انشال
    expect(find.byKey(const ValueKey('marker_bar')), findsNothing);
    expect(s.clockMarker, 'dot');
  });

  test('كلمات النسخة الجاية بكل اللغات', () {
    for (final l in kLanguages) {
      for (final k in [
        'rate_app',
        'adhan_buttons_title',
        'before_wake_title',
        'clock_digital',
        'marker_star',
        'wtheme_maroon',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });

  test(
    'النصوص العربية بلا «گ» و«چ»: خط الواجهة ما بيه هالحرفين فينكتبن مقطوعات',
    () {
      for (final f in [
        'lib/l10n/strings_ar.dart',
        'lib/l10n/strings_core_ar.dart',
        'lib/data/fasting_data.dart',
      ]) {
        final bad = File(f)
            .readAsLinesSync()
            .where((l) => !l.trimLeft().startsWith('//'))
            .where((l) => l.contains('گ') || l.contains('چ'));
        expect(bad, isEmpty, reason: f);
      }
    },
  );
}
