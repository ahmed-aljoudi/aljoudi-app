// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة ١.١٥.٣ (صور حقيقية من شاشات التطبيق نفسها):
//   flutter test tool/screenshots/release_1153_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';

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
  testWidgets('r1153_alert_sounds', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(
      t,
      'r1153_alert_sounds',
      {'colorTheme': 'teal'},
      const AlertSoundsScreen(),
      size: const Size(360, 3400),
    );
  });
  testWidgets('r1153_adhan_info', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(
      t,
      'r1153_adhan_info',
      {'colorTheme': 'teal'},
      const AlertSoundsScreen(),
      size: const Size(360, 3400),
      before: (t) async {
        final row = find.text('محمد رياض الجبوري (بيات)، العراق');
        await t.ensureVisible(row);
        await t.tap(row);
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
      },
    );
  });
  testWidgets('r1153_home_list', (t) async {
    await shot(
      t,
      'r1153_home_list',
      {'colorTheme': 'teal'},
      null,
      size: const Size(393, 1400),
      before: (t) async {
        await t.ensureVisible(find.byKey(const Key('prayer_row_fajr')));
        await t.pump(const Duration(milliseconds: 400));
      },
    );
  });
  testWidgets('r1153_tap_fajr_opens_sounds', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(
      t,
      'r1153_tap_fajr_opens_sounds',
      {'colorTheme': 'teal'},
      null,
      size: const Size(393, 1400),
      before: (t) async {
        final row = find.byKey(const Key('prayer_row_fajr'));
        await t.ensureVisible(row);
        await t.pump();
        // الضغط على الاسم نفسه (مو الجرس)
        await t.tap(find.descendant(of: row, matching: find.text('الفجر')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 800));
        expect(find.byType(AlertSoundsScreen), findsOneWidget);
        final tile = t.widget<ListTile>(
          find.byKey(const Key('sound_row_fajr')),
        );
        expect(tile.selected, isTrue);
      },
    );
  });
}
