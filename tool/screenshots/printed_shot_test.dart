// ignore_for_file: invalid_use_of_visible_for_testing_member
// معاينة المصحف المطبوع (صفحات المجمع الحقيقية) عمودي مكبّر وعرضي.
//   flutter test tool/screenshots/printed_shot_test.dart --update-goldens
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/printed_mushaf.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> shot(WidgetTester t, String name, Size size, double zoom) async {
    final tmp = Directory.systemTemp.createTempSync('ps');
    final d = Directory('${tmp.path}/mushaf')..createSync(recursive: true);
    File(
      '/home/user/scratch/pages/p187_as.png',
    ).copySync('${d.path}/p187.webp');
    PrintedMushaf.debugDir = tmp.path;
    await t.runAsync(() => PrintedMushaf.refresh());
    PrintedMushaf.state.value = PrintedState.ready;
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    // صورة الصفحة الحقيقية بالذاكرة (بيئة الاختبار ما تقرا الملفات وحدها)
    final f = PrintedMushaf.pageFile(187);
    await t.runAsync(() async {
      final codec = await ui.instantiateImageCodec(f.readAsBytesSync());
      final frame = await codec.getNextFrame();
      imageCache.putIfAbsent(
        FileImage(f),
        () => OneFrameImageStreamCompleter(
          Future.value(ImageInfo(image: frame.image)),
        ),
      );
    });
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: PrintedPage(
              page: 187,
              palette: kMushafColors.first,
              zoom: zoom,
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await t.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('preview/$name.png'),
    );
    PrintedMushaf.debugDir = null;
  }

  testWidgets(
    '168_printed_landscape',
    (t) => shot(t, '168_printed_landscape', const Size(760, 330), 1),
  );
  testWidgets(
    '169_printed_zoom',
    (t) => shot(t, '169_printed_zoom', const Size(360, 640), 1.5),
  );
}
