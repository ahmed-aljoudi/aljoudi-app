// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة شاشة الترتيل الجديدة (٢٤ ك١): شريط واحد، «أغلاطي ٠»، سطر حالة،
// والكلمة الذهبية «راجعها».
//   flutter test tool/screenshots/tarteel_redesign_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_session.dart';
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
    dir = Directory.systemTemp.createTempSync('tarteel_prev');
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
    Future<void> Function()? act,
  ) async {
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
      'tarteelHide': true,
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

  Future<void> start(WidgetTester t) async {
    await t.tap(find.byKey(const Key('tarteel_main')));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets(
    'tr_01_idle',
    (t) => shot(
      t,
      'tr_01_idle',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      null,
    ),
  );

  testWidgets('tr_02_live', (t) async {
    final v = _PreviewVoice();
    QuranReaderScreenDebug.voice = (_) => v;
    addTearDown(() => QuranReaderScreenDebug.voice = null);
    await shot(
      t,
      'tr_02_live',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        await start(t);
        v.onText!('الم ذلك الكتاب لا ريب فيه هدى للمتقين الذين يؤمنون', true);
        await t.pump(const Duration(milliseconds: 300));
        expect(ReciteSession.debugLast!.pos, greaterThan(8));
      },
    );
  });

  testWidgets('tr_03_review', (t) async {
    final v = _PreviewVoice();
    QuranReaderScreenDebug.voice = (_) => v;
    addTearDown(() => QuranReaderScreenDebug.voice = null);
    await shot(
      t,
      'tr_03_review',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        await start(t);
        v.onText!(
          'الم ذلك الكتاب لا ريب فيه هدى للمتقين الذين يؤمنون بالغيب ويقيمون الصلاة',
          true,
        );
        await t.pump(const Duration(milliseconds: 300));
        final r = ReciteSession.debugLast!;
        r.markReview(r.pos - 3);
        // دائرة العدد الحمرة على «أغلاطي»
        r.mistakes = 2;
        await t.pump(const Duration(milliseconds: 300));
      },
    );
  });

  testWidgets('tr_07_more_menu', (t) async {
    await shot(
      t,
      'tr_07_more_menu',
      const QuranReaderScreen(initialPage: 2, tarteel: true),
      () async {
        await t.tap(find.byKey(const Key('tarteel_more')));
        await t.pump(const Duration(milliseconds: 500));
      },
    );
  });
}
