import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';
import 'package:aljoodi/screens/adhkar/after_prayer_hub_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ملاحظة أحمد: «أذكار الصلاة» تفوت عليها تلكى أقسام: التسبيح والفجر والظهر
/// والعصر والمغرب والعشاء، وكل ذكر تخلصه ياخذ علامة إنجاز.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  Future<SettingsService> pump(WidgetTester tester, Widget home) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(400, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    return s;
  }

  test('كلمات الصفحة موجودة بالأربع لغات', () {
    for (final lang in ['ar', 'en', 'tr', 'ckb']) {
      for (final k in [
        'adhkar_hub_title',
        'adhkar_hub_sub',
        'adhkar_hub_tasbeeh_sub',
        'adhkar_hub_done_today',
        'adhkar_item_done',
        'adhkar_all_done',
      ]) {
        expect(Strings.get(lang, k), isNot(k), reason: '$lang $k');
      }
    }
  });

  test('صف الصلاة بيه بطاقة وحدة بدل خمس بطاقات «بعد الصلاة»', () {
    final ids = cardsOf(AdhkarGroup.prayer).map((c) => c.id);
    for (final id in kAfterPrayerIds) {
      expect(ids, isNot(contains(id)));
    }
    // الأقسام بعدها موجودة بالبحث والتطبيق
    for (final id in kAfterPrayerIds) {
      expect(adhkarById(id), isNotNull);
    }
  });

  testWidgets(
    'الصفحة بيها الخمس صلوات وعلامة ✓ للمكتملة (بطاقة التسبيح انشالت)',
    (tester) async {
      final s = await pump(tester, const AfterPrayerHubScreen());
      // ١.١٥.٠ (أحمد: «البطاقة كلها»): التسبيح داخل أذكار كل صلاة
      expect(find.byKey(const Key('hub_tasbeeh')), findsNothing);
      for (final id in kAfterPrayerIds) {
        final items = adhkarById(id)!.items;
        for (final t in [
          'سُبْحَانَ اللَّهِ.',
          'الْحَمْدُ لِلَّهِ.',
          'اللَّهُ أَكْبَرُ.',
        ]) {
          expect(
            items.any((d) => d.text == t && d.count == 33),
            isTrue,
            reason: '$id $t',
          );
        }
        expect(items.any((d) => d.title == 'تمام المائة'), isTrue, reason: id);
      }
      for (final id in kAfterPrayerIds) {
        expect(find.byKey(Key('hub_$id')), findsOneWidget);
      }
      expect(find.byKey(const Key('hub_done_mark')), findsNothing);

      // نكمل أذكار المغرب كلها
      final c = adhkarById('after_maghrib')!;
      await s.saveAdhkarProgress(c.id, {
        for (var i = 0; i < c.items.length; i++) i: c.items[i].count,
      });
      await tester.tap(find.byKey(const Key('hub_after_maghrib')));
      await tester.pumpAndSettle();
      expect(find.byType(AdhkarListScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hub_done_mark')), findsOneWidget);
      expect(find.text('أنجزتها اليوم'), findsOneWidget);
    },
  );

  testWidgets('بطاقة «أذكار بعد الصلاة» بالقائمة تفتح الصفحة', (tester) async {
    await pump(tester, const AdhkarMenuScreen());
    final card = find.byKey(const Key('hub_card'));
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(AfterPrayerHubScreen), findsOneWidget);
  });

  testWidgets('الذكر اللي يخلص عدده تطلع عليه علامة «أنجزته»', (tester) async {
    final c = adhkarById('after_fajr')!;
    final i = c.items.indexWhere((d) => d.count == 1);
    expect(i, greaterThanOrEqualTo(0));
    await pump(tester, AdhkarListScreen(category: c));
    expect(find.byKey(Key('dhikr_done_$i')), findsNothing);
    final card = find.byKey(Key('dhikr_card_$i'));
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(card);
    await tester.pump();
    expect(find.byKey(Key('dhikr_done_$i')), findsOneWidget);
  });

  Future<double> finishFirst(WidgetTester tester, AdhkarCategory c) async {
    for (var k = 0; k < c.items.first.count; k++) {
      await tester.tap(find.byKey(const Key('dhikr_card_0')));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    return tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
  }

  testWidgets('من يخلص الذكر الشاشة تنزل للذكر اللي بعده', (tester) async {
    final c = adhkarById('morning')!;
    await pump(tester, AdhkarListScreen(category: c));
    expect(await finishFirst(tester, c), greaterThan(0));
    final top = tester.getTopLeft(find.byKey(const Key('dhikr_card_1'))).dy;
    expect(top, lessThan(250), reason: 'next dhikr is at the top');
  });

  testWidgets('الانتقال التلقائي يتطفّى من الإعدادات', (tester) async {
    final c = adhkarById('morning')!;
    final s = await pump(tester, AdhkarListScreen(category: c));
    await s.setAdhkarAutoNext(false);
    await tester.pump();
    expect(await finishFirst(tester, c), 0);
  });

  test('أذكار الصلاة أول مجموعة، وكل المجموعات موجودة', () {
    expect(kAdhkarGroupOrder.first, AdhkarGroup.prayer);
    expect(kAdhkarGroupOrder.toSet(), AdhkarGroup.values.toSet());
  });
}
