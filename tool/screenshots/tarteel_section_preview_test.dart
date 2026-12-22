// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة قسم الترتيل (الفيديو الأول والثاني).
//   flutter test tool/screenshots/tarteel_section_preview_test.dart --update-goldens
import 'dart:async';
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/services/printed_mushaf.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'dart:convert';

import 'package:aljoodi/data/ayah_reciters.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/screens/wasaya/wasaya_screen.dart';
import 'package:aljoodi/screens/prayers/prayer_types_screen.dart';
import 'package:aljoodi/screens/prayer_tasbeeh_screen.dart';
import 'package:aljoodi/screens/goals/goals_screen.dart';
import 'package:aljoodi/screens/goals/today_screen.dart';
import 'package:aljoodi/screens/settings/reminders_screen.dart';
import 'package:aljoodi/screens/settings/location_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_recordings_screen.dart';
import 'package:aljoodi/screens/tarteel/tajweed_check_screen.dart';
import 'package:aljoodi/screens/fasting/fasting_screen.dart';
import 'package:aljoodi/services/tajweed_check/tajweed_checker.dart';
import 'dart:typed_data';
import 'package:aljoodi/services/ayah_audio_store.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:aljoodi/screens/tarteel/tarteel_screens.dart';
import 'package:aljoodi/services/tarteel_log.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_voice.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tarteel_model.dart';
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

class _PreviewVoice implements ReciteVoice {
  void Function(String, bool)? onText;
  bool _on = false;
  @override
  bool get listening => _on;
  @override
  Future<String?> start(void Function(String, bool) f) async {
    onText = f;
    _on = true;
    return null;
  }

  @override
  Future<void> stop() async => _on = false;
  @override
  void skipHeard() {}
  @override
  Future<void> dispose() async {}
}

Map<String, Object> _data() {
  final now = DateTime.now();
  String d(int back) => TarteelLog.dayKey(now.subtract(Duration(days: back)));
  return {
    'tarteelDays': jsonEncode({
      for (var i = 0; i < 9; i++)
        d(i): {
          's': 420 + i * 40,
          'w': 120 + i * 9,
          'm': i % 3,
          'p': 1 + i % 2,
          'a': 9 + i,
          'f': i % 2,
        },
    }),
    'tarteelMistakes': jsonEncode({
      '2:6': {
        'n': 4,
        'l': d(0),
        't': 3,
        'w': ['سواء', 'أأنذرتهم'],
      },
      '2:10': {
        'n': 1,
        'l': d(1),
        't': 1,
        'w': ['مرض'],
      },
      '67:3': {
        'n': 2,
        'l': d(2),
        't': 2,
        'w': ['تفاوت'],
      },
    }),
    'tarteelPages': jsonEncode({
      for (var p = 582; p < 604; p++) '$p': {'st': 3, 'd': d(-5), 'l': d(1)},
      '2': {'st': 1, 'd': d(0), 'l': d(1)},
    }),
    'tarteelGoal': 2,
    'tarteelLastPage': 2,
    'khatmaStart': now.subtract(const Duration(days: 10)).toIso8601String(),
    'khatmaPage': 121,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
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
    dir = Directory.systemTemp.createTempSync('tarteel_sec_prev');
    TarteelModels.debugDir = dir;
    final f = File(
      '${dir.path}/${TarteelModels.tiny.file}',
    ).openSync(mode: FileMode.write);
    f.truncateSync(TarteelModels.tiny.bytes);
    f.closeSync();
  });

  Future<void> shot(
    WidgetTester t,
    String name,
    Widget page,
    Future<void> Function()? act, {
    Map<String, Object> extra = const {},
  }) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'language': 'ar',
      'colorTheme': 'teal',
      'reciteEngine': 'tarteel',
      'tarteelModel': 'tiny',
      'quranFullScreen': false,
      ..._data(),
      ...extra,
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

  testWidgets(
    '90_tarteel_home',
    (t) => shot(t, '90_tarteel_home', const TarteelHomeScreen(), null),
  );

  Future<void> reader(
    WidgetTester t,
    String name, {
    bool hide = true,
    Future<void> Function(_PreviewVoice v)? more,
  }) async {
    final v = _PreviewVoice();
    QuranReaderScreenDebug.voice = (_) => v;
    addTearDown(() => QuranReaderScreenDebug.voice = null);
    await shot(
      t,
      name,
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        for (var i = 0; i < 8 && v.onText == null; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        // يبدي من الآية ٢ (اللي قبلها تطلع)، وبعدين يغلط بكلمة
        v.onText!('الذين يؤمنون بالغيب ويقيمون الصلاة', true);
        await t.pump(const Duration(milliseconds: 200));
        v.onText!('ومما رزقناهم ينفقون والذين يؤمنون بما', false);
        await t.pump(const Duration(milliseconds: 200));
        if (more != null) await more(v);
        await t.pump(const Duration(seconds: 2));
      },
      extra: {'tarteelHide': hide},
    );
  }

  testWidgets('91_tarteel_hidden', (t) => reader(t, '91_tarteel_hidden'));

  testWidgets(
    '92_tarteel_follow',
    (t) => reader(t, '92_tarteel_follow', hide: false),
  );

  testWidgets('93_tarteel_listen', (t) async {
    final v = _PreviewVoice();
    QuranReaderScreenDebug.voice = (_) => v;
    addTearDown(() => QuranReaderScreenDebug.voice = null);
    await shot(
      t,
      '93_tarteel_listen',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        for (var i = 0; i < 8 && v.onText == null; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await t.longPress(find.byKey(const Key('tarteel_main')));
        await t.pump(const Duration(seconds: 5));
      },
    );
  });

  testWidgets('94_tarteel_pick_ayat', (t) async {
    final v = _PreviewVoice();
    QuranReaderScreenDebug.voice = (_) => v;
    addTearDown(() => QuranReaderScreenDebug.voice = null);
    await shot(
      t,
      '94_tarteel_pick_ayat',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        for (var i = 0; i < 8 && v.onText == null; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await t.longPress(find.byKey(const Key('tarteel_main')));
        await t.pump(const Duration(seconds: 5));
        await t.tap(find.byKey(const Key('tarteel_listen_settings')));
        await t.pump(const Duration(seconds: 1));
      },
    );
  });

  testWidgets(
    '95_tarteel_mistakes',
    (t) => shot(t, '95_tarteel_mistakes', const TarteelMistakesScreen(), null),
  );

  testWidgets(
    '96_tarteel_stats',
    (t) => shot(t, '96_tarteel_stats', const TarteelStatsScreen(), () async {
      await t.drag(find.byType(Scrollable).first, const Offset(0, -520));
      await t.pump(const Duration(milliseconds: 400));
    }),
  );

  testWidgets(
    '97_font_default',
    (t) => shot(
      t,
      '97_font_default',
      const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(12),
            child: QuranFontPicker(),
          ),
        ),
      ),
      null,
    ),
  );

  testWidgets('99_recordings', (t) async {
    final d = Directory.systemTemp.createTempSync('rec_prev');
    AyahAudioStore.debugDir = d;
    addTearDown(() => AyahAudioStore.debugDir = null);
    final r = kAyahReciters.first;
    final rd = Directory('${d.path}/${r.id}')..createSync();
    for (final s in [1, 112, 113, 114]) {
      for (var a = 1; a <= QuranService.surah(s).ayahCount; a++) {
        File(
          '${rd.path}/${PlayerService.globalAyah(s, a)}.mp3',
        ).writeAsBytesSync(List.filled(90000, 1));
      }
    }
    await shot(t, '99_recordings', const TarteelRecordingsScreen(), () async {
      await t.tap(find.byKey(Key('rec_${r.id}')));
      await t.pump(const Duration(seconds: 1));
    });
  });

  testWidgets(
    '100_prayer_bell',
    (t) => shot(
      t,
      '100_prayer_bell',
      Scaffold(body: HomeScreen(onOpenTab: (_) {})),
      () async {
        unawaited(
          Scrollable.ensureVisible(
            t.element(find.byKey(const Key('bell_fajr'))),
            alignment: 0.15,
          ),
        );
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 400));
      },
      extra: {
        'prayerMuted': ['dhuhr', 'asr'],
      },
    ),
  );

  Map<String, Object> dayData() {
    final n = DateTime.now();
    String k(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final today = k(n);
    final raw = '${n.year}-${n.month}-${n.day}';
    return {
      'prayedDay': today,
      'prayedList': ['fajr', 'dhuhr', 'asr'],
      'dhikrDay': today,
      'dhikrCount': 133,
      'istighfarCount': 100,
      'quranReadDay': today,
      'quranReadSecs': 360,
      'adhkar_morning': jsonEncode({
        'day': raw,
        'p': {for (var i = 0; i < 40; i++) '$i': 100},
      }),
      'adhkar_after_fajr': jsonEncode({
        'day': raw,
        'p': {'0': 3, '1': 1},
      }),
      'dayPct': jsonEncode({
        for (var i = 1; i < 7; i++)
          k(DateTime(n.year, n.month, n.day - i)): [
            40,
            65,
            80,
            55,
            100,
            70,
          ][i - 1],
      }),
    };
  }

  testWidgets(
    '101_widget_size',
    (t) => shot(t, '101_widget_size', const WidgetScreen(), null),
  );

  testWidgets(
    '102_today',
    (t) => shot(t, '102_today', const TodayScreen(), null, extra: dayData()),
  );

  testWidgets(
    '103_home_today_duas',
    (t) => shot(
      t,
      '103_home_today_duas',
      Scaffold(body: HomeScreen(onOpenTab: (_) {})),
      () async {
        await t.drag(find.byType(Scrollable).last, const Offset(0, -560));
        await t.pump(const Duration(milliseconds: 300));
        final card = find.byKey(const ValueKey('home_today'));
        if (card.evaluate().isNotEmpty) {
          unawaited(Scrollable.ensureVisible(t.element(card), alignment: 0.05));
        }
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 400));
      },
      extra: {...dayData(), 'quranReadSecs': 400, 'lastQuranPage': 50},
    ),
  );

  testWidgets(
    '104_auto_location',
    (t) => shot(t, '104_auto_location', const LocationScreen(), null),
  );

  // ---------------- 1.8.0 ----------------
  testWidgets('105_reader_stop', (t) async {
    PlayerService.now.value = const NowPlaying('سورة الفاتحة', 'الآية ٢');
    addTearDown(() => PlayerService.now.value = null);
    await shot(
      t,
      '105_reader_stop',
      const QuranReaderScreen(initialPage: 1),
      null,
    );
  });

  Future<void> scrollTo(WidgetTester t, Key key) async {
    for (var i = 0; i < 12 && find.byKey(key).evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 200));
    }
    final f = find.byKey(key);
    if (f.evaluate().isNotEmpty) {
      unawaited(Scrollable.ensureVisible(t.element(f), alignment: 0.1));
    }
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets(
    '106_clock_styles',
    (t) => shot(
      t,
      '106_clock_styles',
      const WidgetScreen(),
      () => scrollTo(t, const ValueKey('clock_style_card')),
      extra: {
        'clockStyle': 'classic',
        'clockMarker': 'star',
        'widgetTheme': 'gold',
      },
    ),
  );

  testWidgets(
    '107_adhan_options',
    (t) => shot(
      t,
      '107_adhan_options',
      const SettingsScreen(),
      () async {
        await t.drag(find.byType(Scrollable).last, const Offset(0, -1120));
        await t.pump(const Duration(milliseconds: 400));
      },
      extra: {
        'adhanButtonsStop': true,
        'beforeWake': true,
        'notifyBefore': true,
      },
    ),
  );

  testWidgets(
    '108_rate',
    (t) => shot(
      t,
      '108_rate',
      const SettingsScreen(),
      () => scrollTo(t, const ValueKey('rate_app')),
    ),
  );

  testWidgets(
    '109_glass_home',
    (t) => shot(
      t,
      '109_glass_home',
      Scaffold(body: HomeScreen(onOpenTab: (_) {})),
      null,
      extra: {'uiStyle': 'glass', 'colorTheme': 'teal'},
    ),
  );

  testWidgets(
    '110_glass_quran',
    (t) => shot(
      t,
      '110_glass_quran',
      const SurahListScreen(),
      null,
      extra: {
        'uiStyle': 'glass',
        'stopSurah': 6,
        'stopAyah': 14,
        'lastQuranPage': 300,
        'lastQuranSurah': 18,
        'lastQuranAyah': 1,
      },
    ),
  );

  testWidgets('111_tarteel_bar', (t) => reader(t, '111_tarteel_bar'));

  testWidgets('112_tarteel_nav', (t) async {
    final v = _PreviewVoice();
    QuranReaderScreenDebug.voice = (_) => v;
    addTearDown(() => QuranReaderScreenDebug.voice = null);
    await shot(
      t,
      '112_tarteel_nav',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        for (var i = 0; i < 8 && v.onText == null; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await t.tap(find.byKey(const Key('tarteel_nav')));
        await t.pump(const Duration(milliseconds: 600));
        t
            .widget<SegmentedButton<String>>(find.byKey(const Key('nav_tabs')))
            .onSelectionChanged!({'hizb'});
        await t.pump(const Duration(milliseconds: 600));
      },
      extra: {
        'tarteelRecent': jsonEncode([
          [2, 2, 1],
          [164, 7, 117],
          [582, 78, 1],
        ]),
      },
    );
  });

  testWidgets(
    '113_tarteel_challenge',
    (t) => shot(
      t,
      '113_tarteel_challenge',
      const TarteelHomeScreen(),
      () => scrollTo(t, const Key('tarteel_challenge')),
    ),
  );

  for (final look in ['ring', 'disc', 'amber']) {
    testWidgets(
      '114_tasbeeh_$look',
      (t) => shot(
        t,
        '114_tasbeeh_$look',
        const TasbeehScreen(),
        null,
        extra: {
          'tasbeehLook': look,
          'beadColor': look == 'amber' ? 'amber' : 'emerald',
          'tasbeehGoal': 300,
          'tasbeeh': jsonEncode({'subhan': 21}),
          'tasbeehLog': jsonEncode({
            for (var d = 0; d < 7; d++)
              () {
                final x = DateTime.now().subtract(Duration(days: d));
                return '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
              }(): [
                120,
                300,
                80,
                210,
                0,
                330,
                150,
              ][d],
          }),
        },
      ),
    );
  }

  testWidgets(
    '115_prayer_jars',
    (t) => shot(t, '115_prayer_jars', const PrayerTasbeehScreen(), () async {
      for (var i = 0; i < 52; i++) {
        await t.tap(find.byKey(const ValueKey('ptas_circle')));
        await t.pump(const Duration(milliseconds: 20));
      }
    }, extra: {'tasbeehLook': 'jars'}),
  );

  testWidgets(
    '116_prayer_jars_done',
    (t) =>
        shot(t, '116_prayer_jars_done', const PrayerTasbeehScreen(), () async {
          for (var i = 0; i < 100; i++) {
            await t.tap(find.byKey(const ValueKey('ptas_circle')));
            await t.pump(const Duration(milliseconds: 10));
          }
          await scrollTo(t, const Key('ptas_share'));
        }, extra: {'tasbeehLook': 'jars'}),
  );

  testWidgets(
    '117_tasbeeh_settings',
    (t) => shot(t, '117_tasbeeh_settings', const TasbeehScreen(), () async {
      await t.tap(find.byIcon(Icons.tune).first);
      await t.pump(const Duration(milliseconds: 700));
      await t.drag(
        find.byKey(const Key('bead_sound_wood')),
        const Offset(0, -260),
      );
      await t.pump(const Duration(milliseconds: 500));
    }, extra: {'tasbeehLockOn': true}),
  );

  testWidgets(
    '118_home_hourglass',
    (t) => shot(
      t,
      '118_home_hourglass',
      HomeScreen(onOpenTab: (_) {}),
      null,
      extra: {'clockStyle': 'hourglass'},
    ),
  );

  testWidgets(
    '119_wasaya_seven',
    (t) => shot(t, '119_wasaya_seven', const WasayaScreen(), () async {
      await t.tap(find.byKey(const ValueKey('was_seven')));
      await t.pump(const Duration(milliseconds: 600));
    }),
  );

  testWidgets(
    '120_prayers_sahw',
    (t) => shot(t, '120_prayers_sahw', const PrayerTypesScreen(), () async {
      await scrollTo(t, const ValueKey('pt_sahw'));
      await t.tap(find.byKey(const ValueKey('pt_sahw')));
      await t.pump(const Duration(milliseconds: 600));
      await t.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await t.pump(const Duration(milliseconds: 400));
    }),
  );

  testWidgets(
    '121_home_3d',
    (t) => shot(t, '121_home_3d', HomeScreen(onOpenTab: (_) {}), () async {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -900));
      await t.pump(const Duration(milliseconds: 500));
    }, extra: {'uiStyle': '3d', 'clockStyle': 'hourglass'}),
  );

  // «صحّح تجويدي»: آية غافر ٢٦ والكلمة الرابعة ما انقرأت (مخرجات النموذج
  // الحقيقية محفوظة بملف الفحص)
  Future<void> tajweedShot(
    WidgetTester t,
    String name,
    String kase, {
    bool sheet = false,
  }) async {
    final dir = Directory.systemTemp.createTempSync('tjp');
    TarteelModels.debugDir = dir;
    for (final f in TajweedFiles.all) {
      File('${dir.path}/${f.file}').writeAsBytesSync(Uint8List(f.bytes));
    }
    final fx =
        jsonDecode(
              utf8.decode(
                gzip.decode(
                  File(
                    'test/tajweed_check/fixtures/tajweed_ghafir26.json.gz',
                  ).readAsBytesSync(),
                ),
              ),
            )
            as Map<String, dynamic>;
    final c = (fx['cases'] as List).cast<Map>().firstWhere(
      (c) => c['name'] == kase,
    );
    final lp = [for (final v in c['lp'] as List) (v as num).toDouble()];
    TajweedChecker.debugInfer = (_, _) async => lp;
    TajweedChecker.debugSurah = (_) =>
        List.filled(26, (fx['refs'] as Map)[c['ref']]);
    TajweedCheckScreen.debugRecord = () async =>
        Float32List((c['samples'] as int) - 12800);
    addTearDown(() {
      TarteelModels.debugDir = null;
      TajweedChecker.debugInfer = null;
      TajweedChecker.debugSurah = null;
      TajweedCheckScreen.debugRecord = null;
    });
    await shot(
      t,
      name,
      const TajweedCheckScreen(surah: 40, ayah: 26),
      () async {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump(const Duration(milliseconds: 300));
        await t.tap(find.byKey(const Key('tajweed_record')));
        for (
          var i = 0;
          i < 60 && find.byKey(const Key('tajweed_result')).evaluate().isEmpty;
          i++
        ) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await t.pump(const Duration(milliseconds: 100));
        }
        if (sheet) {
          final w = find.byKey(const Key('tajweed_w_3'));
          await t.ensureVisible(w);
          await t.tap(w);
          await t.pump(const Duration(milliseconds: 800));
        }
      },
    );
  }

  testWidgets(
    '122_tajweed_skipped',
    (t) => tajweedShot(t, '122_tajweed_skipped', 'skipped', sheet: true),
  );
  testWidgets(
    '123_tajweed_mixed',
    (t) => tajweedShot(t, '123_tajweed_mixed', 'mixed'),
  );

  testWidgets(
    '124_fasting_calendar',
    (t) => shot(
      t,
      '124_fasting_calendar',
      const FastingScreen(),
      () async {
        await t.drag(find.byType(Scrollable).last, const Offset(0, -330));
        await t.pump(const Duration(milliseconds: 400));
      },
      extra: {'qadaOwed': 4, 'fastLog': '{"2026-12-14":"v","2026-12-18":"q"}'},
    ),
  );

  testWidgets(
    '125_goals_excuse',
    (t) => shot(
      t,
      '125_goals_excuse',
      const GoalsScreen(),
      () async {
        await t.drag(find.byType(Scrollable).last, const Offset(0, -260));
        await t.pump(const Duration(milliseconds: 400));
      },
      extra: {
        'goalsSelected': [
          'five_prayers',
          'parents',
          'sadaqa',
          'help_others',
          'salawat',
        ],
        'goalsExcuseDays': [SettingsService.dayKey(DateTime.now())],
      },
    ),
  );

  testWidgets(
    '126_backup',
    (t) => shot(t, '126_backup', const SettingsScreen(), () async {
      const k = ValueKey('backup_save');
      for (var i = 0; i < 40 && find.byKey(k).evaluate().isEmpty; i++) {
        await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
        await t.pump(const Duration(milliseconds: 200));
      }
      await t.ensureVisible(find.byKey(k));
      await t.drag(find.byType(Scrollable).last, const Offset(0, -350));
      await t.pump(const Duration(milliseconds: 400));
    }),
  );

  testWidgets(
    '127_sunrise_alert',
    (t) => shot(
      t,
      '127_sunrise_alert',
      const RemindersScreen(),
      () => scrollTo(t, const Key('sunrise_alert')),
      extra: {'sunriseOn': true, 'sunriseMinutes': 15},
    ),
  );

  testWidgets(
    '128_black_night',
    (t) => shot(
      t,
      '128_black_night',
      Scaffold(body: HomeScreen(onOpenTab: (_) {})),
      null,
      extra: {'appTheme': 'dark', 'blackNight': true},
    ),
  );

  // ---------- المصحف المطبوع (صفحات المجمع: المعاينة ما تنرفع للمستودع) ----------
  Future<void> printedShot(
    WidgetTester t,
    String name,
    Widget page, {
    Future<void> Function()? act,
    Map<String, Object> extra = const {},
  }) async {
    const dir = '/home/user/scratch/mpout_root';
    if (!Directory('$dir/mushaf').existsSync()) {
      markTestSkipped('ما بيه صفحات مطبوعة بهالجهاز');
      return;
    }
    PrintedMushaf.debugDir = dir;
    addTearDown(() => PrintedMushaf.debugDir = null);
    await t.runAsync(PrintedMushaf.refresh);
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'language': 'ar',
      'colorTheme': 'teal',
      ...extra,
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
    // الصور ما تنرسم بالاختبار (فك الصور يحتاج المحرّك الحقيقي): صورة الصفحة
    // تنحط بمكانها بعدين من ملف الصفحة نفسه (tool/screenshots/printed_compose.py)
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pump(const Duration(milliseconds: 800));
    if (act != null) await act();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('preview_private/$name.png'),
    );
  }

  testWidgets(
    '129_printed_page',
    (t) => printedShot(
      t,
      '129_printed_page',
      const QuranReaderScreen(initialPage: 3),
      extra: {'printedMushaf': true, 'quranFullScreen': true},
    ),
  );

  testWidgets(
    '130_printed_night',
    (t) => printedShot(
      t,
      '130_printed_night',
      const QuranReaderScreen(initialPage: 3),
      extra: {
        'printedMushaf': true,
        'quranFullScreen': true,
        'nightMode': true,
      },
    ),
  );

  testWidgets(
    '131_printed_picker',
    (t) => printedShot(
      t,
      '131_printed_picker',
      const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(12),
          child: QuranFontPicker(),
        ),
      ),
    ),
  );

  // ---------- شاشة الجودي فوق القفل ----------
  testWidgets(
    '132_lock_dial',
    (t) => shot(
      t,
      '132_lock_dial',
      const LockScreenPage(),
      null,
      extra: {'lockScreenFace': 'dial', 'lockScreenColor': 'red'},
    ),
  );

  testWidgets(
    '133_lock_hourglass',
    (t) => shot(
      t,
      '133_lock_hourglass',
      const LockScreenPage(),
      null,
      extra: {'lockScreenFace': 'hourglass', 'lockScreenColor': 'gold'},
    ),
  );

  testWidgets(
    '134_lock_digital',
    (t) => shot(
      t,
      '134_lock_digital',
      const LockScreenPage(),
      null,
      extra: {'lockScreenFace': 'digital', 'lockScreenColor': 'emerald'},
    ),
  );

  testWidgets(
    '135_lock_tasbeeh',
    (t) => shot(t, '135_lock_tasbeeh', const LockScreenPage(), () async {
      await t.tap(find.byKey(const ValueKey('lock_switch_page')));
      await t.pump(const Duration(milliseconds: 600));
    }, extra: {'tasbeehLook': 'amber'}),
  );

  testWidgets(
    '136_lock_settings',
    (t) => shot(
      t,
      '136_lock_settings',
      const WidgetScreen(),
      () => scrollTo(t, const ValueKey('lock_screen_card')),
      extra: {'lockScreenOn': true},
    ),
  );
}
