import 'dart:io';

import 'package:aljoodi/data/tajweed_lessons.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/audio/tajweed_section.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:aljoodi/services/tajweed_match.dart';
import 'package:flutter_test/flutter_test.dart';

/// كل مثال بدروس التجويد آية موجودة، وكلماته موجودة فيها بالرسمين
/// (الإملائي والعثماني)، فما نكتب ولا حرف قرآني من عندنا.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
    await QuranService.loadHafs();
  });

  test('كل الأمثلة موجودة بآياتها بالرسمين', () {
    final missing = <String>[];
    var n = 0;
    for (final c in kTajweedLessons) {
      for (final it in c.items) {
        for (final e in it.examples) {
          n++;
          final simple = QuranService.verse(e.surah, e.ayah);
          final hafs = QuranService.hafs(e.surah, e.ayah);
          if (TajweedMatch.find(simple, e.words) == null) {
            missing.add('بسيط ${e.surah}:${e.ayah} ${e.words} → $simple');
          }
          if (TajweedMatch.find(hafs, e.words) == null) {
            missing.add('عثماني ${e.surah}:${e.ayah} ${e.words} → $hafs');
          }
        }
      }
    }
    expect(missing, isEmpty, reason: missing.join('\n'));
    expect(n, greaterThan(80));
  });

  test('١٧ بابًا وكل حكم بشرح، والألوان من رموز المصحف الملوّن', () {
    expect(kTajweedLessons.length, greaterThanOrEqualTo(16));
    final codes = {for (final r in kTajweedRules) r.code};
    final ids = <String>{};
    for (final c in kTajweedLessons) {
      expect(ids.add(c.id), isTrue, reason: 'باب مكرر ${c.id}');
      expect(c.items, isNotEmpty);
      for (final it in c.items) {
        expect(it.body.trim(), isNotEmpty, reason: it.title);
        if (it.code != null) expect(codes, contains(it.code));
        // فصحى: ما بيها حروف عامية
        expect(it.body.contains('گ') || it.body.contains('چ'), isFalse);
      }
    }
  });

  test('أعداد الحروف بالمتون صحيحة', () {
    String letters(String id, String title) => kTajweedLessons
        .firstWhere((c) => c.id == id)
        .items
        .firstWhere((i) => i.title == title)
        .letters!
        .replaceAll(' ', '');
    expect(letters('noon', 'الإخفاء الحقيقي').length, 15);
    expect(letters('noon', 'الإظهار الحلقي').length, 7); // هـ حرفين
    expect(letters('lam', 'اللام الشمسية').length, 14);
    expect(
      letters('lam', 'اللام القمرية').replaceAll(RegExp('[^ء-ي]'), '').length,
      14,
    );
    expect(letters('qalqala', 'حروف القلقلة').length, 5);
  });

  test('المطابقة تتجاهل التشكيل والرسم', () {
    expect(TajweedMatch.find('وَمِنَ النَّاسِ مَنْ يَقُولُ', ['من', 'يقول']), [
      (16, 20),
      (21, 28),
    ]);
    expect(TajweedMatch.find('قُلْ هُوَ', ['أحد']), isNull);
  });

  testWidgets(
    'قسم «دروس التجويد» (كان «أحكام التجويد») بالاستماع: الأبواب والأمثلة تُسمع',
    (t) async {
      SharedPreferences.setMockInitialValues({'language': 'ar'});
      final s = SettingsService(await SharedPreferences.getInstance());
      await t.binding.setSurfaceSize(const Size(412, 1400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      String? opened;
      await t.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ListenSections(onSelect: (v) => opened = v),
              ),
            ),
          ),
        ),
      );
      expect(ListenSections.all.length, 6);
      expect(
        [for (final e in ListenSections.all) e.$1],
        ['mushaf', 'tafsir', 'audio', 'tajweed', 'live', 'radio'],
      );
      expect(find.text('دروس التجويد'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('listen_mode_tajweed')));
      expect(opened, 'tajweed');

      await t.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: const Scaffold(body: TajweedSection()),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('tj_reciter')), findsOneWidget);
      expect(find.textContaining('الحصري'), findsWidgets);
      await t.tap(find.byKey(const ValueKey('tj_ch_noon')));
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('الإقلاب'), findsOneWidget);
      expect(find.byKey(const ValueKey('tj_play_2_27')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    },
  );

  test('القسم يفتح من الاستماع، والمعلّم يفتح على تلاوته', () {
    final src = File('lib/screens/audio/listen_screen.dart').readAsStringSync();
    expect(src.contains("'tajweed' => const TajweedSection()"), isTrue);
    final r = File('lib/screens/audio/reciter_screen.dart').readAsStringSync();
    expect(r.contains('(m) => m.type == p'), isTrue);
    expect(TajweedRadios.isTeaching('إذاعة تعليم القرآن'), isTrue);
    expect(TajweedRadios.isTeaching('إذاعة مشاري العفاسي'), isFalse);
  });

  test(
    'كل شي يخص الأحكام بقسمه، والمصحف يبقى بيه التلوين وشرح أحكام الآية',
    () {
      String f(String p) => File(p).readAsStringSync();
      // الشاشة القديمة انشالت، والرئيسية تفتح القسم
      expect(
        f(
          'lib/screens/quran/tajweed_screen.dart',
        ).contains('class TajweedScreen '),
        isFalse,
      );
      // أحمد ٣١ ك١: أقسام الاستماع انشالت من الرئيسية، وأحكام التجويد
      // تنفتح من تبويب «استمع»
      expect(
        f(
          'lib/screens/home_screen.dart',
        ).contains("ListenSectionScreen(mode: 'tajweed')"),
        isFalse,
      );
      final reader = f('lib/screens/quran/quran_reader_screen.dart');
      // قسم القرآن ما ينمس: مفتاح الألوان وهادئة/زاهية و«دروس التجويد» بمكانهم
      expect(reader.contains('reader_tajweed_switch'), isTrue);
      expect(reader.contains('reader_tajweed_tone'), isTrue);
      expect(reader.contains("tr('tajweed_lessons')"), isTrue);
      // «شرح الأحكام» بقائمة الآية باقي
      expect(
        f('lib/screens/quran/verse_sheet.dart').contains('verse_quick_rules'),
        isTrue,
      );
      final sec = f('lib/screens/audio/tajweed_section.dart');
      expect(sec.contains('TajweedColorsCard()'), isTrue);
      expect(sec.contains('TajweedWaqfCard()'), isTrue);
      // هادئة/زاهية مو مكررة بالقسم
      expect(sec.contains("ValueKey('tj_tone')"), isFalse);
    },
  );
}
