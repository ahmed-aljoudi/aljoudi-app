// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة نسخة ١.١٥.٤ (صور حقيقية من شاشات التطبيق نفسها):
//   flutter test tool/screenshots/release_1154_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/screens/kids/kids_screen.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';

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
    tmp = Directory.systemTemp.createTempSync('rel1154');
    PathProviderPlatform.instance = _Paths(tmp.path);
  });

  // أحمد ٢٨ ك١ «إي شيله»: جرس الكتم بالرئيسية بس، مو بصفحة الصوت
  testWidgets('r1154_sounds_no_bell', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    await shot(
      t,
      'r1154_sounds_no_bell',
      {'colorTheme': 'teal'},
      const AlertSoundsScreen(prayer: 'fajr'),
      size: const Size(360, 900),
      before: (t) async {
        expect(find.byKey(const Key('sound_bell_fajr')), findsNothing);
        expect(find.byKey(const Key('sound_row_fajr')), findsOneWidget);
      },
    );
  });

  // «شاشة الجودي متوقفة، اضغط لتشغيلها» + آخر ظهور
  testWidgets('r1154_lock_stopped', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    var started = 0;
    var running = false;
    final last = DateTime.now().copyWith(hour: 9, minute: 5);
    const ch = MethodChannel('aljoodi/lock_screen');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(ch, (c) async {
      switch (c.method) {
        case 'canOverlay':
          return true;
        case 'status':
          return {'running': running, 'lastShown': last.millisecondsSinceEpoch};
        case 'start':
          started++;
          running = true;
          return true;
      }
      return true;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(ch, null),
    );
    await shot(
      t,
      'r1154_lock_stopped',
      {'colorTheme': 'teal', 'lockScreenOn': true},
      const LockSettingsScreen(),
      size: const Size(360, 900),
      before: (t) async {
        expect(
          find.byKey(const ValueKey('lock_screen_stopped')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('lock_screen_last_shown')),
          findsOneWidget,
        );
        expect(started, 0);
      },
    );
    // الضغط على «تشغيل» يشغّلها والتنبيه يختفي
    await t.runAsync(() async {
      await t.tap(find.text('تشغيل'));
      await Future<void>.delayed(const Duration(milliseconds: 1300));
    });
    await t.pump(const Duration(milliseconds: 300));
    expect(started, greaterThan(0));
    expect(find.byKey(const ValueKey('lock_screen_stopped')), findsNothing);
  });

  testWidgets('r1154_quran_fonts', (t) async {
    await shot(
      t,
      'r1154_quran_fonts',
      {'colorTheme': 'teal'},
      const Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: QuranFontPicker(),
          ),
        ),
      ),
      size: const Size(360, 1700),
      before: (t) async {
        expect(find.text('أميري قرآن'), findsOneWidget);
        expect(find.textContaining('الأصلي'), findsNothing);
      },
    );
  });

  testWidgets('r1154_kids_note', (t) async {
    await shot(
      t,
      'r1154_kids_note',
      {'colorTheme': 'teal'},
      const KidsScreen(),
      size: const Size(360, 1500),
      before: (t) async {
        expect(
          find.textContaining('بزر القلم بجانب «الأقسام»'),
          findsOneWidget,
        );
        expect(find.textContaining('ترتيب الرئيسية'), findsNothing);
      },
    );
  });

  // الجرس انشال من الصفحة: اختيار صوت يرجّع الصلاة المكتومة من جرس الرئيسية
  testWidgets('r1154_pick_sound_unmutes', (t) async {
    SystemService.debugAndroid = true;
    addTearDown(() => SystemService.debugAndroid = null);
    late SettingsService s;
    await shot(
      t,
      'r1154_pick_sound_unmutes',
      {'colorTheme': 'teal', 'mutedPrayers': '["dhuhr"]'},
      const AlertSoundsScreen(),
      size: const Size(360, 2000),
      before: (t) async {
        s = AppScope.read(t.element(find.byKey(const Key('sound_row_dhuhr'))));
        await s.setPrayerMuted('dhuhr', true);
        await t.pump();
        expect(s.isPrayerMuted('dhuhr'), isTrue);
        await t.ensureVisible(find.byKey(const Key('sound_row_dhuhr')));
        await t.pump();
        await t.tap(find.byKey(const Key('sound_row_dhuhr')));
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
        final calm = find.text('أذان: أذان هادئ').last;
        await t.ensureVisible(calm);
        await t.tap(calm);
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
        expect(s.isPrayerMuted('dhuhr'), isFalse);
      },
    );
  });
}
