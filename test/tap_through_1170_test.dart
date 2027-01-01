import 'package:aljoodi/app.dart';
import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/screens/goals/today_screen.dart';
import 'package:aljoodi/screens/quran/ayah_card_screen.dart';
import 'package:aljoodi/screens/heart_screen.dart';
import 'package:aljoodi/screens/settings/home_customize_screen.dart';
import 'package:aljoodi/screens/quran/bookmarks_screen.dart';
import 'package:aljoodi/screens/quran/journal_screen.dart';
import 'package:aljoodi/screens/tarteel/hifz_test_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// تجربة 1.17.0 من التطبيق الكامل مثل المستخدم (أحمد ٣١ ك١: «كلها
/// نفحصت؟»): كل ميزة جديدة نوصلها من مكانها الحقيقي بالدوس.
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
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedOffered': true,
      'locationAsked': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 900));
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump(const Duration(milliseconds: 500));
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

  Future<void> show(WidgetTester t, Finder f) async {
    for (final dy in [-250.0, 250.0]) {
      for (var i = 0; i < 30 && f.evaluate().isEmpty; i++) {
        await t.drag(
          find.byType(Scrollable).hitTestable().first,
          Offset(0, dy),
          warnIfMissed: false,
        );
        await t.pump(const Duration(milliseconds: 200));
      }
    }
    await t.ensureVisible(f);
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapKey(WidgetTester t, String k) async {
    final f = find.byKey(ValueKey(k));
    await show(t, f);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(f);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('مستخدم جديد: المصحف «عاجي هادئ»، وكل الجديد ظاهر بمكانه', (
    t,
  ) async {
    final s = await app(t);
    expect(s.mushafPalette.nameKey, 'mushaf_color_ivory');
    // أحمد ٣١ ك١: «كلهم يطلعون»
    expect(s.heartOn, isTrue);
    expect(s.prayerQadaOn, isTrue);
    await show(t, find.byKey(const ValueKey('home_heart')));
    expect(find.byKey(const ValueKey('home_heart')), findsOneWidget);
    await finish(t);
  });

  Future<void> back(WidgetTester t) async {
    await t.tap(find.byIcon(Icons.arrow_back_rounded).hitTestable().first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'الرئيسية: «كيف حال قلبك» ظاهر ← حالة ← آياتها، ويتشال من القلم',
    (t) async {
      final s = await app(t);
      await tapKey(t, 'home_heart');
      expect(find.byType(HeartScreen), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('heart_sad')));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(HeartStateScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('heart_ayah_12:86')), findsOneWidget);
      await back(t);
      expect(find.byType(HeartStateScreen), findsNothing);
      expect(find.byType(HeartScreen), findsOneWidget);
      await back(t);
      await tapKey(t, 'home_customize');
      await tapKey(t, 'home_card_heart');
      expect(s.heartOn, isFalse);
      await back(t);
      expect(
        find.byKey(const ValueKey('home_card_heart')),
        findsNothing,
        reason: 'رجع للرئيسية',
      );
      expect(find.byKey(const ValueKey('home_heart')), findsNothing);
      await finish(t);
    },
  );

  testWidgets('الرئيسية ← «إنجاز اليوم» ← عدّاد القضاء ظاهر، يتشال ويرجع', (
    t,
  ) async {
    final s = await app(t);
    final card = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == '_TodayCard',
    );
    await show(t, card);
    await t.tap(card);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TodayScreen), findsOneWidget);
    await tapKey(t, 'pqada_one');
    expect(s.prayerQada, 0, reason: 'لا ينزل تحت الصفر');
    await tapKey(t, 'pqada_hide');
    expect(s.prayerQadaOn, isFalse);
    await tapKey(t, 'pqada_add');
    expect(s.prayerQadaOn, isTrue);
    await finish(t);
  });

  testWidgets('الترتيل ← «اختبار الحفظ» ← كشف الكل', (t) async {
    await app(t);
    await tab(t, 'الترتيل');
    await tapKey(t, 'tarteel_tile_hifz_test');
    expect(find.byType(HifzTestScreen), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('hifz_reveal_all')));
    await t.pump(const Duration(milliseconds: 300));
    await finish(t);
  });

  testWidgets('القرآن ← محفوظاتي ← «مذكراتي»', (t) async {
    await app(t);
    await tab(t, 'القرآن');
    await tapKey(t, 'quran_saved_btn');
    expect(find.byType(BookmarksScreen), findsOneWidget);
    await tapKey(t, 'open_journal');
    expect(find.byType(JournalScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('journal_new')), findsOneWidget);
    await finish(t);
  });

  testWidgets('القرآن ← محفوظاتي ← «ملاحظتي» تحت الآية', (t) async {
    final s = await app(t);
    await s.toggleFavAyah(2, 255);
    await tab(t, 'القرآن');
    await tapKey(t, 'quran_saved_btn');
    expect(find.byKey(const ValueKey('anote_add_2:255')), findsOneWidget);
    await finish(t);
  });

  testWidgets('الأذكار ← أذكار الصباح ← «شارك كصورة»', (t) async {
    await app(t);
    await tab(t, 'الأذكار');
    final cat = find.text('أذكار الصباح').hitTestable();
    await show(t, find.text('أذكار الصباح').first);
    await t.tap(cat.first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final img = find.byKey(const ValueKey('dhikr_image'));
    await show(t, img.first);
    await t.tap(img.first);
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AyahCardScreen), findsOneWidget);
    await finish(t);
  });

  testWidgets(
    'الرئيسية: كل الأقسام ظاهرة، ما اكو «كل الأقسام»، والإخفاء والإظهار بمفتاح «تعديل»',
    (t) async {
      final s = await app(t);
      for (final id in ['qibla', 'friday', 'kids', 'about']) {
        await show(t, find.byKey(ValueKey('home_tile_$id')));
        expect(
          find.byKey(ValueKey('home_tile_$id')),
          findsOneWidget,
          reason: id,
        );
      }
      expect(find.byKey(const ValueKey('home_all_sections')), findsNothing);
      await tapKey(t, 'home_customize');
      expect(find.byType(HomeCustomizeScreen), findsOneWidget);
      final vis = find.byKey(const ValueKey('home_vis_tile_kids'));
      await show(t, vis);
      await t.tap(vis);
      await t.pump(const Duration(milliseconds: 400));
      expect((s.homeMain ?? kHomeMainDefault).contains('kids'), isFalse);
      expect(
        find.descendant(of: vis, matching: find.text('مخفي')),
        findsOneWidget,
      );
      await back(t);
      expect(find.byKey(const ValueKey('home_tile_kids')), findsNothing);
      expect(
        find.byKey(const ValueKey('home_all_sections')),
        findsNothing,
        reason: 'المخفي يرجع من «تعديل» بس',
      );
      await tapKey(t, 'home_customize');
      await show(t, vis);
      expect(
        find.descendant(of: vis, matching: find.text('مخفي')),
        findsOneWidget,
      );
      await t.tap(vis);
      await t.pump(const Duration(milliseconds: 400));
      expect((s.homeMain ?? kHomeMainDefault).contains('kids'), isTrue);
      await back(t);
      await show(t, find.byKey(const ValueKey('home_tile_kids')));
      expect(find.byKey(const ValueKey('home_tile_kids')), findsOneWidget);
      await finish(t);
    },
  );

  testWidgets('زر «تعديل» بالترس بدل القلم يفتح تخصيص الرئيسية', (t) async {
    await app(t);
    final btn = find.byKey(const ValueKey('home_customize'));
    await show(t, btn);
    expect(
      find.descendant(of: btn, matching: find.byIcon(Icons.settings_rounded)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: btn, matching: find.text('تعديل')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.edit_rounded), findsNothing);
    await tapKey(t, 'home_customize');
    expect(find.byType(HomeCustomizeScreen), findsOneWidget);
    await finish(t);
  });

  test('بعد التحديث: كلشي يرجع ظاهر مرة وحدة، وبعدها اختياره يبقى', () async {
    SharedPreferences.setMockInitialValues({
      'homeMain': ['quran'],
      'homeHidden': ['card_today'],
      'heartOn': false,
      'prayerQadaOn': false,
    });
    final p = await SharedPreferences.getInstance();
    var s = SettingsService(p);
    expect(s.homeMain, isNull);
    expect(s.homeHidden, isEmpty);
    expect(s.heartOn, isTrue);
    expect(s.prayerQadaOn, isTrue);
    await s.toggleHomeMain('kids', kHomeMainDefault);
    await s.setHeartOn(false);
    s = SettingsService(p);
    expect(s.homeMain!.contains('kids'), isFalse, reason: 'اختياره يبقى');
    expect(s.heartOn, isFalse);
  });
}
