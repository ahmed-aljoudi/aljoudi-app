import 'dart:convert';
// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة 1.13.0 الكاملة (صفحة القرآن، المصحف للقراءة، الضغطة المطوّلة، تنزيل مصاحف).
//   flutter test tool/screenshots/release_1130_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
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

  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('listen1144');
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
      'أحمد النفيس',
      'محمد صديق المنشاوي',
    ];
    File('${tmp.path}/reciters.json').writeAsStringSync(
      '{"reciters":[${[for (var i = 0; i < names.length; i++) '{"id":${i + 1},"name":"${names[i]}","moshaf":[${moshaf(i + 1, 'حفص عن عاصم - مرتل', 'https://x/')}]}'].join(',')}]}',
    );
    File('${tmp.path}/radios.json').writeAsStringSync(
      jsonEncode({
        'radios': [
          {'id': 109082, 'name': 'إذاعة القرآن الكريم', 'url': 'https://x/1'},
          {'id': 108, 'name': 'إذاعة تلاوات خاشعة', 'url': 'https://x/2'},
          {'id': 109, 'name': 'إذاعة الرقية الشرعية', 'url': 'https://x/3'},
          {'id': 5, 'name': 'إذاعة مشاري العفاسي', 'url': 'https://x/4'},
        ],
      }),
    );
    File('${tmp.path}/live_tv.json').writeAsStringSync(
      jsonEncode({
        'livetv': [
          {'id': 1, 'name': 'قناة القرآن الكريم (مكة)', 'url': 'https://x/tv1'},
          {
            'id': 2,
            'name': 'قناة السنة النبوية (المدينة)',
            'url': 'https://x/tv2',
          },
        ],
      }),
    );
    PathProviderPlatform.instance = _Paths(tmp.path);
  });

  testWidgets('l1144_0_main', (t) async {
    await shot(t, 'l1144_0_main', {'colorTheme': 'teal'}, const ListenScreen());
  });

  for (final (name, mode) in [
    ('l1144_1_mushaf', 'mushaf'),
    ('l1144_2_tafsir', 'tafsir'),
    ('l1144_3_audio', 'audio'),
    ('l1144_4_live', 'live'),
    ('l1144_5_radio', 'radio'),
  ]) {
    testWidgets(name, (t) async {
      await shot(
        t,
        name,
        {
          'colorTheme': 'teal',
          'listenMode': mode,
          'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":1,"a":3}',
        },
        ListenSectionScreen(mode: mode),
        before: (t) async {
          for (var i = 0; i < 20; i++) {
            await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 200)),
            );
            await t.pump(const Duration(milliseconds: 200));
          }
        },
      );
    });
  }

  testWidgets('l1144_6_from_where', (t) async {
    await shot(
      t,
      'l1144_6_from_where',
      {
        'colorTheme': 'teal',
        'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":18,"a":10}',
      },
      const ListenSectionScreen(mode: 'mushaf'),
      before: (t) async {
        await t.tap(find.byKey(const ValueKey('listen_pick_surah')));
        await t.pump(const Duration(milliseconds: 800));
        await t.enterText(
          find.byKey(const ValueKey('surah_search_field')),
          'الكهف',
        );
        await t.pump(const Duration(milliseconds: 500));
        await t.tap(find.byKey(const ValueKey('surah_pick_18')));
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
      },
    );
  });

  testWidgets('l1144_7_sounds', (t) async {
    await shot(
      t,
      'l1144_7_sounds',
      {'colorTheme': 'teal'},
      const AlertSoundsScreen(),
      before: (t) async {
        final f = find.byKey(const ValueKey('builtin_sounds_card'));
        await t.scrollUntilVisible(
          f,
          300,
          scrollable: find.byType(Scrollable).last,
        );
        await t.pump(const Duration(milliseconds: 300));
      },
    );
  });

  // الضغطة المطوّلة على آية: «صوت مع مصحف» بدون «التفسير»، والقراءة وياه
  for (final listening in [true, false]) {
    testWidgets('l1144_8_ayah_menu_${listening ? 'listen' : 'read'}', (
      t,
    ) async {
      await shot(
        t,
        'l1144_8_ayah_menu_${listening ? 'listen' : 'read'}',
        {'language': 'ar'},
        const Scaffold(body: SizedBox.expand()),
        size: const Size(360, 860),
        before: (t) async {
          final ctx = t.element(find.byType(Scaffold).last);
          showModalBottomSheet<void>(
            context: ctx,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (_) => VerseSheet(
              listening: listening,
              surah: 2,
              ayah: 8,
              text: QuranService.verse(2, 8),
              reference: QuranService.reference(2, 8, 8),
              onShare: (_) async {},
              onCopy: () async {},
            ),
          );
          await t.pump();
          await t.pump(const Duration(milliseconds: 800));
        },
      );
    });
  }

  testWidgets('l1144_9_tajweed', (t) async {
    await shot(
      t,
      'l1144_9_tajweed',
      {'language': 'ar'},
      const ListenSectionScreen(mode: 'tajweed'),
      size: const Size(360, 900),
    );
  });

  for (final ch in ['noon', 'madd', 'raa', 'colors', 'waqf_marks']) {
    testWidgets('l1144_9_tajweed_$ch', (t) async {
      await shot(
        t,
        'l1144_9_tajweed_$ch',
        {'language': 'ar'},
        const ListenSectionScreen(mode: 'tajweed'),
        size: const Size(360, 1400),
        before: (t) async {
          final k = find.byKey(ValueKey('tj_ch_$ch'));
          await t.scrollUntilVisible(k, 200);
          await t.tap(k);
          await t.pump();
          await t.pump(const Duration(milliseconds: 600));
          await t.drag(find.byType(ListView).first, const Offset(0, -250));
          await t.pump(const Duration(milliseconds: 300));
        },
      );
    });
  }

  testWidgets('l1145_home', (t) async {
    await shot(
      t,
      'l1145_home',
      {'language': 'ar'},
      null,
      size: const Size(360, 2000),
      before: (t) async {
        await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
        await t.pump(const Duration(milliseconds: 400));
      },
    );
  });

  for (final k in [
    'general',
    'prayer',
    'adhkar',
    'listen_mushaf',
    'listen_audio',
    'quran',
  ]) {
    testWidgets('l1145_settings_$k', (t) async {
      await shot(
        t,
        'l1145_settings_$k',
        {'language': 'ar'},
        k == 'general'
            ? const SettingsScreen()
            : SectionSettingsScreen(kind: k),
        size: Size(360, k == 'general' || k == 'prayer' ? 1500 : 720),
      );
    });
  }
}
