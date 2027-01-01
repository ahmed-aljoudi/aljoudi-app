import 'dart:io';

import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/l10n/strings_ckb.dart';
import 'package:aljoodi/l10n/strings_en.dart';
import 'package:aljoodi/l10n/strings_tr.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// خطوط المصحف، وخط مصحف المدينة ونصّه العثماني
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  tearDown(() => QuranService.useUthmani = false);

  test('قائمة الخطوط: كل خط معرّف بملف ومكتوب اسمه باللغات الأربع', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final ids = <String>{};
    for (final (id, family, key) in AppTheme.quranFonts) {
      expect(ids.add(id), isTrue, reason: 'خط مكرر: $id');
      expect(pubspec.contains('family: $family'), isTrue, reason: family);
      for (final m in [kStringsAr, kStringsEn, kStringsCkb, kStringsTr]) {
        expect(m[key], isNotNull, reason: key);
      }
    }
    expect(AppTheme.quranFonts.length, greaterThanOrEqualTo(9));
    expect(ids, contains(AppTheme.madinahFontId));
    expect(ids, contains(AppTheme.defaultQuranFontId));
    expect(AppTheme.quranFamilyFor('madinah'), 'UthmanicHafs');
    // خيار إضافي ٣٫٠، والقديم باقي والافتراضي ما تغيّر
    expect(AppTheme.quranFamilyFor('madinah3'), 'UthmanicHafs3');
    expect(AppTheme.defaultQuranFontId, 'madinah3');
    expect(AppTheme.isUthmaniFont('madinah3'), isTrue);
    expect(AppTheme.isUthmaniFont('amiri'), isFalse);
    // ٣٫٠ ما بيه «آ»: ياخذه من خط المجمع القديم (نفس الرسم)، وكل مكان
    // يستعمل خط القرآن يمرر هذا البديل
    AppTheme.applyQuranFont('madinah3');
    expect(AppTheme.quranFallback, ['UthmanicHafs']);
    AppTheme.applyQuranFont('amiri');
    expect(AppTheme.quranFallback, isNull);
    AppTheme.applyQuranFont('madinah3');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('app_theme.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!RegExp(r'AppTheme\.quranFont\b(?!s)').hasMatch(lines[i])) continue;
        final near = lines.skip(i).take(4).join('\n');
        expect(near, contains('quranFallback'), reason: '${f.path}:${i + 1}');
      }
    }
    expect(
      AppTheme.quranFamilyFor('مو موجود'),
      AppTheme.quranFamilyFor(AppTheme.defaultQuranFontId),
    );
  });

  test('نص مصحف المدينة: ٦٢٣٦ آية بنفس ترتيب السور', () async {
    final lines = File('assets/data/quran_hafs.txt').readAsLinesSync();
    final total = QuranService.surahs.fold<int>(0, (t, s) => t + s.ayahCount);
    expect(total, 6236);
    expect(lines.length, total);
    expect(lines.every((l) => l.trim().isNotEmpty), isTrue);

    await QuranService.loadHafs();
    expect(QuranService.isHafsLoaded, isTrue);

    // الخيار مطفي: النص العادي نفسه
    expect(QuranService.display(112, 1), QuranService.verse(112, 1));
    expect(QuranService.displayBasmala, QuranService.basmala);

    QuranService.useUthmani = true;
    int indexOf(int surah, int ayah) =>
        QuranService.surahs
            .take(surah - 1)
            .fold<int>(0, (t, s) => t + s.ayahCount) +
        ayah -
        1;
    expect(QuranService.display(112, 1), lines[indexOf(112, 1)]);
    expect(QuranService.display(112, 1).startsWith('قُلۡ'), isTrue);
    expect(QuranService.display(2, 1), 'الٓمٓ');
    expect(QuranService.display(2, 2), lines[indexOf(2, 2)]);
    expect(QuranService.display(114, 6), lines.last);
    expect(QuranService.displayBasmala, lines.first);
    // البسملة مو داخل أول آية بباقي السور
    expect(
      QuranService.display(2, 1, stripBasmala: true).startsWith('بِسۡمِ'),
      isFalse,
    );
    // النسخ والمشاركة تبقى على النص العادي
    expect(QuranService.verse(112, 1), isNot(QuranService.display(112, 1)));
  });

  Future<SettingsService> settingsWith(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  testWidgets('اختيار خط مصحف المدينة من القائمة', (tester) async {
    final s = await settingsWith({});
    await tester.binding.setSurfaceSize(const Size(412, 2000));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: const Scaffold(
              body: SingleChildScrollView(child: QuranFontPicker()),
            ),
          ),
        ),
      ),
    );
    for (final (_, _, key) in AppTheme.quranFonts) {
      expect(find.text(kStringsAr[key]!), findsOneWidget);
    }
    await tester.runAsync(() async {
      await tester.tap(find.text(kStringsAr['qfont_madinah']!));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(s.quranFontId, AppTheme.madinahFontId);
    expect(QuranService.isHafsLoaded, isTrue);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('المصحف يعرض الرسم العثماني لما الخط مصحف المدينة', (
    tester,
  ) async {
    await tester.runAsync(QuranService.loadHafs);
    QuranService.useUthmani = true;
    final s = await settingsWith({'quranFontId': 'madinah'});
    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: QuranReaderScreen(initialPage: 604, surah: 112),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // الفقرة صارت أسطر منفصلة (أحمد ٣١ ك١: بلا فراغات كبيرة)، فنتأكد
    // من أول كلمتين من الآية بالرسم العثماني
    final firstWords = QuranService.display(
      112,
      1,
    ).split(' ').take(2).join(' ');
    final uthmani = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains(firstWords),
    );
    expect(uthmani, findsWidgets);
    expect(find.text(QuranService.displayBasmala), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await tester.binding.setSurfaceSize(null);
  });
}
