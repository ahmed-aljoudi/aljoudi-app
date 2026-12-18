import 'dart:io';

import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/quran/hifz_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// التسميع + اللغات الجديدة + أحمد النفيس
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('كل لغة بيها كل النصوص، وبنفس المتغيرات مثل {n}', () {
    final en = File('lib/l10n/strings_en.dart').readAsStringSync();
    final core = File('lib/l10n/strings_core_en.dart').readAsStringSync();
    final keyRe = RegExp(r"^\s*'([a-z0-9_]+)'\s*:", multiLine: true);
    final keys = {
      ...keyRe.allMatches(en).map((m) => m.group(1)!),
      ...keyRe.allMatches(core).map((m) => m.group(1)!),
    };
    expect(kLanguages.length, greaterThanOrEqualTo(17));
    final ph = RegExp(r'\{[a-zA-Z0-9_]+\}');
    for (final l in kLanguages) {
      if (l.code == 'ar' || l.code == 'en') continue;
      for (final k in keys) {
        final t = Strings.get(l.code, k);
        final base = Strings.get('en', k);
        expect(t, isNot(k), reason: '${l.code} missing $k');
        final a = ph.allMatches(base).map((m) => m[0]).toList()..sort();
        final b = ph.allMatches(t).map((m) => m[0]).toList()..sort();
        expect(b, a, reason: '${l.code} $k');
      }
    }
  });

  test('الفارسي والأردو من اليمين، والباقي من اليسار', () {
    expect(Strings.isRtl('fa'), isTrue);
    expect(Strings.isRtl('ur'), isTrue);
    expect(Strings.isRtl('id'), isFalse);
    expect(Strings.isRtl('fr'), isFalse);
    expect(
      Strings.get('ur', 'hifz_title'),
      isNot(Strings.get('ar', 'hifz_title')),
    );
  });

  test('أحمد النفيس ضمن القرّاء المشهورين', () {
    expect(MediaConfig.featuredReciterNames, contains('أحمد النفيس'));
  });

  test('اللغة أول مرة: المحفوظة تبقى مثل ما هي', () async {
    SharedPreferences.setMockInitialValues({'language': 'tr'});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.language, 'tr');
    SharedPreferences.setMockInitialValues({});
    final s2 = SettingsService(await SharedPreferences.getInstance());
    // جهاز الاختبار إنكليزي، فيبقى عربي
    expect(s2.language, 'ar');
  });

  test('كلمات الآية: علامات الوقف تلتصق بالكلمة', () {
    expect(hifzWords('قُلْ هُوَ اللَّهُ أَحَدٌ'), hasLength(4));
    expect(hifzWords('ذَٰلِكَ الْكِتَابُ لَا رَيْبَ ۛ فِيهِ'), hasLength(5));
  });

  testWidgets('التسميع: تكشف كلمة، بعدين الآية، تأشر، وتطلع النتيجة', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: HifzScreen(surah: 112),
          ),
        ),
      ),
    );
    // الإخلاص ٤ آيات، القارئ نطفيه حتى ما يحتاج نت
    await tester.tap(find.byKey(const Key('hifz_play_after')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('hifz_start')));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('hifz_word')));
      await tester.pump();
      expect(find.byKey(const Key('hifz_ok')), findsNothing);
      await tester.tap(find.byKey(const Key('hifz_all')));
      await tester.pump();
      await tester.tap(find.byKey(Key(i == 2 ? 'hifz_wrong' : 'hifz_ok')));
      await tester.pump();
    }
    expect(find.byKey(const Key('hifz_result')), findsOneWidget);
    expect(find.byKey(const Key('hifz_redo_wrong')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hifz_redo_wrong')));
    await tester.pump();
    expect(find.byKey(const Key('hifz_word')), findsOneWidget);
  });
}
