import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/utils/arabic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// أحمد ٢٥ ك١: «اهم شي بقفل الشاشة الاوقات يطابق الاوقات مع البرنامج وما
/// الصلاة لي باعلا فقل الشاشة». شاشة القفل والرئيسية من نفس الحساب
/// (المدينة، الطريقة، تعديل الدقائق)، بكل التصاميم وبكل ساعات اليوم.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
  });

  final timeRe = RegExp(r'[٠-٩]{1,2}:[٠-٩]{2} [صم]');

  Future<SettingsService> settings() async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedOffered': true,
      // تعديل مثل تعديله: الظهر +٤ (أذان الجامع)، والمغرب -١
      'offsets': jsonEncode({
        'fajr': 0,
        'sunrise': 0,
        'dhuhr': 4,
        'asr': 0,
        'maghrib': -1,
        'isha': 0,
      }),
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  Future<Set<String>> shown(
    WidgetTester t,
    SettingsService s,
    Widget page,
  ) async {
    t.view.physicalSize = const Size(360 * 3, 760 * 3);
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: page),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    final out = <String>{};
    for (final e in find.byType(Text).evaluate()) {
      final w = e.widget as Text;
      final txt = w.data ?? w.textSpan?.toPlainText() ?? '';
      out.addAll(timeRe.allMatches(txt).map((m) => m.group(0)!));
    }
    for (final e in find.byType(RichText).evaluate()) {
      final txt = (e.widget as RichText).text.toPlainText();
      out.addAll(timeRe.allMatches(txt).map((m) => m.group(0)!));
    }
    return out;
  }

  testWidgets(
    'كل التصاميم وكل الساعات: نفس أوقات الرئيسية ونفس الصلاة الجاية',
    (t) async {
      addTearDown(t.view.reset);
      addTearDown(() => PrayerService.debugNow = null);
      final s = await settings();
      final d = PrayerService.now();
      final samples = <DateTime>[
        for (var h = 0; h < 24; h++) DateTime(d.year, d.month, d.day, h, 30),
      ];
      // حواف: قبل الأذان بثانية وبعده بثانية، لكل صلاة
      PrayerService.debugNow = DateTime(d.year, d.month, d.day, 12);
      final day = PrayerService.today(s);
      for (final p in PrayerName.values) {
        final at = day.times[p]!;
        samples.add(at.subtract(const Duration(seconds: 1)));
        samples.add(at.add(const Duration(seconds: 1)));
      }
      var checked = 0;
      for (final when in samples) {
        PrayerService.debugNow = DateTime(
          when.year,
          when.month,
          when.day,
          when.hour,
          when.minute,
          when.second,
        );
        final today = PrayerService.today(s);
        final next = PrayerService.next(s);
        final tomorrowFajr = PrayerService.forDate(
          DateTime(when.year, when.month, when.day + 1),
          s,
        ).times[PrayerName.fajr]!;
        final allowed = {
          for (final x in today.times.values) Arabic.time12(x),
          Arabic.time12(tomorrowFajr),
          Arabic.time12(PrayerService.now()),
        };
        final home = await shown(t, s, HomeScreen(onOpenTab: (_) {}));
        // الرئيسية تبين الصلاة الجاية بنفس الوقت
        expect(home, contains(Arabic.time12(next.time)), reason: '$when home');
        for (final style in LockStyle.all) {
          await s.setLockScreen(style: style.id);
          final lock = await shown(t, s, const LockScreenPage());
          // الصلاة الجاية بأعلى القفل = نفس الرئيسية
          expect(
            lock,
            contains(Arabic.time12(next.time)),
            reason: '$when ${style.id} next',
          );
          // وكل وقت بالقفل من نفس أوقات الرئيسية (ولا وقت ثاني)
          expect(
            lock.difference(allowed),
            isEmpty,
            reason: '$when ${style.id}: ${lock.difference(allowed)}',
          );
          checked++;
        }
      }
      expect(checked, samples.length * LockStyle.all.length);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
    },
  );

  test(
    'إشعار الصلاة الجاية فوق القفل يتحدّث أول ما التطبيق يكتب أوقات جديدة',
    () {
      final w = File(
        'android/app/src/main/kotlin/com/aljoodi/app/PrayerWidget.kt',
      ).readAsStringSync();
      expect(w.contains('LockScreenService.timesChanged()'), isTrue);
      final l = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockScreen.kt',
      ).readAsStringSync();
      expect(l.contains('fun timesChanged()'), isTrue);
      expect(l.contains('instance = this'), isTrue);
      // الإشعار يقرا نفس أوقات الويدجت اللي يكتبها التطبيق من نفس الحساب
      final ws = File('lib/services/widget_service.dart').readAsStringSync();
      expect(ws.contains('PrayerService.forDate(day, s)'), isTrue);
      expect(ws.contains('Arabic.time12(d)'), isTrue);
    },
  );
}
