import 'dart:io';

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// الضغطة على أي مكان بالآية تفتح نفس الآية، بكل صفحات المصحف.
/// نفحص بنفس طريقة فلاتر: مكان الضغطة ← رقم الحرف ← القطعة اللي بيها.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
    // الخط الحقيقي (أميري قرآن): مكان الحروف يعتمد على الخط
    for (final (family, file) in const [
      ('AmiriQuran', 'assets/fonts/AmiriQuran-Regular.ttf'),
      ('Tajawal', 'assets/fonts/Tajawal-Regular.ttf'),
    ]) {
      final bytes = File(file).readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
  });

  const pages = int.fromEnvironment('AUDIT_PAGES', defaultValue: 0);

  testWidgets('كل ضغطة على آية تفتح نفس الآية', (tester) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'quranFullScreen': false,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(393, 873));
    // صفحات مختارة (بيها سور متعددة وآيات قصيرة وطويلة)، وكلها إذا طلبنا
    final list = pages > 0
        ? [for (var p = 1; p <= pages; p++) p]
        : const [1, 2, 50, 187, 293, 441, 528, 582, 600, 604];
    var checked = 0;
    final bad = <String>[];
    for (final p in list) {
      await tester.pumpWidget(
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
      await tester.pump(const Duration(milliseconds: 100));
      for (final rp in tester.renderObjectList<RenderParagraph>(
        find.byType(RichText),
      )) {
        // القطع اللي إلها ضغطة آية
        var offset = 0;
        final ranges = <(int, int, TextSpan)>[];
        rp.text.visitChildren((span) {
          if (span is TextSpan) {
            final len = span.text?.length ?? 0;
            if (len > 0 && span.recognizer is LongPressGestureRecognizer) {
              ranges.add((offset, offset + len, span));
            }
            offset += len;
          } else if (span is PlaceholderSpan) {
            offset += 1;
          }
          return true;
        });
        for (final (a, b, span) in ranges) {
          final boxes = rp.getBoxesForSelection(
            TextSelection(baseOffset: a, extentOffset: b),
          );
          for (final box in boxes) {
            if (box.right - box.left < 4) continue;
            final c = Offset(
              (box.left + box.right) / 2,
              (box.top + box.bottom) / 2,
            );
            final pos = rp.getPositionForOffset(c);
            final hit = rp.text.getSpanForPosition(pos);
            checked++;
            if (!identical(hit, span) &&
                (hit is! TextSpan || hit.recognizer != span.recognizer)) {
              bad.add(
                'page $p: "${span.text!.substring(0, span.text!.length.clamp(0, 12))}"',
              );
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print(
      'checked $checked tap points on ${list.length} pages, bad ${bad.length}',
    );
    expect(checked, greaterThan(100));
    expect(bad, isEmpty, reason: bad.take(10).join('\n'));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
