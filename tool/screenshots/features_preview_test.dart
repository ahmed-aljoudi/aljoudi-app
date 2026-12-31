// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينات الإضافات الجديدة (ألوان، أشكال، خلفيات، تذكيرات) بصور حقيقية من التطبيق.
// الأمر:
//   flutter test tool/screenshots/features_preview_test.dart --update-goldens
// الصور تطلع بمجلد tool/screenshots/preview/ (مو للمتجر)
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/qibla_screen.dart';
import 'package:aljoodi/services/compass_math.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';
import 'package:aljoodi/screens/settings/reminders_screen.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/settings/reliability_screen.dart';
import 'package:aljoodi/screens/about_screen.dart';
import 'package:aljoodi/screens/prayer_tasbeeh_screen.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/goals/goals_screen.dart';
import 'package:aljoodi/screens/guide_screen.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/tajweed.dart';

import 'package:aljoodi/screens/settings/home_customize_screen.dart';

import 'package:aljoodi/data/chosen_duas.dart';

import 'preview_mocks.dart';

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
    Widget? page,
  ) async {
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
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('preview/$name.png'),
    );
  }

  final cases = <String, (Map<String, Object>, Widget?)>{
    '01_home_soft_teal_dusk': (
      {'uiStyle': 'soft', 'colorTheme': 'teal', 'homeScene': 'portal_dusk'},
      null,
    ),
    '02_home_3d_lavender_dome': (
      {'uiStyle': '3d', 'colorTheme': 'lavender', 'homeScene': 'dome_dusk'},
      null,
    ),
    '03_home_flat_olive': (
      {'colorTheme': 'olive', 'colorShade': 'light'},
      null,
    ),
    '04_home_night_blue_dark': (
      {
        'colorTheme': 'night_blue',
        'appTheme': 'dark',
        'homeScene': 'skyline_night',
      },
      null,
    ),
    '05_settings_appearance': (
      {'uiStyle': 'soft', 'colorTheme': 'sky'},
      const SettingsScreen(),
    ),
    '06_tasbeeh_salawat': (
      {'colorTheme': 'mint', 'uiStyle': '3d'},
      const TasbeehScreen(initialKey: 'salawat'),
    ),
    '07_reminders_salawat': (
      {'salawatOn': true, 'colorTheme': 'peach'},
      const RemindersScreen(),
    ),
    '08_reliability': ({'colorTheme': 'sand'}, const ReliabilityScreen()),
    '09_adhkar_menu': (
      {'colorTheme': 'dusty_rose', 'uiStyle': 'soft'},
      const AdhkarMenuScreen(),
    ),
    '10_travel_adhkar': (
      {'colorTheme': 'green_gold'},
      AdhkarListScreen(category: kAdhkar.firstWhere((c) => c.id == 'travel')),
    ),
    '19_about_page': ({'colorTheme': 'teal'}, const AboutScreen()),
    '12_home_stop_mark': (
      {'colorTheme': 'teal', 'stopSurah': 18, 'stopAyah': 10},
      null,
    ),
    '13_quran_stop_mark': (
      {'colorTheme': 'teal', 'stopSurah': 18, 'stopAyah': 10},
      const SurahListScreen(),
    ),
    '14_after_prayer_adhkar': (
      {'colorTheme': 'teal'},
      AdhkarListScreen(
        category: kAdhkar.firstWhere((c) => c.id == 'after_dhuhr'),
      ),
    ),
    '15_prayer_tasbeeh_steps': (
      {'colorTheme': 'teal'},
      const PrayerTasbeehScreen(),
    ),
    '16_settings_hub_default': (<String, Object>{}, const SettingsScreen()),
    '20_goals': (
      {
        'colorTheme': 'teal',
        'goalsDay': SettingsService.dayKey(DateTime.now()),
        'goalsDone': <String>['five_prayers', 'morning_adhkar', 'salawat'],
        'goalsFullDays': <String>[
          for (var i = 1; i <= 4; i++)
            SettingsService.dayKey(DateTime.now().subtract(Duration(days: i))),
        ],
      },
      const GoalsScreen(),
    ),
    '21_guide': ({'colorTheme': 'teal'}, const GuideScreen(openFirst: true)),
    '23_quran_fonts': (
      {'colorTheme': 'teal', 'quranFontId': 'scheherazade'},
      const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: QuranFontPicker(),
          ),
        ),
      ),
    ),
    '24_mushaf_scheherazade': (
      {'colorTheme': 'teal', 'quranFontId': 'scheherazade'},
      const QuranReaderScreen(initialPage: 293),
    ),
    '26_ayah_frame_stop': (
      {'colorTheme': 'teal', 'stopSurah': 17, 'stopAyah': 106},
      const QuranReaderScreen(initialPage: 293),
    ),
    '27_ayah_maroon_large': (
      {
        'colorTheme': 'teal',
        'ayahMarker': 'maroon',
        'quranLargePrint': true,
        'stopSurah': 17,
        'stopAyah': 106,
      },
      const QuranReaderScreen(initialPage: 293),
    ),
    '28_ayah_bronze_ivory': (
      {
        'colorTheme': 'teal',
        'ayahMarker': 'bronze',
        'mushafColor': 4,
        'stopSurah': 17,
        'stopAyah': 106,
      },
      const QuranReaderScreen(initialPage: 293),
    ),
    '29_ayah_bronze_large': (
      {
        'colorTheme': 'teal',
        'ayahMarker': 'bronze',
        'mushafColor': 4,
        'quranLargePrint': true,
      },
      const QuranReaderScreen(initialPage: 293),
    ),
    '30_tajweed_calm': ({'colorTheme': 'teal'}, const TajweedPaletteMock()),
    '31_clock_widget': ({'colorTheme': 'teal'}, const ClockWidgetMock()),
    '32_lock_screen': ({'colorTheme': 'teal'}, const LockScreenMock()),
    '33_adhkar_cards': ({'colorTheme': 'teal'}, const AdhkarMenuScreen()),
    '34_adhkar_cards_dark': (
      {'colorTheme': 'teal', 'appTheme': 'dark'},
      const AdhkarMenuScreen(),
    ),
    '35_tajweed_waqf': (
      {'colorTheme': 'teal'},
      const ListenSectionScreen(mode: 'tajweed'),
    ),
    '36_tajweed_rule_tap': (
      {'colorTheme': 'teal', 'tajweedColors': true, 'mushafColor': 4},
      const RuleSheetPreview(code: 'q'),
    ),
    '37_reading_goal': (
      <String, Object>{
        'colorTheme': 'teal',
        'mushafColor': 4,
        'quranReadDay': SettingsService.dayKey(DateTime.now()),
        'quranReadSecs': 130,
      },
      const QuranReaderScreen(initialPage: 293),
    ),
    '60_mushaf_madinah': (
      {'colorTheme': 'teal', 'quranFontId': 'madinah', 'mushafColor': 4},
      const QuranReaderScreen(initialPage: 293),
    ),
    '61_mushaf_madinah_fatiha': (
      {'colorTheme': 'teal', 'quranFontId': 'madinah', 'mushafColor': 4},
      const QuranReaderScreen(initialPage: 2),
    ),
    '62_quran_fonts_madinah': (
      {'colorTheme': 'teal', 'quranFontId': 'madinah'},
      const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: QuranFontPicker(),
          ),
        ),
      ),
    ),
    '63_home_seaside': (
      {'colorTheme': 'sky', 'homeScene': 'seaside_white_gold'},
      null,
    ),
    '25_mushaf_naskh': (
      {'colorTheme': 'teal', 'quranFontId': 'naskh'},
      const QuranReaderScreen(initialPage: 293),
    ),
    '17_fajr_adhkar': (
      {'colorTheme': 'teal'},
      AdhkarListScreen(
        category: kAdhkar.firstWhere((c) => c.id == 'after_fajr'),
      ),
    ),
  };
  cases.forEach((name, c) {
    testWidgets(name, (t) => shot(t, name, c.$1, c.$2));
  });

  // القبلة: البوصلة باتجاه القبلة، والشكل الليلي، والخريطة، والشمس
  Future<void> qiblaShot(
    WidgetTester t,
    String name,
    Map<String, Object> prefs,
  ) async {
    const baghdad = City('بغداد', 33.3152, 44.3661, 'Baghdad');
    final q = PrayerService.qiblaFor(baghdad);
    final d = CompassMath.declination(baghdad.lat, baghdad.lng);
    QiblaScreen.debugEvents = Stream.periodic(
      const Duration(milliseconds: 50),
      (_) => CompassEvent.fromList([q - d, 0, 10]),
    ).take(40);
    addTearDown(() => QiblaScreen.debugEvents = null);
    await shot(t, name, {'colorTheme': 'teal', ...prefs}, const QiblaScreen());
  }

  testWidgets('38_qibla_compass', (t) => qiblaShot(t, '38_qibla_compass', {}));
  testWidgets(
    '39_qibla_night',
    (t) => qiblaShot(t, '39_qibla_night', {'qiblaStyle': 2}),
  );
  testWidgets('40_qibla_map', (t) {
    QiblaScreen.debugNow = DateTime.utc(2026, 12, 16, 9, 30);
    addTearDown(() => QiblaScreen.debugNow = null);
    return shot(t, '40_qibla_map', {
      'colorTheme': 'teal',
    }, const QiblaScreen(active: false, initialTab: 1));
  });
  testWidgets('41_qibla_sun', (t) {
    QiblaScreen.debugNow = DateTime.utc(2026, 12, 16, 9, 30);
    addTearDown(() => QiblaScreen.debugNow = null);
    return shot(t, '41_qibla_sun', {
      'colorTheme': 'teal',
    }, const QiblaScreen(active: false, initialTab: 2));
  });

  // تخصيص الرئيسية
  testWidgets(
    '42_home_customize',
    (t) => shot(t, '42_home_customize', {
      'colorTheme': 'teal',
    }, const HomeCustomizeScreen()),
  );
  testWidgets(
    '43_home_4cols',
    (t) => shot(t, '43_home_4cols', {
      'colorTheme': 'teal',
      'homeCols': 4,
      'homeHidden': <String>['card_prayers', 'card_dua', 'card_continue'],
      'homeAllShown1173': true,
      'homeOrder': <String>['fajr', 'adhkar', 'quran', 'car', 'qibla'],
    }, null),
  );
  // دعاء الركوب: بطاقة الاختيار مع أجهزة بلوتوث وهمية
  testWidgets('44_car_dua', (t) async {
    SystemService.debugAndroid = true;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('aljoodi/system'),
      (call) async => switch (call.method) {
        'carAllowed' => true,
        'carPaired' => [
          {'name': 'My Car', 'address': 'AA:BB', 'car': true},
          {'name': 'Headphones', 'address': 'CC:DD', 'car': false},
        ],
        _ => null,
      },
    );
    addTearDown(() {
      SystemService.debugAndroid = null;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('aljoodi/system'),
        null,
      );
    });
    await shot(
      t,
      '44_car_dua',
      {'colorTheme': 'teal', 'carDuaOn': true, 'carDevices': 'AA:BB'},
      Scaffold(
        appBar: AppBar(),
        body: ListView(children: const [SizedBox(height: 8), CarDuaCard()]),
      ),
    );
  });
  testWidgets('45_qibla_map_haram', (t) {
    QiblaScreen.debugNow = DateTime.utc(2026, 12, 16, 9, 30);
    addTearDown(() => QiblaScreen.debugNow = null);
    return shot(t, '45_qibla_map_haram', {
      'colorTheme': 'teal',
    }, const QiblaScreen(active: false, initialTab: 1));
  });

  // الأدعية المختارة: البداية، والسنة، والضعيف والمتداول
  AdhkarCategory part(int from, [int? to]) {
    final c = kAdhkar.firstWhere((c) => c.id == 'chosen_duas');
    return AdhkarCategory(
      c.id,
      c.title,
      c.subtitle,
      kChosenDuas.sublist(from, to),
      titleEn: c.titleEn,
      subtitleEn: c.subtitleEn,
      group: c.group,
    );
  }

  testWidgets(
    '46_chosen_duas',
    (t) => shot(t, '46_chosen_duas', {
      'colorTheme': 'teal',
    }, AdhkarListScreen(category: part(0))),
  );
  testWidgets(
    '47_chosen_duas_sunnah',
    (t) => shot(t, '47_chosen_duas_sunnah', {
      'colorTheme': 'teal',
    }, AdhkarListScreen(category: part(13))),
  );
  testWidgets(
    '48_chosen_duas_notes',
    (t) => shot(t, '48_chosen_duas_notes', {
      'colorTheme': 'teal',
    }, AdhkarListScreen(category: part(20))),
  );
}
