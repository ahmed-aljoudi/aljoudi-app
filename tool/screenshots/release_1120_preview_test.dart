// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة 1.12.0 الكاملة (القراءة والاستماع السهل، الأسهم، مسبحة القفل، تصليح التجويد).
//   flutter test tool/screenshots/release_1120_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/widgets/surah_search_picker.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:aljoodi/theme/app_theme.dart';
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

  testWidgets('150_lock_tasbeeh_sound', (t) async {
    await shot(
      t,
      '150_lock_tasbeeh_sound',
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
  testWidgets(
    '151_reader_arrows_tajweed_fixed',
    (t) => shot(
      t,
      '151_reader_arrows_tajweed_fixed',
      {
        'colorTheme': 'teal',
        'printedOffered': true,
        'tajweedColors': true,
        'quranFullScreen': false,
        'quranFontSize': 26.0,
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
  testWidgets(
    '152_verse_quick',
    (t) => shot(
      t,
      '152_verse_quick',
      {'colorTheme': 'teal'},
      Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Material(
            child: VerseSheet(
              surah: 18,
              ayah: 10,
              text: QuranService.verse(18, 10),
              reference: QuranService.reference(18, 10, 10),
              onShare: (_) async {},
              onCopy: () async {},
            ),
          ),
        ),
      ),
    ),
  );
  testWidgets(
    '153_view_sheet',
    (t) => shot(
      t,
      '153_view_sheet',
      {'colorTheme': 'teal', 'printedOffered': true, 'quranFullScreen': false},
      const QuranReaderScreen(initialPage: 293),
      before: (t) async {
        await t.tap(find.byIcon(Icons.tune).first);
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets(
    '154_printed_offer',
    (t) => shot(
      t,
      '154_printed_offer',
      {'colorTheme': 'teal', 'quranFullScreen': false},
      const QuranReaderScreen(initialPage: 293),
      before: (t) async {
        await t.pump(const Duration(milliseconds: 900));
      },
    ),
  );
  testWidgets('155_surah_search', (t) async {
    await shot(
      t,
      '155_surah_search',
      {'colorTheme': 'teal'},
      Builder(
        builder: (c) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => showSurahSearchPicker(c),
              child: const Text('go'),
            ),
          ),
        ),
      ),
      before: (t) async {
        await t.tap(find.text('go'));
        await t.pump(const Duration(milliseconds: 900));
        await t.enterText(
          find.byKey(const ValueKey('surah_search_field')),
          'الكهف',
        );
        await t.pump(const Duration(milliseconds: 600));
      },
    );
  });
  testWidgets(
    '156_listen_card',
    (t) => shot(
      t,
      '156_listen_card',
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

  testWidgets('157_tajweed_marks_fixed', (t) async {
    // نفس كلمات صورة أحمد (البقرة ٤٣) والألف الصغيرة ملوّنة وحدها: هسه تبقى ويا حرفها
    // النص من ملف المصحف الموثوق بالتطبيق (البقرة ٤٣) بدون أي تغيير،
    // والألف الصغيرة ملوّنة وحدها مثل ما يجي من خدمة التجويد
    final hafs = File('assets/data/quran_hafs.txt').readAsLinesSync();
    final src = hafs[7 + 42].replaceAll('\u0670', '[n[\u0670]');
    final pieces = Tajweed.parse(src);
    await shot(
      t,
      '157_tajweed_marks_fixed',
      {'colorTheme': 'teal'},
      Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text.rich(
                TextSpan(
                  children: [
                    for (final p in pieces)
                      TextSpan(
                        text: AppTheme.qt(p.text),
                        style: TextStyle(color: p.rule?.colorOn(false)),
                      ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTheme.quranFont,
                  fontSize: 34,
                  height: 2,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  });
}
