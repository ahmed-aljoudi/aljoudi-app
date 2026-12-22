import 'package:aljoodi/data/fasting_data.dart';
import 'package:aljoodi/screens/fasting/fasting_screen.dart';
import 'package:aljoodi/screens/fasting/hijri_calendar.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
  });

  test('day colours: white days, Arafah, Ashura, Ramadan, Eid', () {
    HijriCalendar h(int y, int m, int d) => HijriCalendar()
      ..hYear = y
      ..hMonth = m
      ..hDay = d;
    expect(hcalColor(h(1447, 8, 14)), HcalColors.white);
    expect(hcalColor(h(1447, 12, 9)), HcalColors.big);
    expect(hcalColor(h(1448, 1, 10)), HcalColors.big);
    expect(hcalColor(h(1447, 9, 14)), HcalColors.ramadan);
    expect(hcalColor(h(1447, 10, 1)), HcalColors.eid);
    expect(hcalColor(h(1447, 12, 11)), HcalColors.eid);
    expect(hcalColor(h(1447, 8, 5)), isNull);
  });

  Future<SettingsService> pump(
    WidgetTester t,
    Map<String, Object> prefs,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 2400));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: FastingScreen(),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    return s;
  }

  testWidgets(
    'the calendar shows the month, marks a make-up day and counts it down',
    (t) async {
      final s = await pump(t, {'qadaOwed': 3});
      expect(find.byKey(const Key('hijri_calendar')), findsOneWidget);
      expect(find.byKey(const Key('qada_card')), findsOneWidget);
      final now = PrayerService.now();
      final today = DateTime(now.year, now.month, now.day);
      final h = Fasting.hijri(today, s.hijriOffset)!;
      final cell = find.byKey(Key('hcal_day_${h.hDay}'));
      await t.ensureVisible(cell);
      await t.tap(cell);
      await t.pumpAndSettle();
      if (Fasting.forbidden(h)) return; // يوم عيد: ما يتعلّم
      await t.tap(find.byKey(const Key('fast_mark_q')));
      await t.pumpAndSettle();
      expect(s.fastLog[SettingsService.dayKey(today)], 'q');
      expect(s.qadaOwed, 2);
      expect(find.byKey(const Key('hcal_fasted_n')), findsOneWidget);
      // نشيل العلامة: يرجع اليوم للقضاء
      await t.tap(cell);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('fast_mark_q')));
      await t.pumpAndSettle();
      expect(s.fastLog.containsKey(SettingsService.dayKey(today)), isFalse);
      expect(s.qadaOwed, 3);
    },
  );

  testWidgets(
    'moving months changes the title, and qada steps stay at zero or more',
    (t) async {
      final s = await pump(t, {});
      final m0 = t.widget<Text>(find.byKey(const Key('hcal_month'))).data;
      await t.tap(find.byKey(const Key('hcal_next')));
      await t.pump();
      expect(
        t.widget<Text>(find.byKey(const Key('hcal_month'))).data,
        isNot(m0),
      );
      await t.tap(find.byKey(const Key('hcal_prev')));
      await t.pump();
      expect(t.widget<Text>(find.byKey(const Key('hcal_month'))).data, m0);
      await t.ensureVisible(find.byKey(const Key('qada_plus')));
      await t.tap(find.byKey(const Key('qada_plus')));
      await t.pump();
      expect(s.qadaOwed, 1);
      await t.tap(find.byKey(const Key('qada_minus')));
      await t.pump();
      expect(s.qadaOwed, 0);
    },
  );
}
