// ignore_for_file: invalid_use_of_visible_for_testing_member
// توليد صور المتجر تلقائياً من التطبيق نفسه.
// الأمر:
//   flutter test tool/screenshots/store_screenshots_test.dart --update-goldens
// الصور تطلع بمجلد tool/screenshots/out/
import 'dart:async';
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/library/library_screen.dart';
import 'package:aljoodi/screens/qibla_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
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

class _Size {
  final String name;
  final double w, h, dpr;
  const _Size(this.name, this.w, this.h, this.dpr);
}

// Google Play: 1080×2160 — Apple iPhone 6.9": 1290×2796
const _sizes = [_Size('play', 360, 720, 3), _Size('iphone', 430, 932, 3)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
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
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  Future<SettingsService> settings() async {
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'lastQuranPage': 293,
      'tasbeeh':
          '{"subhan":33,"hamd":33,"akbar":12,"istighfar":100,"salawat":21}',
      // شكل اليوم: ألوان هادئة، شكل ناعم، وخلفية القوس بالرئيسية
      'uiStyle': 'soft',
      'colorTheme': 'teal',
      'homeScene': 'portal_dusk',
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  for (final size in _sizes) {
    Future<void> shot(
      WidgetTester t,
      String name,
      Future<void> Function(WidgetTester t, BuildContext ctx)? open,
    ) async {
      t.view.physicalSize = Size(size.w * size.dpr, size.h * size.dpr);
      t.view.devicePixelRatio = size.dpr;
      addTearDown(t.view.reset);
      // الظلال الحقيقية مثل الموبايل (الاختبار يطفيها افتراضياً)
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final s = await settings();
      await t.runAsync(() async {
        await t.pumpWidget(AljoodiApp(settings: s));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump(const Duration(milliseconds: 500));
      if (open != null) {
        final ctx = t.element(find.byType(Scaffold).first);
        await open(t, ctx);
      }
      // تحميل الصور (الأيقونة) فعلياً
      await t.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          final w = e.widget as Image;
          await precacheImage(w.image, e);
        }
      });
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      await expectLater(
        find.byType(AljoodiApp),
        matchesGoldenFile('out/${size.name}_$name.png'),
      );
    }

    Future<void> push(WidgetTester t, BuildContext ctx, Widget w) async {
      Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => w));
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    }

    testWidgets('${size.name} 1 home', (t) => shot(t, '1_home', null));
    testWidgets(
      '${size.name} 2 quran',
      (t) => shot(
        t,
        '2_quran',
        (t, c) => push(
          t,
          c,
          QuranReaderScreen(initialPage: QuranService.firstPageOf(36)),
        ),
      ),
    );
    testWidgets(
      '${size.name} 3 adhkar',
      (t) => shot(
        t,
        '3_adhkar',
        (t, c) => push(t, c, AdhkarListScreen(category: kAdhkar.first)),
      ),
    );
    testWidgets(
      '${size.name} 4 tasbeeh',
      (t) => shot(t, '4_tasbeeh', (t, c) => push(t, c, const TasbeehScreen())),
    );
    testWidgets('${size.name} 5 qibla', (t) async {
      final s = await settings();
      final q = PrayerService.qiblaFor(s.city);
      QiblaScreen.debugEvents = Stream.value(
        CompassEvent.fromList([q - 25, 0, 10]),
      );
      addTearDown(() => QiblaScreen.debugEvents = null);
      await shot(t, '5_qibla', (t, c) => push(t, c, const QiblaScreen()));
    });
    testWidgets(
      '${size.name} 7 library',
      (t) => shot(t, '7_library', (t, c) => push(t, c, const LibraryScreen())),
    );
    testWidgets(
      '${size.name} 6 settings',
      (t) =>
          shot(t, '6_settings', (t, c) => push(t, c, const SettingsScreen())),
    );
  }
}
