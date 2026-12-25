// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة تصليح الدائرة المنقطة (٢٥ ك١): الفاتحة والبقرة ١-٤٥ بألوان التجويد.
//   flutter test tool/screenshots/dotted_circle_1143_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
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
    await QuranService.loadHafs();
    QuranService.useUthmani = true;
    // مثل خدمة التجويد: المدّ «[n[ـٰ]» بتطويل، والقلقلة على ق ط ب ج د الساكنة
    String tag(String v) => v
        .replaceAll('\u0670', '[n[\u0640\u0670]')
        .replaceAllMapped(RegExp('([قطبجد])\u0652'), (m) => '[q[${m[0]}]');
    for (final s in [1, 2]) {
      QuranTextApi.seed(Tajweed.edition, s, [
        for (var a = 1; a <= QuranService.surah(s).verses.length; a++)
          tag(QuranService.display(s, a)),
      ]);
    }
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

  testWidgets(
    'dc_page_1',
    (t) => shot(
      t,
      'dc_page_1',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 1),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets(
    'dc_page_2',
    (t) => shot(
      t,
      'dc_page_2',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 2),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets(
    'dc_page_3',
    (t) => shot(
      t,
      'dc_page_3',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 3),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets(
    'dc_page_4',
    (t) => shot(
      t,
      'dc_page_4',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 4),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets(
    'dc_page_5',
    (t) => shot(
      t,
      'dc_page_5',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 5),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets(
    'dc_page_6',
    (t) => shot(
      t,
      'dc_page_6',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 6),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets(
    'dc_page_7',
    (t) => shot(
      t,
      'dc_page_7',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': true,
        'quranFontSize': 24.0,
      },
      const QuranReaderScreen(initialPage: 7),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  testWidgets('dc_listen_tafsir_bar', (t) async {
    addTearDown(() {
      PlayerService.now.value = null;
      PlayerService.playingAyah.value = null;
    });
    await shot(
      t,
      'dc_listen_tafsir_bar',
      {'colorTheme': 'teal', 'printedOffered': true, 'quranFontSize': 24.0},
      const QuranReaderScreen(initialPage: 604),
      before: (t) async {
        PlayerService.now.value = const NowPlaying(
          'سورة الإخلاص',
          'مشاري العفاسي',
          surah: 112,
        );
        PlayerService.playingAyah.value = (112, 1);
        await t.pump(const Duration(milliseconds: 300));
        await t.tapAt(const Offset(180, 400));
        await t.pump(const Duration(milliseconds: 600));
      },
    );
  });
  testWidgets(
    'lock_time_date_top',
    (t) => shot(t, 'lock_time_date_top', {
      'colorTheme': 'teal',
      'lockScreenColor': 'red',
      'lockScreenFace': 'dial',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_classic_clock',
    (t) => shot(t, 'lock_style_classic_clock', {
      'colorTheme': 'teal',
      'lockScreenColor': 'red',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'classic',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_classic_tasbeeh',
    (t) => shot(
      t,
      'lock_style_classic_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenColor': 'red',
        'lockScreenStyle': 'classic',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_youth_clock',
    (t) => shot(t, 'lock_style_youth_clock', {
      'colorTheme': 'teal',
      'lockScreenColor': 'red',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'youth',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_youth_tasbeeh',
    (t) => shot(
      t,
      'lock_style_youth_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenColor': 'red',
        'lockScreenStyle': 'youth',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_men_clock',
    (t) => shot(t, 'lock_style_men_clock', {
      'colorTheme': 'teal',
      'lockScreenColor': 'red',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'men',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_men_tasbeeh',
    (t) => shot(
      t,
      'lock_style_men_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenColor': 'red',
        'lockScreenStyle': 'men',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_women_clock',
    (t) => shot(t, 'lock_style_women_clock', {
      'colorTheme': 'teal',
      'lockScreenColor': 'red',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'women',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_women_tasbeeh',
    (t) => shot(
      t,
      'lock_style_women_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenColor': 'red',
        'lockScreenStyle': 'women',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_neon_clock',
    (t) => shot(t, 'lock_style_neon_clock', {
      'colorTheme': 'teal',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'neon',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_neon_tasbeeh',
    (t) => shot(
      t,
      'lock_style_neon_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenStyle': 'neon',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_gold_clock',
    (t) => shot(t, 'lock_style_gold_clock', {
      'colorTheme': 'teal',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'gold',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_gold_tasbeeh',
    (t) => shot(
      t,
      'lock_style_gold_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenStyle': 'gold',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_day_clock',
    (t) => shot(t, 'lock_style_day_clock', {
      'colorTheme': 'teal',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'day',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_day_tasbeeh',
    (t) => shot(
      t,
      'lock_style_day_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenStyle': 'day',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_glass_clock',
    (t) => shot(t, 'lock_style_glass_clock', {
      'colorTheme': 'teal',
      'lockScreenFace': 'dial',
      'lockScreenStyle': 'glass',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_glass_tasbeeh',
    (t) => shot(
      t,
      'lock_style_glass_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenStyle': 'glass',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    'lock_style_soft_clock',
    (t) => shot(t, 'lock_style_soft_clock', {
      'colorTheme': 'teal',
      'lockScreenStyle': 'soft',
    }, const LockScreenPage()),
  );
  testWidgets(
    'lock_style_soft_tasbeeh',
    (t) => shot(
      t,
      'lock_style_soft_tasbeeh',
      {
        'colorTheme': 'teal',
        'lockScreenStyle': 'soft',
        'tasbeeh': '{"subhan":21,"hamd":33,"akbar":12}',
      },
      const LockScreenPage(),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('lock_switch_page')));
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
}
