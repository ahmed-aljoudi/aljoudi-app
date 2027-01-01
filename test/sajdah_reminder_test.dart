import 'dart:io';

import 'package:aljoodi/data/adhkar_more.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// أحمد ١ ك٢ ٢٠٢٧: دعاء سجود التلاوة من حصن المسلم (الباب ٢١) بالأذكار،
/// وتذكير اختياري (مطفي) أسفل صفحة المصحف اللي بيها سجدة.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
    final bytes = File('assets/fonts/AmiriQuran-Regular.ttf').readAsBytesSync();
    await (FontLoader(
      'AmiriQuran',
    )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  });

  test('الدعاءان بنص حصن المسلم ومصدره', () {
    final d = [
      for (final x in kInPrayer)
        if (x.title == 'دعاء سجود التلاوة') x,
    ];
    expect(d.length, 2);
    // النص منقول بسكربت من صفحة الكتاب (islamenc.com/ar/books/24)
    String bare(String? t) =>
        (t ?? '').replaceAll(RegExp('[\u064B-\u0652\u0670]'), '');
    expect(
      bare(d[0].text),
      'سجد وجهي للذي خلقه، وشق سمعه وبصره بحوله وقوته، فتبارك الله أحسن الخالقين',
    );
    expect(
      bare(d[1].text),
      startsWith('اللهم اكتب لي بها عندك أجرا، وضع عني بها وزرا'),
    );
    expect(d[0].source, contains('الترمذي (٣٤٢٥)'));
    expect(d[0].instruction, contains('زيادة عند الحاكم'));
    expect(d[1].source, contains('الترمذي (٥٧٩)'));
  });

  Future<SettingsService> open(WidgetTester t, int page, bool on) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'sajdahReminder': on,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(393, 873));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: QuranReaderScreen(initialPage: page),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    return s;
  }

  testWidgets('مطفي: ماكو علامة حتى بصفحة السجدة', (t) async {
    await open(t, QuranService.pageOf(7, 206), false);
    expect(find.byKey(const ValueKey('sajdah_chip')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('مشغّل: العلامة بصفحة السجدة بس، وتفتح الدعاء', (t) async {
    await open(t, QuranService.pageOf(7, 206), true);
    expect(find.byKey(const ValueKey('sajdah_chip')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sajdah_chip')));
    await t.pumpAndSettle();
    expect(find.textContaining('سَجَدَ وَجْهِيَ'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
    await open(t, 1, true);
    expect(find.byKey(const ValueKey('sajdah_chip')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
