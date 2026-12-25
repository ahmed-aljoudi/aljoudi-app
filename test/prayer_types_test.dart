import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/data/prayer_types.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/prayer_times_screen.dart';
import 'package:aljoodi/screens/prayers/forbidden_times_screen.dart';
import 'package:aljoodi/screens/prayers/prayer_types_screen.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('كل صلاة إلها عنوان وسطر بكل اللغات، وكل دليل بمصدر', () {
    final ids = <String>{};
    for (final g in kPrayerGroups) {
      for (final lang in ['ar', 'en', 'tr', 'ckb']) {
        expect(Strings.get(lang, g.titleKey), isNot(g.titleKey));
      }
      for (final p in g.items) {
        expect(ids.add(p.id), isTrue, reason: 'مكرر ${p.id}');
        for (final lang in ['ar', 'en', 'tr', 'ckb']) {
          expect(Strings.get(lang, p.titleKey), isNot(p.titleKey));
          expect(Strings.get(lang, p.descKey), isNot(p.descKey));
        }
        for (final pr in p.proofs) {
          expect(pr.text.trim(), isNotEmpty);
          expect(pr.source.trim(), isNotEmpty, reason: p.id);
        }
      }
    }
    expect(ids.length, 27);
    for (final pr in [...kForbiddenProofs, kForbiddenFardProof]) {
      expect(pr.source, isNotEmpty);
    }
  });

  test('ما بيه ذكر لأي مذهب', () {
    final words = [
      'مذهب',
      'حنفي',
      'شافعي',
      'مالكي',
      'حنبلي',
      'سنة وشيعة',
      'جعفري',
    ];
    for (final g in kPrayerGroups) {
      for (final p in g.items) {
        for (final pr in p.proofs) {
          for (final w in words) {
            expect(pr.text.contains(w) || pr.source.contains(w), isFalse);
          }
        }
        for (final w in words) {
          expect(Strings.get('ar', p.descKey).contains(w), isFalse);
        }
      }
    }
  });

  test('أذكار بأعداد عظيمة: الصحيحة بس، وكلها بمصدر', () {
    final c = adhkarById('great_counts')!;
    expect(c.items.length, 4);
    for (final d in c.items) {
      expect(d.source, isNotEmpty);
      expect(d.text!.contains('أَسْتَغْفِرُ'), isFalse);
      expect(d.text!.contains('حَوْلَ'), isFalse);
    }
  });

  Future<SettingsService> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: child),
        ),
      ),
    );
    await tester.pump();
    return s;
  }

  testWidgets('الضحى تنفتح على دليلها، وتذكيرها بالإعدادات بس', (tester) async {
    final s = await pump(tester, const PrayerTypesScreen());
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pt_duha')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('pt_duha')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pt_duha')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('رواه مسلم (٧٢٠)', skipOffstage: false),
      findsOneWidget,
    );
    // تذكير الضحى مكانه بالإعدادات بس (مو هنا)
    expect(find.byKey(const ValueKey('pt_duha_remind')), findsNothing);
    expect(s.duhaOn, isFalse);
  });

  testWidgets('أوقات النهي: مطفية بالأصل، وتظهر بصفحة المواقيت من تشغّلها', (
    tester,
  ) async {
    final s = await pump(tester, const PrayerTimesScreen());
    expect(find.byKey(const ValueKey('forbidden_card')), findsNothing);
    await s.setForbidden(true);
    await tester.pump();
    expect(find.byKey(const ValueKey('forbidden_card')), findsOneWidget);
  });

  test('أوقات النهي بالترتيب الصحيح', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    final w = ForbiddenWindows.today(s);
    expect(w.riseEnd.isAfter(w.sunrise), isTrue);
    expect(w.zenithStart.isBefore(w.dhuhr), isTrue);
    expect(w.dhuhr.isBefore(w.maghrib), isTrue);
    expect(w.riseEnd.difference(w.sunrise).inMinutes, 15);
    expect(PrayerName.values.length, 6);
  });
}
