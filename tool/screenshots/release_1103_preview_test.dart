// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة 1.10.3 الكاملة (الإصلاح + دروس الجودي + الاستماع ويا المصحف).
//   flutter test tool/screenshots/release_1103_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/lessons/lessons_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
    await QuranService.load();
    // نص ملوّن لمثال القلقلة (سورة الفلق آية ١) حتى المعاينة تشتغل بدون نت
    QuranTextApi.seed(Tajweed.edition, 113, [
      'قُلْ أَعُوذُ بِرَبِّ [h[ٱ]لْفَلَ[q[قِ]',
    ]);
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
    await _loadFont('AmiriQuran', ['assets/fonts/AmiriQuran-Regular.ttf']);
    await _loadFont('ScheherazadeNew', [
      'assets/fonts/ScheherazadeNew-Regular.ttf',
    ]);
    await _loadFont('NotoNaskhArabic', [
      'assets/fonts/NotoNaskhArabic-Regular.ttf',
    ]);
    await _loadFont('Lateef', ['assets/fonts/Lateef-Regular.ttf']);
    await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    await _loadFont('Harmattan', ['assets/fonts/Harmattan-Regular.ttf']);
    await _loadFont('NotoKufiArabic', ['assets/fonts/NotoKufiArabic.ttf']);
    await _loadFont('NotoSansArabic', ['assets/fonts/NotoSansArabic.ttf']);
    await QuranService.loadHafs();
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  Future<SettingsService> settings(Map<String, Object> extra) async {
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'lastQuranPage': 293,
      'tasbeeh':
          '{"subhan":33,"hamd":33,"akbar":12,"istighfar":100,"salawat":21}',
      ...extra,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  Future<void> shot(
    WidgetTester t,
    String name,
    Map<String, Object> prefs,
    Widget? page, {
    Future<void> Function(WidgetTester t)? before,
  }) async {
    // ظلال حقيقية بدل الخط الأسود اللي يرسمه وضع الاختبار
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = await settings(prefs);
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 500));
    if (page != null) {
      final ctx = t.element(find.byType(Scaffold).first);
      Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => page));
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    }
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 600));
    if (before != null) await before(t);
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('preview/$name.png'),
    );
  }

  late final List<Lesson> lessons;
  setUpAll(() async {
    lessons = await Lessons.load();
  });

  testWidgets(
    '140_lessons_list',
    (t) => shot(t, '140_lessons_list', {
      'colorTheme': 'teal',
      'lessonsDone': ['1', '2', '3'],
    }, const LessonsScreen()),
  );
  testWidgets(
    '141_lesson_page',
    (t) => shot(t, '141_lesson_page', {
      'colorTheme': 'teal',
    }, LessonScreen(lesson: lessons[6])),
  );
  testWidgets(
    '142_listen_with_mushaf',
    (t) => shot(
      t,
      '142_listen_with_mushaf',
      {
        'colorTheme': 'teal',
        'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":18,"a":10}',
      },
      const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(child: MushafListenCard(reciters: [])),
        ),
      ),
    ),
  );
  testWidgets(
    '143_printed_option',
    (t) => shot(
      t,
      '143_printed_option',
      {'colorTheme': 'teal'},
      const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: QuranFontPicker(),
          ),
        ),
      ),
    ),
  );
  testWidgets('144_lock_tasbeeh', (t) async {
    await shot(
      t,
      '144_lock_tasbeeh',
      {
        'colorTheme': 'teal',
        'tasbeehLook': 'amber',
        'tasbeeh': '{"subhan":131,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    );
  });
}
