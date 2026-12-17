import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// المصحف بالوضع الأفقي (شاشة عريضة وواطية): بدون أخطاء رسم
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  for (final big in [false, true]) {
    for (final page in [1, 3, 300, 604]) {
      testWidgets('reader landscape page $page big=$big', (tester) async {
        SharedPreferences.setMockInitialValues({
          'language': 'ar',
          'onboardingDone': true,
          'quranOrientation': 'landscape',
        });
        final s = SettingsService(await SharedPreferences.getInstance());
        await tester.binding.setSurfaceSize(
          big ? const Size(740, 360) : const Size(900, 412),
        );
        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) => errors.add(d.toString());
        await tester.pumpWidget(
          AppScope(
            settings: s,
            child: MaterialApp(
              theme: AppTheme.light(font: AppTheme.fontFor('ar')),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(big ? 1.3 : 1.0)),
                child: child!,
              ),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: QuranReaderScreen(initialPage: page),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        FlutterError.onError = old;
        expect(errors, isEmpty, reason: errors.join('\n'));
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
