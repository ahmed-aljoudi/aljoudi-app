import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/audio/live_screen.dart';
import 'package:aljoodi/screens/quran/bookmarks_screen.dart';
import 'package:aljoodi/screens/quran/khatma_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/qibla_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// تجربة الأزرار مثل المستخدم (أحمد ٢٤ ك١: «آخر صفحة» و«علامة التوقف»
/// كانن يروحن مكان غلط). كل دوسة لازم توصل لمكانها الصح.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
    await QuranService.load();
  });

  Future<SettingsService> app(
    WidgetTester t, {
    Map<String, Object> prefs = const {},
    Size size = const Size(412, 900),
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedOffered': true,
      'locationAsked': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(size);
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump(const Duration(milliseconds: 500));
    return s;
  }

  Future<SettingsService> screen(
    WidgetTester t,
    Widget home, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedOffered': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 900));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    return s;
  }

  Future<void> finish(WidgetTester t) async {
    PlayerService.playingAyah.value = null;
    PlayerService.isPlaying.value = false;
    PlayerService.now.value = null;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
    await t.binding.setSurfaceSize(null);
  }

  Future<void> tab(WidgetTester t, String label) async {
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
  }

  QuranReaderScreen reader(WidgetTester t) => t.widget<QuranReaderScreen>(
    find.byType(QuranReaderScreen, skipOffstage: false).last,
  );

  testWidgets('الشريط تحت: ٥ أقسام، والترتيل قسم، والقبلة مو بيه', (t) async {
    await app(t);
    for (final l in ['الرئيسية', 'القرآن', 'الترتيل', 'الأذكار', 'استماع']) {
      expect(
        find.descendant(of: find.byType(NavigationBar), matching: find.text(l)),
        findsOneWidget,
        reason: l,
      );
    }
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('القبلة'),
      ),
      findsNothing,
    );
    await tab(t, 'الترتيل');
    expect(find.byType(TarteelHomeScreen), findsOneWidget);
    await finish(t);
  });

  testWidgets('«علامة التوقف» تفتح صفحة العلامة بالضبط', (t) async {
    final s = await screen(t, const SurahListScreen());
    await s.setStopMark(18, 10);
    await t.pump();
    await t.tap(find.byKey(const Key('qtile_stop')));

    await t.pump(const Duration(milliseconds: 800));
    expect(reader(t).initialPage, QuranService.pageOf(18, 10));
    await finish(t);
  });

  testWidgets('«آخر صفحة» = آخر صفحة قراها، مو مكان الاستماع', (t) async {
    final s = await screen(t, const SurahListScreen());
    await s.setLastQuranPage(77);
    // يسمع ويا المصحف من سورة التوبة: الصفحة تقلب ويا التلاوة
    PlayerService.now.value = const NowPlaying('سورة التوبة', 'مشاري العفاسي');
    PlayerService.playingAyah.value = (9, 1);
    PlayerService.isPlaying.value = true;
    final nav = t.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(
          initialPage: QuranService.pageOf(9, 1),
          listenFrom: null,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 800));
    PlayerService.playingAyah.value = (9, 7);
    PlayerService.isPlaying.value = true;
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    // المصحف قلب ويا التلاوة لصفحة الآية ٧
    expect(find.textContaining('١٨٨', skipOffstage: false), findsWidgets);
    nav.pop();
    PlayerService.playingAyah.value = null;
    PlayerService.isPlaying.value = false;
    PlayerService.now.value = null;
    await t.pump(const Duration(milliseconds: 600));
    expect(s.lastQuranPage, 77);
    await t.tap(find.byKey(const Key('quran_last_opened')));
    await t.pump(const Duration(milliseconds: 800));
    expect(reader(t).initialPage, 77);
    await finish(t);
  });

  testWidgets('الختمة ومحفوظاتي يفتحن صفحاتهن', (t) async {
    await screen(t, const SurahListScreen());
    await t.tap(find.byKey(const Key('qtile_khatma')));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(KhatmaScreen, skipOffstage: false), findsOneWidget);
    Navigator.of(
      t.element(find.byType(KhatmaScreen, skipOffstage: false)),
    ).pop();
    await t.pump(const Duration(milliseconds: 800));
    await t.tap(find.byKey(const Key('quran_saved_btn')));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(BookmarksScreen, skipOffstage: false), findsOneWidget);
    await finish(t);
  });

  testWidgets('القبلة من الرئيسية', (t) async {
    await screen(t, HomeScreen(onOpenTab: (_) {}));
    final tile = find.byKey(const ValueKey('home_tile_qibla'));
    await t.scrollUntilVisible(
      tile,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(tile);
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(QiblaScreen, skipOffstage: false), findsOneWidget);
    await finish(t);
  });

  testWidgets('الاستماع: كمّل، اختار سورة، بث مباشر', (t) async {
    await screen(
      t,
      const Scaffold(body: MushafListenCard(reciters: [])),
      prefs: {
        'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":18,"a":10}',
      },
    );
    await t.pump(const Duration(milliseconds: 300));
    // كمّل الاستماع: يفتح المصحف بمكان الاستماع
    await t.tap(find.byKey(const ValueKey('listen_resume')));
    await t.pump(const Duration(milliseconds: 800));
    expect(reader(t).initialPage, QuranService.pageOf(18, 10));
    expect(reader(t).listenFrom, (18, 10));
    Navigator.of(
      t.element(find.byType(QuranReaderScreen, skipOffstage: false)),
    ).pop();
    await t.pump(const Duration(milliseconds: 800));
    await t.tap(find.byKey(const ValueKey('listen_live')));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byType(LiveScreen, skipOffstage: false), findsOneWidget);
    Navigator.of(t.element(find.byType(LiveScreen, skipOffstage: false))).pop();
    await t.pump(const Duration(milliseconds: 800));
    await t.tap(find.byKey(const ValueKey('listen_pick_surah')));
    await t.pump(const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('surah_search_field')), findsOneWidget);
    await finish(t);
  });
}
