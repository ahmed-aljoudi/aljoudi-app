// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة الأفكار المعتمدة للتحديث بعد 1.16.0 (أحمد ٣١ ك١):
//   flutter test tool/screenshots/next_after_1160_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/goals/today_screen.dart';
import 'package:aljoodi/screens/heart_screen.dart';
import 'package:aljoodi/screens/tarteel/hifz_test_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/screens/quran/ayah_card_screen.dart';
import 'package:aljoodi/screens/quran/bookmarks_screen.dart';
import 'package:aljoodi/screens/quran/journal_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/sleep_timer.dart';
import 'package:aljoodi/widgets/app_bar.dart';
import 'package:aljoodi/widgets/mini_player.dart';
import 'package:aljoodi/widgets/sleep_timer_card.dart';
import 'package:aljoodi/screens/settings/reminders_screen.dart';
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
      matchesGoldenFile('preview/next/$name.png'),
    );
  }

  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('next');
    PathProviderPlatform.instance = _Paths(tmp.path);
  });
  for (final lang in ['ar', 'en']) {
    testWidgets('qada off $lang', (t) async {
      await shot(
        t,
        'qada_off_$lang',
        {'language': lang},
        const TodayScreen(),
        size: const Size(360, 1500),
      );
    });
    testWidgets('qada on $lang', (t) async {
      await shot(
        t,
        'qada_on_$lang',
        {'language': lang, 'prayerQadaOn': true, 'prayerQada': 124},
        const TodayScreen(),
        size: const Size(360, 1500),
      );
    });
    testWidgets('after minutes $lang', (t) async {
      await shot(
        t,
        'after_minutes_$lang',
        {
          'language': lang,
          'afterFajrMaghribOn': true,
          'afterPrayerMinutes': 15,
        },
        const RemindersScreen(),
        size: const Size(360, 900),
        before: (t) async {
          await t.scrollUntilVisible(
            find.byKey(const ValueKey('after_minutes_row')),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          await Scrollable.ensureVisible(
            t.element(find.byKey(const ValueKey('after_minutes_row'))),
            alignment: 0.6,
          );
        },
      );
    });
    testWidgets('sleep timer $lang', (t) async {
      PlayerService.now.value = const NowPlaying(
        'سورة الملك',
        'مشاري العفاسي',
        surah: 67,
      );
      addTearDown(() {
        SleepTimer.debugReset();
        PlayerService.now.value = null;
      });
      SleepTimer.choice.value = 30;
      SleepTimer.left.value = const Duration(minutes: 29, seconds: 41);
      await shot(
        t,
        'sleep_timer_$lang',
        {'language': lang},
        Builder(
          builder: (c) => Scaffold(
            appBar: JAppBar(title: Text(c.tr('ltile_audio_only'))),
            bottomNavigationBar: const PlayerBar(),
            body: ListView(children: const [SleepTimerCard()]),
          ),
        ),
        size: const Size(360, 720),
      );
    });
    testWidgets('ayah note $lang', (t) async {
      await shot(
        t,
        'ayah_note_$lang',
        {
          'language': lang,
          'favAyahs':
              '[{"page":252,"surah":13,"ayah":28,"date":"2026-12-31T10:00:00"},{"page":49,"surah":2,"ayah":286,"date":"2026-12-30T10:00:00"}]',
          'ayahNotes': '{"13:28":"أرجعلها كل ما يضيق صدري"}',
        },
        BookmarksScreen(onOpen: (_) async {}),
        size: const Size(360, 720),
      );
    });
    testWidgets('journal $lang', (t) async {
      await shot(
        t,
        'journal_$lang',
        {
          'language': lang,
          'journal':
              '[{"id":"2","date":"2026-12-31T21:00:00","text":"اليوم ضاق صدري من الشغل، قريت أذكار المساء وارتاحت نفسي."},{"id":"1","date":"2026-12-30T20:00:00","text":"أدعو لأهلي بالصحة والعافية."}]',
        },
        const JournalScreen(),
        size: const Size(360, 720),
      );
    });
    testWidgets('saved with journal $lang', (t) async {
      await shot(
        t,
        'saved_journal_$lang',
        {
          'language': lang,
          'favAyahs':
              '[{"page":252,"surah":13,"ayah":28,"date":"2026-12-31T10:00:00"}]',
        },
        BookmarksScreen(onOpen: (_) async {}),
        size: const Size(360, 720),
      );
    });
    testWidgets('heart $lang', (t) async {
      await shot(
        t,
        'heart_$lang',
        {'language': lang},
        const HeartScreen(),
        size: const Size(360, 1700),
      );
    });
    testWidgets('home heart $lang', (t) async {
      await shot(
        t,
        'home_heart_$lang',
        {'language': lang, 'heartOn': true},
        null,
        size: const Size(360, 1300),
      );
    });
    testWidgets('dua image $lang', (t) async {
      await shot(
        t,
        'dua_image_$lang',
        {'language': lang},
        const AyahCardScreen(
          text:
              'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ، وَغَلَبَةِ الرِّجَالِ.',
          reference: 'رواه البخاري (٦٣٦٣)',
          quran: false,
        ),
        size: const Size(360, 860),
      );
    });
    testWidgets('hadith image $lang', (t) async {
      await shot(
        t,
        'hadith_image_$lang',
        {'language': lang},
        const AyahCardScreen(
          text:
              'ما يُصيبُ المُسلِمَ مِن نَصَبٍ ولا وصَبٍ، ولا هَمٍّ ولا حُزنٍ، ولا أذًى ولا غَمٍّ، حتَّى الشَّوكةِ يُشاكُها، إلَّا كَفَّرَ اللهُ بها مِن خَطاياه.',
          reference: 'رواه البخاري (٥٦٤١) ومسلم (٢٥٧٣)',
          quran: false,
          hadith: true,
        ),
        size: const Size(360, 860),
      );
    });
    testWidgets('hifz test $lang', (t) async {
      await shot(
        t,
        'hifz_test_$lang',
        {'language': lang},
        const HifzTestScreen(surah: 112, seed: 3),
        size: const Size(360, 860),
        before: (t) async {
          await t.tap(
            find.byKey(const ValueKey('hifz_word_2')).first,
            warnIfMissed: false,
          );
        },
      );
    });
    testWidgets('tarteel tile $lang', (t) async {
      await shot(
        t,
        'tarteel_tiles_$lang',
        {'language': lang},
        const TarteelHomeScreen(),
        size: const Size(360, 1400),
      );
    });
  }
}
