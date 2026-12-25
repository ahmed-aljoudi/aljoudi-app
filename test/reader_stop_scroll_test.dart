import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/settings/car_dua_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/ayah_marker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// علامة «وصلت هنا» برقم الآية، المفضلة، والقراءة بالتمرير
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  Future<SettingsService> pump(
    WidgetTester tester,
    Widget home, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'printedOffered': true,
      'language': 'ar',
      'onboardingDone': true,
      'quranFullScreen': false,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    return s;
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('دكّة على رقم الآية تحط علامة التوقف ودكّة ثانية تشيلها', (
    tester,
  ) async {
    final s = await pump(
      tester,
      const QuranReaderScreen(initialPage: 604, surah: 112),
    );
    expect(s.hasStopMark, isFalse);
    final marker = find.byWidgetPredicate(
      (w) => w is AyahMarker && w.number == 2,
    );
    expect(marker, findsOneWidget);
    await tester.tap(marker);
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.isStopMark(112, 2), isTrue);
    expect(find.textContaining('وصلت هنا: الآية'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(marker);
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.hasStopMark, isFalse);
    await finish(tester);
  });

  testWidgets('الخيار مطفي: الضغطة المطوّلة على الرقم تفتح كل مساعدات الآية', (
    tester,
  ) async {
    final s = await pump(
      tester,
      const QuranReaderScreen(initialPage: 604, surah: 112),
      prefs: {'quranTapNumberStop': false},
    );
    final marker = find.byWidgetPredicate(
      (w) => w is AyahMarker && w.number == 1,
    );
    // الدكّة العادية ما تفتح شي (للقراءة بس)
    await tester.tap(marker);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('verse_quick')), findsNothing);
    await tester.longPress(marker);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(s.hasStopMark, isFalse);
    // كل شي ظاهر سوه، بدون «المزيد»
    for (final k in [
      'verse_quick',
      'verse_quick_listen',
      'verse_reciter_line',
      'verse_quick_tafsir',
      'verse_quick_rules',
      'verse_quick_translation',
      'verse_quick_repeat',
      'verse_quick_share',
      'fav_ayah_btn',
    ]) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const ValueKey('verse_quick_more')), findsNothing);
    // المفضلة
    await tester.tap(find.byKey(const ValueKey('fav_ayah_btn')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.isFavAyah(112, 1), isTrue);
    expect(s.favAyahs.single.page, 604);
    await finish(tester);
  });

  testWidgets('وضع التمرير: الصفحات تنزل وحدة ورا الثانية', (tester) async {
    final s = await pump(
      tester,
      const QuranReaderScreen(initialPage: 1),
      prefs: {'quranScroll': true},
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ListView), findsWidgets);
    expect(find.byType(PageView), findsNothing);
    // ننزل لتحت فتتغير الصفحة الحالية
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(s.lastQuranPage, greaterThan(1));
    await finish(tester);
  });

  testWidgets('وضع التمرير يفتح على صفحة بالنص', (tester) async {
    final s = await pump(
      tester,
      const QuranReaderScreen(initialPage: 300),
      prefs: {'quranScroll': true},
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(s.lastQuranPage, 300);
    // رقم الصفحة والجزء على الصفحة نفسها
    expect(find.textContaining('• الجزء', skipOffstage: false), findsWidgets);
    await finish(tester);
  });

  testWidgets('صفحة السيارة تطلع وبيها الدعاء', (tester) async {
    await pump(tester, const CarDuaScreen());
    expect(
      find.textContaining('سُبْحَانَ الَّذِي سَخَّرَ', skipOffstage: false),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('تلاوة شغالة: شريط إيقاف تحت المصحف، والإيقاف بقائمة الآية هم', (
    tester,
  ) async {
    await pump(tester, const QuranReaderScreen(initialPage: 604, surah: 112));
    expect(find.byKey(const ValueKey('reader_player')), findsNothing);
    PlayerService.now.value = const NowPlaying('سورة الإخلاص', 'الآية ١');
    await tester.pump(const Duration(milliseconds: 300));
    // الشاشة كلها للقرآن: دكّة خفيفة تطلع الشريط وأزرار التشغيل
    await tester.tapAt(const Offset(3, 450));
    await tester.pump();
    expect(find.byKey(const ValueKey('reader_player')), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsWidgets);
    PlayerService.now.value = null;
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('reader_player')), findsNothing);
    await finish(tester);
  });

  testWidgets('أول مرة يفتح المصحف: ما اكو سؤال عن صور مصحف مطبوع', (
    tester,
  ) async {
    final s = await pump(
      tester,
      const QuranReaderScreen(initialPage: 604, surah: 112),
      prefs: {'printedOffered': false},
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    // صور المصحف المطبوع انشالت (أحمد ٢٤ ك١): ما اكو سؤال عنها
    expect(find.text('المصحف المطبوع'), findsNothing);
    expect(s.printedMushaf, isFalse);
    await finish(tester);
  });
}
