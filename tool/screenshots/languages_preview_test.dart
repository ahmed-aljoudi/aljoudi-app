// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة اللغات الجديدة (الأحرف اللاتينية بس، لأن جهاز الاختبار ما بيه خطوط
// الصيني والتاميل والمليالم؛ الموبايل يستعمل خطوط النظام).
//   flutter test tool/screenshots/languages_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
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
    await initializeDateFormatting();
    HijriCalendar.setLocal('ar');
    await QuranService.load();
    await _loadFont('Roboto', [
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    ]);
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _loadFont('Amiri', ['assets/fonts/Amiri-Regular.ttf']);
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/home/user/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  Future<void> shot(
    WidgetTester t,
    String name,
    String lang,
    Widget? page,
  ) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'language': lang,
      'colorTheme': 'teal',
      'lastQuranPage': 293,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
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
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('preview/$name.png'),
    );
  }

  testWidgets(
    '80_home_portuguese',
    (t) => shot(t, '80_home_portuguese', 'pt', null),
  );
  testWidgets('81_home_bosnian', (t) => shot(t, '81_home_bosnian', 'bs', null));
  testWidgets(
    '82_settings_italian',
    (t) => shot(t, '82_settings_italian', 'it', const SettingsScreen()),
  );
}
