import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/printed_mushaf.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/quran_font_picker.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  testWidgets('المطبوع يرجع بقائمة الخطوط (تنزيل من داخل التطبيق)', (
    tester,
  ) async {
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
    expect(find.byKey(const ValueKey('printed_option')), findsOneWidget);
    expect(find.text(kStringsAr['qfont_naskh']!), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  test(
    'ماكو Google Play Asset Delivery ولا حزمة صفحات بالبناء (سبب تسكير 1.10)',
    () {
      final app = File('android/app/build.gradle.kts').readAsStringSync();
      final settings = File('android/settings.gradle.kts').readAsStringSync();
      expect(app.contains('asset-delivery'), isFalse);
      expect(app.contains('assetPacks'), isFalse);
      expect(settings.contains('mushaf_pages'), isFalse);
      expect(Directory('android/mushaf_pages').existsSync(), isFalse);
      expect(
        File(
          'android/app/src/main/kotlin/com/aljoodi/app/MainActivity.kt',
        ).readAsStringSync().contains('PrintedMushaf'),
        isFalse,
      );
    },
  );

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
    // الدكّة العادية للقراءة بس، والضغطة المطوّلة تطلع آيات الصفحة
    await tester.tap(find.byType(PrintedPage).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text(kStringsAr['printed_pick_ayah']!), findsNothing);
    await tester.longPress(find.byType(PrintedPage).first);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text(kStringsAr['printed_pick_ayah']!), findsOneWidget);
    expect(find.byKey(const ValueKey('printed_ayah_112_1')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    await tester.binding.setSurfaceSize(null);
  });

  group('التنزيل من GitHub مع التأكد من البصمة', () {
    late Directory store;
    final pages = <String, List<int>>{
      for (var p = 1; p <= PrintedMushaf.pageCount; p++)
        'p${p.toString().padLeft(3, '0')}.webp': [...tinyWebp, p % 256],
    };
    final sha = {
      for (final e in pages.entries) e.key: sha256.convert(e.value).toString(),
    };

    setUp(() {
      PrintedMushaf.debugDir = null;
      store = Directory.systemTemp.createTempSync('store');
      PrintedMushaf.debugStoreDir = store.path;
      PrintedMushaf.debugSetManifest(sha, tag: 'mushaf-pages-test');
    });

    tearDown(() {
      PrintedMushaf.debugClient = null;
      PrintedMushaf.debugStoreDir = null;
      PrintedMushaf.debugSetManifest(null);
      store.deleteSync(recursive: true);
    });

    test('كل الصفحات سليمة: جاهز، ومن نفس المكان', () async {
      final asked = <String>{};
      PrintedMushaf.debugClient = MockClient((r) async {
        asked.add(r.url.path);
        final name = r.url.pathSegments.last;
        return http.Response.bytes(pages[name]!, 200);
      });
      await PrintedMushaf.download();
      expect(PrintedMushaf.state.value, PrintedState.ready);
      expect(asked.length, PrintedMushaf.pageCount);
      expect(
        asked.every(
          (p) => p.startsWith(
            '/ahmed-aljoudi/aljoudi-app/releases/download/mushaf-pages-test/',
          ),
        ),
        isTrue,
      );
      expect(File('${store.path}/mushaf/p604.webp').existsSync(), isTrue);
    });

    test(
      'الصفحات مو مرفوعة بعد: «قريباً» بدل زر يفشل، ومن تنرفع يطلع الزر',
      () async {
        PrintedMushaf.state.value = PrintedState.notDownloaded;
        PrintedMushaf.debugClient = MockClient(
          (r) async => http.Response('', r.method == 'HEAD' ? 404 : 404),
        );
        await PrintedMushaf.refresh();
        expect(PrintedMushaf.state.value, PrintedState.unavailable);
        PrintedMushaf.debugClient = MockClient(
          (r) async => http.Response('', 200),
        );
        await PrintedMushaf.refresh();
        expect(PrintedMushaf.state.value, PrintedState.notDownloaded);
      },
    );

    test('صفحة بصمتها غلط: ترفض والتنزيل يفشل', () async {
      PrintedMushaf.debugClient = MockClient((r) async {
        final name = r.url.pathSegments.last;
        final b = name == 'p300.webp' ? [1, 2, 3] : pages[name]!;
        return http.Response.bytes(b, 200);
      });
      await PrintedMushaf.download();
      expect(PrintedMushaf.state.value, PrintedState.failed);
      expect(File('${store.path}/mushaf/p300.webp').existsSync(), isFalse);
      expect(File('${store.path}/mushaf/info.json').existsSync(), isFalse);
    }, timeout: const Timeout(Duration(minutes: 1)));
  });

  test('فتح التطبيق ما ينزّل الصفحات', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains('PrintedMushaf'), isFalse);
  });
}
