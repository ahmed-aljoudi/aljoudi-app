import 'dart:io';

import 'package:aljoodi/data/daily_duas.dart';
import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/goals/today_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/services/day_summary.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/widget_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// ملاحظات أحمد (٢٠ كانون الأول): ساعة وويدجت أكبر مع اختيار الحجم،
/// دعاء اليوم أكثر من دعاء، علامة إنجاز للقراءة، و«إنجاز اليوم» بنسبة.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  Future<SettingsService> fresh([Map<String, Object> v = const {}]) async {
    SharedPreferences.setMockInitialValues(v);
    return SettingsService(await SharedPreferences.getInstance());
  }

  group('حجم الويدجت والساعة', () {
    test('الافتراضي كبير، ينحفظ ويروح للأندرويد وصور قفل الشاشة', () async {
      final s = await fresh();
      expect(s.widgetSize, 'large');
      final key = s.notificationKey;
      await s.setWidgetSize('xl');
      await s.setWidgetSize('nonsense');
      expect(s.widgetSize, 'xl');
      expect(s.notificationKey, isNot(key));
      expect(WidgetService.build(s)['size'], 'xl');
      final s2 = SettingsService(await SharedPreferences.getInstance());
      expect(s2.widgetSize, 'xl');
    });

    test('الأندرويد يقرأ الحجم بالويدجت والساعة وصور القفل', () {
      String kt(String f) => File(
        'android/app/src/main/kotlin/com/aljoodi/app/$f',
      ).readAsStringSync();
      expect(kt('WidgetTheme.kt'), contains('"xl" ->'));
      expect(kt('PrayerWidget.kt'), contains('optString("size")'));
      expect(kt('PrayerWidget.kt'), contains('widget_prayer_tall'));
      expect(kt('PrayerClockWidget.kt'), contains('onAppWidgetOptionsChanged'));
      expect(kt('MainActivity.kt'), contains('argument<String>("size")'));
      expect(kt('BackgroundRefresh.kt'), contains('argument<String>("size")'));
      final tall = File(
        'android/app/src/main/res/layout/widget_prayer_tall.xml',
      ).readAsStringSync();
      for (var i = 0; i < 5; i++) {
        expect(tall, contains('@+id/n$i'));
        expect(tall, contains('@+id/t$i'));
        expect(tall, contains('@+id/c$i'));
      }
      expect(tall, contains('@+id/next_count'));
      expect(
        File(
          'android/app/src/main/res/layout/widget_prayer.xml',
        ).readAsStringSync(),
        contains('@+id/next_count'),
      );
      final styles = File(
        'android/app/src/main/res/values/widget_styles.xml',
      ).readAsStringSync();
      for (final st in ['WidgetRow', 'WidgetRowName', 'WidgetRowTime']) {
        expect(styles, contains('name="$st"'));
      }
      final info = File(
        'android/app/src/main/res/xml/prayer_clock_widget_info.xml',
      ).readAsStringSync();
      expect(info, contains('android:targetCellWidth="3"'));
      expect(info, contains('android:resizeMode="horizontal|vertical"'));
    });

    testWidgets('شاشة الويدجت: ثلاث أحجام ويختار منها', (tester) async {
      final s = await fresh();
      await tester.binding.setSurfaceSize(const Size(420, 1600));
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
      for (final k in SettingsService.widgetSizes) {
        expect(find.byKey(ValueKey('wsize_$k')), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('wsize_normal')));
      await tester.pump();
      expect(s.widgetSize, 'normal');
    });
  });

  test('دعاء اليوم: ثلاث أدعية مختلفة، أولها نفس دعاء اليوم', () {
    for (var i = 0; i < 400; i++) {
      final d = DateTime(2026, 1, 1).add(Duration(days: i));
      final list = duasForDate(d);
      expect(list.length, 3);
      expect(list.first, same(duaForDate(d)));
      expect(list.toSet().length, 3);
    }
  });

  group('إنجاز اليوم', () {
    test('يبدي من صفر، والنسبة تكبر ويا كل شي يسويه', () async {
      final s = await fresh({'goalsSelected': <String>[]});
      var d = DaySummary.of(s);
      expect(d.percent, 0);
      expect(d.messageKey, 'today_msg_0');
      expect(d.adhkar.length, kDayAdhkar.length);

      for (final p in kDayPrayers) {
        await s.togglePrayed(p);
      }
      d = DaySummary.of(s);
      expect(d.prayed.length, 5);
      expect(d.percent, 25); // الصلوات ربع النسبة

      await s.saveQuranRead(s.quranGoalMin * 60);
      d = DaySummary.of(s);
      expect(d.quranDone, isTrue);
      expect(d.percent, 50);

      await s.togglePrayed('fajr');
      expect(DaySummary.of(s).prayed, isNot(contains('fajr')));
      expect(s.dayPercents[SettingsService.dayKey(DateTime.now())], isNotNull);
    });

    test('المسبحة: الزيادة بس تنحسب، والاستغفار وحده', () async {
      final s = await fresh();
      await s.setTasbeehCount('subhan', 33);
      await s.setTasbeehCount('istighfar', 10);
      await s.setTasbeehCount('subhan', 0); // تصفير ما ينقص
      await s.setTasbeehCount('subhan', 5);
      expect(s.dhikrToday, 48);
      expect(s.istighfarToday, 10);
    });

    test('ما ينحسب شي من يوم ثاني', () async {
      final s = await fresh({
        'prayedDay': '2000-01-01',
        'prayedList': ['fajr'],
        'dhikrDay': '2000-01-01',
        'dhikrCount': 500,
      });
      expect(s.prayedToday(), isEmpty);
      expect(s.dhikrToday, 0);
    });

    testWidgets('الشاشة: يأشّر صلاة والنسبة تتغيّر', (tester) async {
      final s = await fresh({'language': 'ar'});
      await tester.binding.setSurfaceSize(const Size(420, 2200));
      await tester.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: TodayScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('today_msg')), findsOneWidget);
      final chip = find.byKey(const ValueKey('prayed_fajr'));
      expect(chip, findsOneWidget);
      tester.widget<FilterChip>(chip).onSelected!(true);
      await tester.pump();
      expect(s.prayedToday(), ['fajr']);
      expect(
        find.byKey(const ValueKey('today_adhkar_morning')),
        findsOneWidget,
      );
    });
  });

  test('بطاقة إنجاز اليوم بالرئيسية تنخفي من التخصيص، وكلماتها بكل اللغات', () {
    expect(kHomeCards, contains('card_today'));
    for (final l in kLanguages) {
      for (final k in [
        'home_card_today',
        'today_title',
        'today_quran_done',
        'today_msg_0',
        'today_msg_4',
        'today_private',
        'widget_size',
        'wsize_xl',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
    expect(
      Strings.get('en', 'today_title'),
      isNot(Strings.get('ar', 'today_title')),
    );
  });
}
