import 'dart:io';

import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// ملاحظات أحمد ٢٤ ك١: صفحة القرآن أيقونات صغار، السور والأجزاء،
/// شرح الأحكام بالضغطة المطوّلة، إعدادات المصحف و«تنزيل مصاحف» بمكان واحد
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  Future<SettingsService> pump(
    WidgetTester tester,
    Widget home, {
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
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return s;
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await tester.binding.setSurfaceSize(null);
  }

  testWidgets(
    'صفحة القرآن: ٤ أيقونات والاسم داخلها، بدون شرح، والترتيل صار قسم تحت',
    (tester) async {
      await pump(tester, const SurahListScreen());
      for (final (k, label) in [
        ('qtile_stop', 'علامة التوقف'),
        ('quran_last_opened', 'آخر صفحة'),
        ('qtile_khatma', 'الختمة'),
        ('quran_saved_btn', 'محفوظاتي'),
      ]) {
        final tile = find.byKey(Key(k));
        expect(tile, findsOneWidget, reason: k);
        expect(
          find.descendant(
            of: tile,
            matching: find.text(label.replaceAll(' ', '\n')),
          ),
          findsOneWidget,
          reason: label,
        );
      }
      expect(find.byKey(const Key('tarteel_open')), findsNothing);
      // الشروحات القديمة راحت
      expect(find.text('كمّل من علامة التوقف'), findsNothing);
      expect(find.textContaining('الحفظ والمراجعة'), findsNothing);
      // ما اكو علامة: الدوسة تقول شلون يحطها
      await tester.tap(find.byKey(const Key('qtile_stop')));
      await tester.pump();
      expect(find.textContaining('دوس مطوّل على الآية'), findsOneWidget);
      await finish(tester);
    },
  );

  testWidgets('السور / الأجزاء: ٣٠ جزء وكل جزء من أول صفحته', (tester) async {
    await pump(tester, const SurahListScreen());
    expect(find.text('سورة الفاتحة'), findsOneWidget);
    await tester.tap(find.text('الأجزاء'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('juz_row_1')), findsOneWidget);
    expect(find.text('سورة الفاتحة'), findsNothing);
    expect(find.textContaining('صفحة ١'), findsWidgets);
    await tester.scrollUntilVisible(
      find.byKey(const Key('juz_row_30')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('juz_row_30')),
        matching: find.textContaining('صفحة ٥٨٢'),
      ),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('شرح الأحكام: أحكام الآية نفسها بألوانها', (tester) async {
    QuranTextApi.seed(Tajweed.edition, 112, [
      'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      'ٱللَّهُ ٱل[q:1[صَّ]مَدُ',
      'لَمْ يَلِدْ وَلَمْ يُو[q:2[لَدْ]',
      'وَلَمْ يَكُن لَّهُۥ كُفُوًا أَ[q:3[حَدٌۢ]',
    ]);
    await pump(
      tester,
      const Scaffold(body: AyahRulesSheet(surah: 112, ayah: 3)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ayah_rule_q')), findsOneWidget);
    await finish(tester);
  });

  testWidgets('شرح الأحكام: آية بلا أحكام تقول هيج', (tester) async {
    QuranTextApi.seed(Tajweed.edition, 112, [
      'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      'ٱللَّهُ ٱلصَّمَدُ',
      'لَمْ يَلِدْ',
      'وَلَمْ',
    ]);
    await pump(
      tester,
      const Scaffold(body: AyahRulesSheet(surah: 112, ayah: 1)),
    );
    await tester.pumpAndSettle();
    expect(find.text('ما بهاي الآية أحكام ملوّنة.'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('الإعدادات: «تنزيل مصاحف» و«إعدادات المصحف» بمكان واحد', (
    tester,
  ) async {
    await pump(tester, const SettingsScreen());
    final m = find.byKey(const ValueKey('mushafs_hub'));
    await tester.scrollUntilVisible(
      m,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(m);
    await tester.pumpAndSettle();
    await tester.tap(m);
    await tester.pumpAndSettle();
    expect(find.text('تنزيل مصاحف'), findsWidgets);
    expect(find.byType(QuranFontPicker), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final v = find.byKey(const ValueKey('mushaf_settings_hub'));
    await tester.scrollUntilVisible(
      v,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(v);
    await tester.pumpAndSettle();
    await tester.tap(v);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reader_tajweed_switch')), findsOneWidget);
    // تكبير الخط بشريط المصحف بس، مو هنا
    expect(find.byKey(const ValueKey('quran_font_bigger')), findsNothing);
    await finish(tester);
  });

  testWidgets('الاستماع: ٣ أيقونات وزر «صوت مع مصحف / صوت فقط»', (
    tester,
  ) async {
    final s = await pump(
      tester,
      const Scaffold(body: MushafListenCard(reciters: [])),
    );
    await tester.pump(const Duration(milliseconds: 300));
    for (final (k, label) in [
      ('listen_resume', 'كمّل الاستماع'),
      ('listen_pick_surah', 'اختار سورة'),
      ('listen_live', 'بث مباشر'),
    ]) {
      final tile = find.byKey(ValueKey(k));
      expect(tile, findsOneWidget, reason: k);
      expect(
        find.descendant(
          of: tile,
          matching: find.text(label.replaceAll(' ', '\n')),
        ),
        findsOneWidget,
        reason: label,
      );
    }
    expect(find.byKey(const ValueKey('listen_from_start')), findsNothing);
    expect(find.text('صوت مع مصحف'), findsOneWidget);
    expect(find.text('صوت فقط'), findsOneWidget);
    expect(s.listenWithMushaf, isTrue);
    await tester.tap(find.text('صوت فقط'));
    await tester.pump();
    expect(s.listenWithMushaf, isFalse);
    await tester.tap(find.byKey(const ValueKey('listen_resume')));
    await tester.pump();
    expect(find.textContaining('ما اكو استماع سابق'), findsOneWidget);
    await finish(tester);
  });

  test('الشريط تحت: ٥ أقسام والترتيل يم القرآن، والقبلة أيقونة بالرئيسية', () {
    final shell = File('lib/screens/shell.dart').readAsStringSync();
    final order = [
      "tr('tab_home')",
      "tr('tab_quran')",
      "tr('tarteel_section')",
      "tr('tab_adhkar')",
      "tr('tab_listen')",
    ].map(shell.indexOf).toList();
    expect(order.every((i) => i > 0), isTrue);
    for (var i = 1; i < order.length; i++) {
      expect(order[i] > order[i - 1], isTrue, reason: '$i');
    }
    expect(shell.contains('const TarteelHomeScreen(),'), isTrue);
    expect(shell.contains("tr('tab_qibla')"), isFalse);
    // القبلة مو قسم بالشريط. بس زر «القبلة» بشاشة القفل (١.١٤.٣) يفتح صفحتها
    expect(
      'QiblaScreen('.allMatches(shell).length,
      shell.contains("'lock:qibla'") ? 1 : 0,
    );
    final home = File('lib/screens/home_screen.dart').readAsStringSync();
    expect(home.contains('_push(const QiblaScreen())'), isTrue);
    expect(RegExp(r'onOpenTab\(\d').hasMatch(home), isFalse);
  });
}
