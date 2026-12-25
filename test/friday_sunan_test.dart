import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/data/friday_sunan.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/friday/friday_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// «سنن يوم الجمعة»: الوقت من مغرب الخميس لمغرب الجمعة، العلامات تتصفّر كل جمعة
void main() {
  setUpAll(tzdata.initializeTimeZones);

  // مغرب ثابت الساعة ٥ حتى نفحص الحدود
  DateTime maghrib(DateTime d) => DateTime(d.year, d.month, d.day, 17);

  test('وقت الجمعة يبدي مغرب الخميس ويخلص مغرب الجمعة', () {
    // ١٧ كانون الأول ٢٠٢٦ خميس
    expect(DateTime(2026, 12, 17).weekday, DateTime.thursday);
    final before = FridayWindow.of(DateTime(2026, 12, 17, 16, 59), maghrib);
    expect(before.active, isFalse);
    expect(before.key, '2026-12-18');

    final night = FridayWindow.of(DateTime(2026, 12, 17, 17, 0), maghrib);
    expect(night.active, isTrue);
    expect(night.key, '2026-12-18');
    expect(night.start, DateTime(2026, 12, 17, 17));
    expect(night.end, DateTime(2026, 12, 18, 17));

    final day = FridayWindow.of(DateTime(2026, 12, 18, 13), maghrib);
    expect(day.active, isTrue);
    expect(day.key, '2026-12-18');

    final after = FridayWindow.of(DateTime(2026, 12, 18, 17, 1), maghrib);
    expect(after.active, isFalse);
    expect(after.key, '2026-12-25');

    final sat = FridayWindow.of(DateTime(2026, 12, 19, 9), maghrib);
    expect(sat.active, isFalse);
    expect(sat.key, '2026-12-25');
    // آخر الشهر/السنة
    expect(
      FridayWindow.of(DateTime(2026, 12, 31, 18), maghrib).key,
      '2027-01-01',
    );
  });

  test('آية الجمعة نفس نص المصحف حرف بحرف', () {
    final q = jsonDecode(File('assets/data/quran.json').readAsStringSync());
    final ayah = QuranService.joinMarks(
      (q['surahs'][61]['verses'] as List)[8] as String,
    );
    final item = kFridaySunan.firstWhere((x) => x.id == 'jumuah');
    expect(item.proofs.single.text, ayah);
  });

  test('كل سنّة الها اسم ووصف بكل اللغات، ومصدر، ومرتبة بالوقت', () {
    final ids = kFridaySunan.map((x) => x.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final x in kFridaySunan) {
      expect(x.proofs, isNotEmpty);
      for (final p in x.proofs) {
        expect(p.source.trim(), isNotEmpty, reason: x.id);
      }
      for (final lang in const ['ar', 'en', 'tr', 'ckb']) {
        for (final k in [x.titleKey, x.descKey]) {
          expect(Strings.get(lang, k), isNot(k), reason: '$lang $k');
        }
      }
    }
    for (var i = 1; i < kFridaySunan.length; i++) {
      expect(
        kFridaySunan[i].phase.index >= kFridaySunan[i - 1].phase.index,
        isTrue,
        reason: kFridaySunan[i].id,
      );
    }
  });

  test('العلامات تنحفظ للجمعة نفسها وترجع فاضية بالجمعة الجاية', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await s.toggleFriday('2026-12-18', 'kahf');
    await s.toggleFriday('2026-12-18', 'ghusl');
    expect(s.fridayDoneFor('2026-12-18'), ['kahf', 'ghusl']);
    await s.toggleFriday('2026-12-18', 'ghusl');
    expect(s.fridayDoneFor('2026-12-18'), ['kahf']);
    expect(s.fridayDoneFor('2026-12-25'), isEmpty);
    final again = SettingsService(await SharedPreferences.getInstance());
    expect(again.fridayDoneFor('2026-12-18'), ['kahf']);
  });

  Future<SettingsService> pump(WidgetTester tester, DateTime now) async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: FridayScreen(now: now),
          ),
        ),
      ),
    );
    await tester.pump();
    return s;
  }

  testWidgets('يوم الجمعة: تأشّر على سنّة فيزيد العدد', (tester) async {
    final s = await pump(tester, DateTime(2026, 12, 18, 10));
    expect(find.text('٠ من ١٤'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('fri_salawat')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.pump();
    expect(s.fridayDoneFor('2026-12-18'), ['salawat']);
    expect(find.text('١ من ١٤'), findsOneWidget);
  });

  testWidgets('باقي الأيام: العلامات ما تشتغل وتطلع ملاحظة', (tester) async {
    final s = await pump(tester, DateTime(2026, 12, 20, 10));
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('fri_salawat')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.pump();
    expect(s.fridayDone, isEmpty);
    expect(
      find.text('تعمل العلامات من مغرب الخميس إلى مغرب الجمعة'),
      findsOneWidget,
    );
  });
}
