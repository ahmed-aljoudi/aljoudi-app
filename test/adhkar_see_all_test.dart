import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ملاحظة أحمد: باقي الأذكار بالصف الأفقي مخفية يسار الشاشة واللي ما يعرف
/// يسحب ما يلكاها. هسه: «عرض الكل» بكل قسم، وطرف البطاقة الجاية يبين.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
    final loader = FontLoader('Tajawal');
    for (final f in ['Regular', 'Bold']) {
      final bytes = File('assets/fonts/Tajawal-$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  test('عرض البطاقة يخلي طرف البطاقة الجاية يبين', () {
    for (final w in [320.0, 360.0, 393.0, 412.0, 480.0]) {
      final card = cardWidthFor(w);
      // بطاقتين كاملات + فراغات وتبقى مساحة لطرف الثالثة
      final used = 16 + card * 2 + 12 * 2;
      expect(used, lessThan(w - 20), reason: 'screen $w card $card');
    }
  });

  test('كلمة «عرض الكل» موجودة بالأربع لغات', () {
    for (final lang in ['ar', 'en', 'tr', 'ckb']) {
      expect(Strings.get(lang, 'adhkar_see_all'), isNot('adhkar_see_all'));
    }
  });

  testWidgets('«عرض الكل» يفتح كل أقسام المجموعة وكل قسم ينفتح', (
    tester,
  ) async {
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
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: AdhkarMenuScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // بنفس ترتيب الشاشة (أذكار الصلاة أول) حتى السحب يبقى لتحت
    for (final g in kAdhkarGroupOrder) {
      final btn = find.byKey(Key('see_all_${g.name}'));
      await tester.scrollUntilVisible(
        btn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(btn);
      await tester.pumpAndSettle();
      final list = kAdhkar.where((c) => c.group == g).toList();
      expect(find.byType(AdhkarGroupScreen), findsOneWidget);
      // آخر قسم بالمجموعة (اللي كان مخفي بالصف) لازم يبين ويتفتح
      final last = find.descendant(
        of: find.byType(AdhkarGroupScreen),
        matching: find.text(list.last.title),
      );
      final grid = find.descendant(
        of: find.byType(AdhkarGroupScreen),
        matching: find.byType(Scrollable),
      );
      for (var i = 0; i < 30 && last.evaluate().isEmpty; i++) {
        await tester.drag(grid.first, const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(last, findsWidgets);
      await tester.ensureVisible(last.first);
      await tester.pumpAndSettle();
      await tester.tap(last.first);
      await tester.pumpAndSettle();
      expect(find.byType(AdhkarListScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  // فحص ثاني ٣١ ك١: أصغر هاتف (٣٢٠) وخط كبير: «عرض الكل» ما ينقص بأي لغة
  for (final lang in ['ar', 'en', 'de', 'ru', 'ml', 'ta']) {
    testWidgets('«عرض الكل» كامل بعرض ٣٢٠ ($lang)', (tester) async {
      SharedPreferences.setMockInitialValues({
        'language': lang,
        'onboardingDone': true,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await tester.binding.setSurfaceSize(const Size(320, 900));
      await tester.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor(lang)),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 900),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Directionality(
                textDirection: Strings.isRtl(lang)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: const AdhkarMenuScreen(),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      for (final g in kAdhkarGroupOrder) {
        final btn = find.byKey(Key('see_all_${g.name}'));
        await tester.scrollUntilVisible(
          btn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final p = tester.renderObject<RenderParagraph>(
          find.descendant(of: btn, matching: find.byType(RichText)).first,
        );
        // العربي والإنكليزي بخط تجوال الحقيقي؛ باقي اللغات خط الهاتف،
        // وبالاختبار ما عدنا غير الخط المربّع، فنتأكد بس ما اكو طفح
        if (lang == 'ar' || lang == 'en') {
          expect(p.didExceedMaxLines, isFalse, reason: '$lang ${g.name}');
        }
        expect(tester.takeException(), isNull, reason: '$lang ${g.name}');
      }
    });
  }
}
