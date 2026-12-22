import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/printed_mushaf.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// المصحف المطبوع: صفحات المجمع تنعرض بدل النص لما يختارها وتكون نازلة.
/// (الاختبار يستعمل صور فارغة صغيرة بدل صفحات المجمع نفسها)
void main() {
  late Directory tmp;

  // صورة WebP صغيرة (1×1) بدل صفحة
  final tinyWebp = base64Decode(
    'UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==',
  );

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('printed');
    PrintedMushaf.debugDir = tmp.path;
  });

  tearDown(() {
    PrintedMushaf.debugDir = null;
    PrintedMushaf.state.value = PrintedState.notDownloaded;
    tmp.deleteSync(recursive: true);
  });

  void fill({int pages = 604, bool info = true}) {
    final d = Directory('${tmp.path}/mushaf')..createSync(recursive: true);
    for (var p = 1; p <= pages; p++) {
      File(
        '${d.path}/p${p.toString().padLeft(3, '0')}.webp',
      ).writeAsBytesSync(tinyWebp);
    }
    if (info) {
      File('${d.path}/info.json').writeAsStringSync('{"pages":604}');
    }
  }

  test('الصفحات كاملة: جاهز', () async {
    fill();
    await PrintedMushaf.refresh();
    expect(PrintedMushaf.ready, isTrue);
    expect(PrintedMushaf.pageFile(7).path, endsWith('/mushaf/p007.webp'));
  });

  test('ناقصة أو بلا info.json: ما ينعرض المطبوع', () async {
    fill(pages: 10);
    await PrintedMushaf.refresh();
    expect(PrintedMushaf.ready, isFalse);
    fill(info: false);
    File('${tmp.path}/mushaf/info.json').deleteSync();
    await PrintedMushaf.refresh();
    expect(PrintedMushaf.ready, isFalse);
  });

  Future<SettingsService> settingsWith(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  testWidgets('اختياره من قائمة الخطوط، والخط يرجّع النص', (tester) async {
    fill();
    await tester.runAsync(PrintedMushaf.refresh);
    final s = await settingsWith({});
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(child: QuranFontPicker()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(kStringsAr['printed_title']!), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('printed_option')));
    await tester.pump();
    expect(s.printedMushaf, isTrue);
    await tester.tap(find.text(kStringsAr['qfont_naskh']!));
    await tester.pump();
    expect(s.printedMushaf, isFalse);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('ما نازلة: زر التنزيل بس، وما ينختار', (tester) async {
    await tester.runAsync(PrintedMushaf.refresh);
    PrintedMushaf.state.value = PrintedState.notDownloaded;
    final s = await settingsWith({});
    await tester.binding.setSurfaceSize(const Size(412, 2400));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(child: QuranFontPicker()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('printed_download')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('printed_option')));
    await tester.pump();
    expect(s.printedMushaf, isFalse);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('المصحف يعرض الصفحة المطبوعة، والدكة تفتح آيات الصفحة', (
    tester,
  ) async {
    fill();
    await tester.runAsync(PrintedMushaf.refresh);
    final s = await settingsWith({'printedMushaf': true});
    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: QuranReaderScreen(initialPage: 604),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(PrintedPage), findsWidgets);
    await tester.tap(find.byType(PrintedPage).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text(kStringsAr['printed_pick_ayah']!), findsOneWidget);
    expect(find.byKey(const ValueKey('printed_ayah_112_1')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await tester.binding.setSurfaceSize(null);
  });
}
