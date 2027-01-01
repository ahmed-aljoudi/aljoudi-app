// ignore_for_file: invalid_use_of_visible_for_testing_member
// 1.14.0: شاشة الترتيل الجديدة، ضغطة ضغطة
import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_session.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting();
    HijriCalendar.setLocal('ar');
    await QuranService.load();
  });

  Future<SettingsService> open(WidgetTester t) async {
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'language': 'ar',
      'quranFullScreen': false,
      'tarteelHide': true,
    });
    QuranReaderScreenDebug.trackReady = false;
    addTearDown(() => QuranReaderScreenDebug.trackReady = null);
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 500));
    final ctx = t.element(find.byType(Scaffold).first);
    Navigator.of(ctx).push(
      MaterialPageRoute(
        builder: (_) => const QuranReaderScreen(initialPage: 2, tarteel: true),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    return s;
  }

  testWidgets('«المزيد» بمكان واحد، وبيه الحفظ والإعدادات', (t) async {
    final s = await open(t);
    expect(find.byKey(const Key('tarteel_top_more')), findsNothing);
    expect(find.text('المزيد'), findsOneWidget);
    await t.tap(find.byKey(const Key('tarteel_more')));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('tarteel_mark')), findsOneWidget);
    expect(find.byKey(const Key('tarteel_settings')), findsOneWidget);
    // خط الفحص أكبر من خط التطبيق، فالقائمة تنسحب لحد الزر
    await t.ensureVisible(find.byKey(const Key('tarteel_mark')));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(const Key('tarteel_mark')));
    for (var i = 0; i < 4; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('حُفظت العلامة'), findsOneWidget);
    expect(s.isBookmarked(2), isTrue, reason: s.bookmarks.toString());
  });

  testWidgets('قبل البدي: «أغلاطي» بدائرة صح و«اضغط وابدأ» وبلا سطر شرح', (
    t,
  ) async {
    await open(t);
    // «أغلاطي» تحت دائرة: صح خضرة بلا أغلاط، وحمرة بيها العدد من يصير غلط
    expect(find.text('كلمات للمراجعة'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('tarteel_mistakes_btn')),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    expect(find.text('اضغط وابدأ'), findsOneWidget);
    expect(
      find.text('اضغط الميكروفون واقرأ، وكل كلمة تقرؤها تُكتب في الصفحة'),
      findsNothing,
    );
  });

  testWidgets('الكلمة الذهبية «راجعها» ما تنحسب غلطة', (t) async {
    await open(t);
    final r = ReciteSession.debugLast!;
    r.acceptTracked(0, 0);
    r.acceptTracked(1, 1, review: true);
    r.acceptTracked(2, 2, missed: true);
    await t.pump(const Duration(milliseconds: 300));
    expect(r.pos, 3);
    expect(r.review, {1});
    expect(r.mistakes, 1);
    expect(r.erred.keys, [2]);
    expect(
      find.descendant(
        of: find.byKey(const Key('tarteel_mistakes_btn')),
        matching: find.text('١'),
      ),
      findsOneWidget,
    );
    r.trackedWrong();
    r.trackedWrong();
    expect(r.mistakes, 2, reason: 'نفس المكان ينحسب مرة وحدة');
  });

  testWidgets('1.14.1: تكبير وتصغير خط الترتيل بالزرين وبالإصبعين', (t) async {
    final s = await open(t);
    expect(s.tarteelFontSize, 22);
    expect(find.text('كبّر'), findsOneWidget);
    expect(find.text('صغّر'), findsOneWidget);
    await t.tap(find.byKey(const Key('tarteel_zoom_out')));
    await t.pump(const Duration(milliseconds: 300));
    expect(s.tarteelFontSize, 20);
    await t.tap(find.byKey(const Key('tarteel_zoom_in')));
    await t.tap(find.byKey(const Key('tarteel_zoom_in')));
    await t.pump(const Duration(milliseconds: 300));
    expect(s.tarteelFontSize, 24);
    // المصحف العادي ما يتأثر
    expect(s.quranFontSize, 28);
    // بالإصبعين: نفتح المسافة للضعف تقريباً
    final c = t.getCenter(find.byType(QuranReaderScreen));
    final a = await t.startGesture(c - const Offset(40, 0), pointer: 7);
    final b = await t.startGesture(c + const Offset(40, 0), pointer: 8);
    await t.pump();
    await a.moveTo(c - const Offset(65, 0));
    await b.moveTo(c + const Offset(65, 0));
    await t.pump();
    await a.up();
    await b.up();
    await t.pump(const Duration(milliseconds: 300));
    expect(s.tarteelFontSize, 40);
  });

  testWidgets(
    '1.14.2: «اكشف كلمة» مساعدة مو غلطة، و«أغلاطي» يبين أغلاط الصفحة',
    (t) async {
      await open(t);
      await t.tap(find.byKey(const Key('tarteel_help')));
      await t.pump(const Duration(milliseconds: 300));
      final r = ReciteSession.debugLast!;
      expect(r.helps, 1);
      expect(r.mistakes, 0);
      // «أغلاطي» بقت صح خضرة، والكشف عدده على المصباح
      expect(
        find.descendant(
          of: find.byKey(const Key('tarteel_mistakes_btn')),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('tarteel_help')),
          matching: find.text('١'),
        ),
        findsOneWidget,
      );
      // القائمة تبين كلمة هاي الصفحة حتى قبل ما تنحفظ
      await t.tap(find.byKey(const Key('tarteel_mistakes_btn')));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      expect(find.textContaining('ماكو أغلاط'), findsNothing);
      expect(find.textContaining('البقرة'), findsWidgets);
    },
  );
}
