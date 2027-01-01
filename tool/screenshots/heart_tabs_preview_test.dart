// ignore_for_file: invalid_use_of_visible_for_testing_member
// «كيف حال قلبك» بثلاث أقسام وبالإضافات (أحمد ٣١ ك١: «اي ضيفها»):
//   flutter test tool/screenshots/heart_tabs_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/heart_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';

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
    // لغات غير العربي والإنكليزي تستعمل خط النظام، نحمّل خط حقيقي بداله
    await _loadFont('Roboto', [
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    ]);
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
      matchesGoldenFile('preview/heart_tabs/$name.png'),
    );
  }

  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('gap');
    PathProviderPlatform.instance = _Paths(tmp.path);
  });
  testWidgets('heart grid', (t) async {
    await shot(
      t,
      'heart_grid',
      {'colorTheme': 'teal', 'language': 'ar'},
      const HeartScreen(),
      size: const Size(387, 820),
    );
  });
  testWidgets('heart afraid page', (t) async {
    await shot(
      t,
      'heart_afraid',
      {'colorTheme': 'teal', 'language': 'ar'},
      const HeartStateScreen(index: 1),
      size: const Size(387, 2700),
    );
  });
  testWidgets('heart 320 en grid', (t) async {
    await shot(
      t,
      'heart_320_en',
      {'colorTheme': 'teal', 'language': 'en'},
      const HeartScreen(),
      size: const Size(320, 720),
    );
  });
  testWidgets('home prayer times aligned', (t) async {
    await shot(
      t,
      'home_times',
      {'colorTheme': 'teal', 'language': 'ar', 'homeAllShown1173': true},
      null,
      size: const Size(387, 1500),
    );
  });
  testWidgets('wish grid', (t) async {
    await shot(
      t,
      'wish_grid',
      {'colorTheme': 'teal', 'language': 'ar'},
      const HeartScreen(wishes: true),
      size: const Size(387, 1000),
    );
  });
  testWidgets('wish safar', (t) async {
    await shot(
      t,
      'wish_safar',
      {'colorTheme': 'teal', 'language': 'ar'},
      const HeartStateScreen(index: 15, wishes: true),
      size: const Size(387, 2400),
    );
  });
}
