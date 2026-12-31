import 'package:flutter/rendering.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aljoodi/widgets/balanced_paragraph.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// السورة تنفتح لوحدها، والشاشة كاملة مع دكّة تطلع الأزرار
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  Future<SettingsService> pumpReader(
    WidgetTester tester, {
    required int page,
    int? surah,
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'printedOffered': true,
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: QuranReaderScreen(initialPage: page, surah: surah),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    return s;
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  test('آخر صفحة لكل سورة', () {
    expect(QuranService.lastPageOf(112), 604);
    expect(QuranService.lastPageOf(1), 1);
    expect(QuranService.lastPageOf(2), 49);
  });

  testWidgets('الإخلاص لوحدها بدون الفلق والناس', (tester) async {
    await pumpReader(tester, page: 604, surah: 112);
    final banners = QuranService.surahs
        .where((x) => [112, 113, 114].contains(x.number))
        .map((x) => 'سُورَةُ ${x.name}')
        .toList();
    expect(find.text(banners[0]), findsWidgets);
    expect(find.text(banners[1]), findsNothing);
    expect(find.text(banners[2]), findsNothing);
    await finish(tester);
  });

  testWidgets('الخيار مطفي: الصفحة كاملة', (tester) async {
    await pumpReader(
      tester,
      page: 604,
      surah: 112,
      prefs: {'quranSurahAlone': false},
    );
    await tester.pump(const Duration(milliseconds: 100));
    final n113 = 'سُورَةُ ${QuranService.surah(113).name}';
    expect(find.text(n113), findsWidgets);
    await finish(tester);
  });

  testWidgets('البقرة لوحدها: صفحاتها بس', (tester) async {
    await pumpReader(tester, page: 2, surah: 2);
    final view = tester.widget<PageView>(find.byType(PageView));
    expect(view.childrenDelegate.estimatedChildCount, 48);
    await finish(tester);
  });

  // ١.١٥.٠ (أحمد فكرة ٨: «موافق»): القراءة العادية يبين الشريط الرفيع من
  // البداية ويبقى، ودكّة خفيفة تخفيه وترجّعه (الإخفاء اختياري)
  testWidgets('القراءة: الشريط ظاهر من البداية ويبقى، ودكّة تخفيه وترجّعه', (
    tester,
  ) async {
    await pumpReader(tester, page: 50);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byKey(const ValueKey('exit_app')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(AppBar), findsOneWidget);
    await tester.tapAt(const Offset(3, 450));
    await tester.pump();
    expect(find.byType(AppBar), findsNothing);
    await tester.tapAt(const Offset(3, 450));
    await tester.pump();
    expect(find.byType(AppBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(AppBar), findsOneWidget);
    await finish(tester);
  });

  testWidgets('دكّة على آية ما تفتح شي، والضغطة المطوّلة تفتح الآية', (
    tester,
  ) async {
    await pumpReader(tester, page: 50);
    await tester.pump(const Duration(seconds: 5));
    final t = find
        .descendant(
          of: find.byType(BalancedParagraph),
          matching: find.byType(RichText),
        )
        .evaluate()
        .map((e) => e.renderObject)
        .whereType<RenderParagraph>()
        .where(
          (p) =>
              p.text.toPlainText().length > 14 &&
              !p.text.toPlainText().contains('\uFFFC'),
        )
        .first;
    final word = t
        .getBoxesForSelection(
          const TextSelection(baseOffset: 10, extentOffset: 14),
        )
        .first
        .toRect()
        .center;
    await tester.tapAt(t.localToGlobal(word));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheet), findsNothing);
    await tester.longPressAt(t.localToGlobal(word));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BottomSheet), findsOneWidget);
    await finish(tester);
  });

  testWidgets('دكّة والشريط ظاهر: يختفي، ودكّة ثانية ترجّعه', (tester) async {
    await pumpReader(tester, page: 50);
    expect(find.byType(AppBar), findsOneWidget);
    await tester.tapAt(const Offset(3, 450));
    await tester.pump();
    expect(find.byType(AppBar), findsNothing);
    await tester.tapAt(const Offset(3, 450));
    await tester.pump();
    expect(find.byType(AppBar), findsOneWidget);
    await finish(tester);
  });
}
