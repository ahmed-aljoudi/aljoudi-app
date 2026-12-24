// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة التحديث الجاي (٢٤ ك١): الدروس، التفسير الصوتي، توقيت الآيات.
//   flutter test tool/screenshots/release_1141_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/screens/lessons/lessons_screen.dart';
import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/settings_service.dart';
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
    await initializeDateFormatting();
    HijriCalendar.setLocal('ar');
    await QuranService.load();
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
    await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    await QuranService.loadHafs();
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/home/user/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  Future<void> shot(
    WidgetTester t,
    String name,
    Widget page,
    Future<void> Function()? act,
  ) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'language': 'ar',
      'colorTheme': 'teal',
      'quranFullScreen': false,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 500));
    final ctx = t.element(find.byType(Scaffold).first);
    Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => page));
    await t.pump();
    await t.pump(const Duration(milliseconds: 800));
    if (act != null) await act();
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('preview/$name.png'),
    );
  }

  testWidgets('n1_lesson_hadith', (t) async {
    final all = await t.runAsync(Lessons.load);
    await shot(
      t,
      'n1_lesson_hadith',
      LessonScreen(lesson: all!.firstWhere((l) => l.id == 1)),
      null,
    );
  });

  testWidgets('n2_lesson_no_basmala', (t) async {
    final all = await t.runAsync(Lessons.load);
    await shot(
      t,
      'n2_lesson_no_basmala',
      LessonScreen(lesson: all!.firstWhere((l) => l.id == 2)),
      null,
    );
  });

  testWidgets('n3_audio_tafsir', (t) async {
    await shot(
      t,
      'n3_audio_tafsir',
      Scaffold(
        body: SingleChildScrollView(
          child: VerseSheet(
            surah: 114,
            ayah: 1,
            text: 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ',
            reference: 'الناس ١',
            onShare: (_) async {},
            onCopy: () async {},
          ),
        ),
      ),
      () async {
        await t.tap(find.byKey(const ValueKey('verse_quick_tafsir')));
        await t.pump(const Duration(milliseconds: 400));
      },
    );
  });

  testWidgets('n4_timing_highlight', (t) async {
    await shot(
      t,
      'n4_timing_highlight',
      const QuranReaderScreen(initialPage: 2),
      () async {
        PlayerService.debugTimed(2, const [
          (1, 0, 3000),
          (2, 3000, 9000),
          (3, 9000, 15000),
        ], const Duration(milliseconds: 10000));
        await t.pump(const Duration(milliseconds: 400));
      },
    );
    PlayerService.playingAyah.value = null;
  });
}
