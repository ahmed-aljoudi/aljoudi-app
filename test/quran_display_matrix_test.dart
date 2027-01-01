import 'dart:io';

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// مراجعة قسم القرآن (١ ك٢ ٢٠٢٧، خطة «قسم بكل يوم»): المصحف ما يطلع عن
/// الشاشة ولا يتقص نص بأي عرض، بالطول والعرض، بأصغر وأكبر خط، بالتجويد وبدونه.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
    await QuranService.loadHafs();
    for (final (family, file) in const [
      ('AmiriQuran', 'assets/fonts/AmiriQuran-Regular.ttf'),
      ('Tajawal', 'assets/fonts/Tajawal-Regular.ttf'),
      ('UthmanicHafs', 'assets/fonts/UthmanicHafs.ttf'),
      ('UthmanicHafs3', 'assets/fonts/UthmanicHafs3.ttf'),
    ]) {
      final bytes = File(file).readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
  });

  const widths = [320.0, 360.0, 393.0, 480.0, 600.0, 840.0];
  const pages = [1, 2, 50, 282, 293, 604];
  // خط المصحف الأساسي (٠٫١٨) والخيار الإضافي ٣٫٠ (أحمد ١ ك٢ ٢٠٢٧)
  for (final fontId in const ['madinah', 'madinah3']) {
    for (final w in widths) {
      for (final land in [false, true]) {
        for (final (font, tajweed) in const [(20.0, false), (44.0, true)]) {
          final name =
              '$fontId ${w.toInt()} ${land ? 'عرض' : 'طول'} خط ${font.toInt()}${tajweed ? ' تجويد' : ''}';
          testWidgets(name, (t) async {
            SharedPreferences.setMockInitialValues({
              'language': 'ar',
              'onboardingDone': true,
              'quranFontSize': font,
              'tajweedColors': tajweed,
              'quranFontId': fontId,
            });
            final s = SettingsService(await SharedPreferences.getInstance());
            AppTheme.applyQuranFont(fontId);
            QuranService.useUthmani = true;
            final h = w * 2.2;
            await t.binding.setSurfaceSize(land ? Size(h, w) : Size(w, h));
            for (final p in pages) {
              await t.pumpWidget(
                AppScope(
                  settings: s,
                  child: MaterialApp(
                    key: ValueKey(p),
                    theme: AppTheme.light(font: AppTheme.fontFor('ar')),
                    home: Directionality(
                      textDirection: TextDirection.rtl,
                      child: QuranReaderScreen(initialPage: p),
                    ),
                  ),
                ),
              );
              await t.pump(const Duration(milliseconds: 200));
              expect(t.takeException(), isNull, reason: 'صفحة $p');
            }
            await t.pumpWidget(const SizedBox());
            await t.pump(const Duration(seconds: 3));
            await t.binding.setSurfaceSize(null);
          });
        }
      }
    }
  }
}
