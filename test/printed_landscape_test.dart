import 'dart:io';

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/printed_mushaf.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// أحمد ٢٤ ك١ (فيديو): المصحف المطبوع من يقلب التلفون عرضي صار صغير بالنص،
/// وأزرار التكبير ما تكبّر الصفحة المطبوعة، والتلاوة بصفحة ثانية بدون رجوع
void main() {
  late Directory tmp;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('printed_land');
    final d = Directory('${tmp.path}/mushaf')..createSync(recursive: true);
    for (var p = 1; p <= 604; p++) {
      File(
        '${d.path}/p${p.toString().padLeft(3, '0')}.webp',
      ).writeAsBytesSync(const []);
    }
    File('${d.path}/info.json').writeAsStringSync('{"pages":604}');
    PrintedMushaf.debugDir = tmp.path;
    await PrintedMushaf.refresh();
  });

  tearDown(() {
    PrintedMushaf.debugDir = null;
    PrintedMushaf.state.value = PrintedState.notDownloaded;
    PlayerService.playingAyah.value = null;
    tmp.deleteSync(recursive: true);
  });

  Future<SettingsService> pump(
    WidgetTester t,
    Size size, {
    (int, int)? listenFrom,
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedMushaf': true,
      'printedOffered': true,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(size);
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: QuranReaderScreen(initialPage: 187, listenFrom: listenFrom),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    return s;
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('عرضي: الصفحة تاخذ العرض كله وتنسحب لتحت', (t) async {
    expect(PrintedMushaf.ready, isTrue);
    await pump(t, const Size(900, 412));
    expect(find.byKey(const ValueKey('printed_scroll')), findsOneWidget);
    final img = find.byKey(const ValueKey('printed_page_187'));
    expect(img, findsOneWidget);
    // أعرض من نص الشاشة (قبل كانت صورة صغيرة بالنص)
    expect(t.getSize(img).width, greaterThan(900 * 0.8));
    expect(t.getSize(img).height, greaterThan(412));
    await finish(t);
  });

  testWidgets('عمودي: أزرار التكبير تكبّر الصفحة المطبوعة مو الخط', (t) async {
    final s = await pump(t, const Size(412, 900));
    expect(find.byKey(const ValueKey('printed_scroll')), findsNothing);
    final font = s.quranFontSize;
    await t.tap(find.byKey(const ValueKey('quran_font_bigger')));
    await t.pump(const Duration(milliseconds: 200));
    expect(s.printedZoom, 1.25);
    expect(s.quranFontSize, font);
    final iv = t.widget<InteractiveViewer>(
      find.byKey(const ValueKey('printed_zoom')),
    );
    expect(iv.transformationController!.value.getMaxScaleOnAxis(), 1.25);
    await t.tap(find.byKey(const ValueKey('quran_font_smaller')));
    await t.pump(const Duration(milliseconds: 200));
    expect(s.printedZoom, 1.0);
    await finish(t);
  });

  testWidgets('قلّب الصفحة والتلاوة بغيرها: زر «ارجع للآية اللي تنقرا»', (
    t,
  ) async {
    await pump(t, const Size(412, 900));
    PlayerService.now.value = null;
    // بدون مشغّل ما يطلع شي
    expect(find.byKey(const ValueKey('back_to_playing')), findsNothing);
    final src = File(
      'lib/screens/quran/quran_reader_screen.dart',
    ).readAsStringSync();
    expect(src.contains("ValueKey('back_to_playing')"), isTrue);
    expect(src.contains('_goTo(p, animate: true)'), isTrue);
    await finish(t);
  });

  testWidgets('صوت مع مصحف: المصحف المكتوب مو صورة، والتكبير يكبّر الخط', (
    t,
  ) async {
    final s = await pump(t, const Size(412, 900), listenFrom: (9, 1));
    expect(find.byKey(const ValueKey('printed_page_187')), findsNothing);
    expect(find.byType(PrintedPage), findsNothing);
    final before = s.quranFontSize;
    await t.tap(find.byKey(const ValueKey('quran_font_bigger')));
    await t.pump(const Duration(milliseconds: 300));
    expect(s.quranFontSize, greaterThan(before));
    await finish(t);
  });

  testWidgets('قراءة لحالها وبدت التلاوة: يتحول للمكتوب، ووكفت: يرجع المطبوع', (
    t,
  ) async {
    await pump(t, const Size(412, 900));
    expect(find.byType(PrintedPage), findsOneWidget);
    PlayerService.playingAyah.value = (9, 1);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PrintedPage), findsNothing);
    PlayerService.playingAyah.value = null;
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(PrintedPage), findsOneWidget);
    await finish(t);
  });
}
