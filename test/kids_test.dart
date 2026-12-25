import 'dart:io';

import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/data/kids.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/kids/kids_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('كل كلمات ركن الأطفال موجودة بالأربع لغات', () {
    final src =
        File('lib/screens/kids/kids_screen.dart').readAsStringSync() +
        File('lib/data/kids.dart').readAsStringSync();
    final keys = <String>{
      for (final m in RegExp(r"'(kid_[a-z0-9_]+)'").allMatches(src))
        m.group(1)!,
      for (final x in [...kWuduSteps, ...kPrayerSteps]) x.key,
      for (final d in kKidDuas) d.key,
      for (final x in kKidStars) 'kid_s_${x.$1}',
      for (final x in KidsScreen.sections) 'kid_${x.$1}',
      'home_kids',
    }..removeWhere((k) => k.endsWith('_') || k == 'kid_play');
    for (final lang in ['ar', 'en', 'tr', 'ckb']) {
      for (final k in keys) {
        expect(Strings.get(lang, k), isNot(k), reason: '$lang $k');
      }
    }
    expect(kHomeTiles.where((t) => t.id == 'kids'), hasLength(1));
  });

  test('كل دليل ودعاء بيه مصدر، وماكو ذكر مذهب', () {
    final all = [...kWuduProofs, ...kPrayerProofs, kIslamProof, kImanProof];
    for (final p in all) {
      expect(p.text, isNotEmpty);
      expect(p.source, contains(RegExp(r'رواه|سورة')), reason: p.text);
    }
    for (final d in kKidDuas) {
      expect(d.source, contains(RegExp(r'رواه|سورة')), reason: d.id);
    }
    final src = File('lib/data/kids.dart').readAsStringSync();
    for (final w in [
      'سني',
      'شيعي',
      'حنفي',
      'شافعي',
      'مالكي',
      'حنبلي',
      'جعفري',
      'مذهب',
    ]) {
      expect(src.contains(w), isFalse, reason: w);
    }
    expect(kProphets, hasLength(25));
    expect(kKidSurahs.every((s) => s == 1 || s >= 103), isTrue);
  });

  Future<SettingsService> pump(WidgetTester tester, Widget home) async {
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
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await tester.pump();
    return s;
  }

  testWidgets('الوضوء خطوة بخطوة: التالي يمشي لآخر خطوة والمصادر', (
    tester,
  ) async {
    await pump(tester, const KidsScreen());
    await tester.tap(find.byKey(const ValueKey('kid_tile_wudu')));
    await tester.pumpAndSettle();
    expect(find.text('تنوي الوضوء بقلبك'), findsOneWidget);
    for (var i = 0; i < kWuduSteps.length; i++) {
      await tester.tap(find.byKey(const Key('kid_next')));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('رواه البخاري (١) ومسلم'), findsOneWidget);
    expect(find.text('أنهيت!'), findsOneWidget);
  });

  testWidgets('نجومي اليوم: الدكّة تضيف نجمة وترجع فاضية بيوم جديد', (
    tester,
  ) async {
    final day = DateTime(2026, 12, 17, 10);
    final s = await pump(tester, KidStarsScreen(now: day));
    expect(find.text('٠ من ٧ نجوم'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('kid_star_prayed')));
    await tester.pumpAndSettle();
    expect(find.text('١ من ٧ نجوم'), findsOneWidget);
    expect(s.kidsDoneFor(kidsDayKey(day)), ['prayed']);
    expect(
      s.kidsDoneFor(kidsDayKey(day.add(const Duration(days: 1)))),
      isEmpty,
    );
  });

  testWidgets('سورة الإخلاص تنعرض كاملة بخط كبير', (tester) async {
    await pump(
      tester,
      const KidSurahScreen(surah: 112, color: Color(0xFF5DADE2)),
    );
    expect(find.textContaining('﴿٤﴾'), findsOneWidget);
    expect(find.byKey(const Key('kid_play')), findsOneWidget);
  });
}
