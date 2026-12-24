import 'dart:convert';
// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة 1.13.0 الكاملة (صفحة القرآن، المصحف للقراءة، الضغطة المطوّلة، تنزيل مصاحف).
//   flutter test tool/screenshots/release_1130_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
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
  }) async {
    // ظلال حقيقية بدل الخط الأسود اللي يرسمه وضع الاختبار
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = size * 3;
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
    '160_quran_tab_icons',
    (t) => shot(t, '160_quran_tab_icons', {
      'colorTheme': 'teal',
      'stopSurah': 2,
      'stopAyah': 8,
    }, const SurahListScreen()),
  );
  testWidgets(
    '161_quran_juz',
    (t) => shot(
      t,
      '161_quran_juz',
      {'colorTheme': 'teal'},
      const SurahListScreen(),
      before: (t) async {
        await t.tap(find.text('الأجزاء'));
        await t.pump(const Duration(milliseconds: 800));
      },
    ),
  );
  testWidgets(
    '162_mushaf_reading',
    (t) => shot(t, '162_mushaf_reading', {
      'colorTheme': 'teal',
      'printedOffered': true,
      'quranFontSize': 26.0,
    }, const QuranReaderScreen(initialPage: 293)),
  );
  testWidgets(
    '163_long_press_sheet',
    (t) => shot(
      t,
      '163_long_press_sheet',
      {'colorTheme': 'teal'},
      Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            child: VerseSheet(
              surah: 4,
              ayah: 1,
              text: QuranService.verse(4, 1),
              reference: QuranService.reference(4, 1, 1),
              onShare: (_) async {},
              onCopy: () async {},
            ),
          ),
        ),
      ),
    ),
  );
  testWidgets(
    '164_ayah_rules',
    (t) => shot(
      t,
      '164_ayah_rules',
      {'colorTheme': 'teal'},
      const Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Material(child: AyahRulesSheet(surah: 113, ayah: 1)),
        ),
      ),
      before: (t) async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    ),
  );
  for (final (name, key) in [
    ('165_mushaf_settings', 'mushaf_settings_hub'),
    ('166_mushafs', 'mushafs_hub'),
  ]) {
    testWidgets(
      name,
      (t) => shot(
        t,
        name,
        {'colorTheme': 'teal'},
        const SettingsScreen(),
        before: (t) async {
          final f = find.byKey(ValueKey(key));
          await t.scrollUntilVisible(
            f,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await t.ensureVisible(f);
          await t.pump(const Duration(milliseconds: 300));
          await t.tap(f);
          await t.pump(const Duration(milliseconds: 900));
        },
      ),
    );
  }

  testWidgets('167_listen_tab', (t) async {
    final tmp = Directory.systemTemp.createTempSync('listen');
    String moshaf(int id, String name, String server) => jsonEncode({
      'id': id,
      'name': name,
      'server': server,
      'surah_list': List.generate(114, (i) => i + 1).join(','),
      'moshaf_type': 11,
    });
    final names = [
      'مشاري العفاسي',
      'عبد الباسط عبد الصمد',
      'ماهر المعيقلي',
      'سعد الغامدي',
      'محمد صديق المنشاوي',
      'ياسر الدوسري',
    ];
    File('${tmp.path}/reciters.json').writeAsStringSync(
      '{"reciters":[${[for (var i = 0; i < names.length; i++) '{"id":${i + 1},"name":"${names[i]}","moshaf":[${moshaf(i + 1, 'حفص عن عاصم - مرتل', 'https://x/')}]}'].join(',')}]}',
    );
    PathProviderPlatform.instance = _Paths(tmp.path);
    await shot(t, '167_listen_tab', {
      'colorTheme': 'teal',
      'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":26,"a":5}',
    }, const ListenScreen());
  });

  testWidgets('170_mushaf_full_screen', (t) async {
    await shot(
      t,
      '170_mushaf_full_screen',
      {'colorTheme': 'teal', 'printedOffered': true},
      const QuranReaderScreen(initialPage: 2),
      before: (t) async => t.pump(const Duration(seconds: 5)),
    );
  });

  testWidgets('171_mushaf_tap_bar', (t) async {
    await shot(
      t,
      '171_mushaf_tap_bar',
      {'colorTheme': 'teal', 'printedOffered': true},
      const QuranReaderScreen(initialPage: 2),
      before: (t) async {
        await t.pump(const Duration(seconds: 5));
        await t.tapAt(const Offset(20, 400));
        await t.pump(const Duration(milliseconds: 300));
      },
    );
  });

  testWidgets('172_mushaf_landscape', (t) async {
    await shot(
      t,
      '172_mushaf_landscape',
      {'colorTheme': 'teal', 'printedOffered': true},
      const QuranReaderScreen(initialPage: 2),
      size: const Size(760, 360),
    );
  });

  testWidgets('173_tarteel_bar', (t) async {
    await shot(t, '173_tarteel_bar', {
      'colorTheme': 'teal',
      'printedOffered': true,
    }, const QuranReaderScreen(initialPage: 77, tarteel: true));
  });

  testWidgets('174_home_today', (t) async {
    await shot(
      t,
      '174_home_today',
      {'colorTheme': 'teal', 'printedOffered': true},
      null,
      before: (t) async {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
        await t.pump(const Duration(milliseconds: 500));
      },
    );
  });
}
