// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة ١.١٥.٠ (صور حقيقية من شاشات التطبيق نفسها):
//   flutter test tool/screenshots/release_1150_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/adhkar/after_prayer_hub_screen.dart';
import 'package:aljoodi/screens/prayer_tasbeeh_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/screens/about_screen.dart';
import 'package:aljoodi/screens/prayer_times_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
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

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir;
  @override
  Future<String?> getTemporaryPath() async => dir;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
    await QuranService.load();
    // نص ملوّن لمثال القلقلة (سورة الفلق آية ١) حتى المعاينة تشتغل بدون نت
    QuranTextApi.seed(Tajweed.edition, 2, [
      for (var a = 1; a <= 286; a++)
        a >= 40 && a <= 43
            ? QuranService.verse(2, a).replaceAll('\u0670', '[n[\u0670]')
            : QuranService.verse(2, a),
    ]);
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
    Size size = const Size(360, 720),
    double bottomPad = 0,
  }) async {
    // ظلال حقيقية بدل الخط الأسود اللي يرسمه وضع الاختبار
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    if (bottomPad > 0) {
      t.view.padding = FakeViewPadding(top: 36 * 3, bottom: bottomPad * 3);
      t.view.viewPadding = FakeViewPadding(top: 36 * 3, bottom: bottomPad * 3);
    }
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

  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('rel1150');
    PathProviderPlatform.instance = _Paths(tmp.path);
  });

  // البند ٢٢ (أحمد: «ضيفهن» و«بس شوفني»): الذكرين الجديدين بأذكار بعد الظهر
  testWidgets('r1150_after_prayer_new', (t) async {
    await shot(
      t,
      'r1150_after_prayer_new',
      {'colorTheme': 'teal'},
      AdhkarListScreen(category: adhkarById('after_dhuhr')!),
      before: (t) async {
        await t.scrollUntilVisible(
          find.textContaining('أَسْرَفْتُ'),
          400,
          scrollable: find.byType(Scrollable).first,
        );
        await t.drag(find.byType(Scrollable).first, const Offset(0, 330));
        await t.pump(const Duration(milliseconds: 400));
      },
      size: const Size(360, 780),
    );
  });

  testWidgets('r1150_after_prayer_new2', (t) async {
    await shot(
      t,
      'r1150_after_prayer_new2',
      {'colorTheme': 'teal'},
      AdhkarListScreen(category: adhkarById('after_dhuhr')!),
      before: (t) async {
        await t.scrollUntilVisible(
          find.textContaining('الْكُفْرِ'),
          400,
          scrollable: find.byType(Scrollable).first,
        );
        await t.drag(find.byType(Scrollable).first, const Offset(0, 150));
        await t.pump(const Duration(milliseconds: 400));
      },
      size: const Size(360, 780),
    );
  });

  // البند ٢١: بطاقة «التسبيح بعد الصلاة» انشالت
  testWidgets('r1150_after_prayer_hub', (t) async {
    await shot(
      t,
      'r1150_after_prayer_hub',
      {'colorTheme': 'teal'},
      const AfterPrayerHubScreen(),
      size: const Size(360, 780),
    );
  });

  testWidgets('r1150_tasbeeh_25', (t) async {
    await shot(
      t,
      'r1150_tasbeeh_25',
      {'colorTheme': 'teal'},
      const PrayerTasbeehScreen(),
      before: (t) async {
        await t.tap(find.text('٢٥ و٢٥ و٢٥ و٢٥ (مع التهليل)'));
        await t.pump(const Duration(milliseconds: 400));
      },
      size: const Size(360, 780),
    );
  });

  // ---------- الفحص العملي الكامل لـ ١.١٥.٠ ----------
  testWidgets('c1150_home', (t) async {
    await shot(t, 'c1150_home', {'colorTheme': 'teal'}, null, size: const Size(360, 780));
  });
  testWidgets('c1150_home_white_cd', (t) async {
    await shot(t, 'c1150_home_white_cd', {'colorTheme': 'teal', 'countdownLook': 'strip'}, null, size: const Size(360, 780));
  });
  testWidgets('c1150_home_big_text', (t) async {
    await shot(t, 'c1150_home_big_text', {'colorTheme': 'teal', 'textScale': 1.4}, null, size: const Size(360, 780));
  });
  testWidgets('c1150_all_sections', (t) async {
    await shot(t, 'c1150_all_sections', {'colorTheme': 'teal'}, null, size: const Size(360, 780), before: (t) async {
      final g = find.byKey(const ValueKey('home_all_sections'));
      await t.scrollUntilVisible(g, 300,
          scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
      await t.drag(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first, const Offset(0, -200));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(g);
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    });
  });
  testWidgets('c1150_settings_notify', (t) async {
    await shot(t, 'c1150_settings_notify', {'colorTheme': 'teal'}, const SettingsScreen(), size: const Size(360, 3600));
  });
  testWidgets('c1150_settings_look', (t) async {
    await shot(t, 'c1150_settings_look', {'colorTheme': 'teal'}, const SettingsScreen(), size: const Size(360, 1100), before: (t) async {
      await t.tap(find.text('الألوان والشكل والخلفية'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      await t.scrollUntilVisible(find.byKey(const ValueKey('art_look_times')), 300, scrollable: find.byType(Scrollable).last);
    });
  });
  testWidgets('c1150_prayer_times', (t) async {
    await shot(t, 'c1150_prayer_times', {'colorTheme': 'teal'}, const PrayerTimesScreen(), size: const Size(360, 780));
  });
  testWidgets('c1150_adhkar_menu', (t) async {
    await shot(t, 'c1150_adhkar_menu', {'colorTheme': 'teal'}, const AdhkarMenuScreen(), size: const Size(360, 780));
  });
  testWidgets('c1150_tarteel_home', (t) async {
    await shot(t, 'c1150_tarteel_home', {'colorTheme': 'teal'}, const TarteelHomeScreen(), size: const Size(360, 780));
  });
  testWidgets('c1150_mushaf_bar', (t) async {
    await shot(t, 'c1150_mushaf_bar', {'colorTheme': 'teal'}, const QuranReaderScreen(initialPage: 1), size: const Size(360, 780));
  });
  testWidgets('c1150_about_sources', (t) async {
    await shot(t, 'c1150_about_sources', {'colorTheme': 'teal'}, const AboutScreen(), size: const Size(360, 1800));
  });

  testWidgets('c1151_alert_sounds', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(t, 'c1151_alert_sounds', {'colorTheme': 'teal'}, const AlertSoundsScreen(), size: const Size(360, 2600));
  });
  testWidgets('c1151_widget_lock', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(t, 'c1151_widget_lock', {'colorTheme': 'teal'}, const WidgetScreen(), size: const Size(360, 1700));
  });
  testWidgets('c1151_home_navpad', (t) async {
    await shot(t, 'c1151_home_navpad', {'colorTheme': 'teal', 'textScale': 1.3}, null, size: const Size(393, 873), bottomPad: 48);
  });
  testWidgets('c1151_after_fajr', (t) async {
    await shot(t, 'c1151_after_fajr', {'colorTheme': 'teal', 'textScale': 1.3}, AdhkarListScreen(category: adhkarById('after_fajr')!), size: const Size(393, 873), bottomPad: 48);
  });
  testWidgets('c1151_listen_tab', (t) async {
    await shot(t, 'c1151_listen_tab', {'colorTheme': 'teal'}, null, size: const Size(393, 790), before: (t) async {
      await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('استماع')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    });
  });
  testWidgets('c1151_listen_tab_big', (t) async {
    await shot(t, 'c1151_listen_tab_big', {'colorTheme': 'teal', 'textScale': 1.3}, null, size: const Size(393, 790), before: (t) async {
      await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('استماع')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    });
  });
  testWidgets('c1151_lock_page', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(t, 'c1151_lock_page', {'colorTheme': 'teal', 'lockScreenOn': true, 'lockTimesOn': true, 'lockFace': 'clock'}, const LockSettingsScreen(), size: const Size(360, 3000));
  });
  testWidgets('c1151_settings_rows', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(t, 'c1151_settings_rows', {'colorTheme': 'teal'}, const SettingsScreen(), size: const Size(360, 1100));
  });
}
