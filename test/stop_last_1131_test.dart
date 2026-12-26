import 'dart:io';

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/printed_mushaf.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// أحمد ٢٤ ك١ على 1.13.1: «علامة التوقف» و«آخر صفحة» فتحن صورة أول البقرة،
/// ومكان الاستماع ومكان القراءة مخلوطين. صور المصحف انشالت، والمصحف
/// المكتوب بس. نجرب مثل تلفونه: تحديث من نسخة قديمة بنفس المفاتيح.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  tearDown(() {
    PlayerService.playingAyah.value = null;
    PlayerService.isPlaying.value = false;
    PlayerService.onAyahHeard = null;
  });

  /// تلفون مثل تلفونه: ١٠٨٠×٢٤٠٠ (٤١١×٩١٤ نقطة)
  const phone = Size(411, 914);

  Future<SettingsService> pump(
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
    await t.binding.setSurfaceSize(phone);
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
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
    await t.binding.setSurfaceSize(null);
  }

  QuranReaderScreen reader(WidgetTester t) => t.widget<QuranReaderScreen>(
    find.byType(QuranReaderScreen, skipOffstage: false).last,
  );

  test('التحديث يمسح صور المصحف المطبوع ويطفّي اختيارها', () async {
    final tmp = Directory.systemTemp.createTempSync('purge');
    final d = Directory('${tmp.path}/mushaf')..createSync();
    File('${d.path}/p001.webp').writeAsBytesSync(const [1, 2, 3]);
    SharedPreferences.setMockInitialValues({
      'printedMushaf': true,
      'printedZoom': 1.5,
    });
    final prefs = await SharedPreferences.getInstance();
    PrintedMushaf.debugStoreDir = tmp.path;
    await PrintedMushaf.purgeOld(prefs);
    PrintedMushaf.debugStoreDir = null;
    expect(d.existsSync(), isFalse);
    expect(prefs.getBool('printedMushaf'), isFalse);
    expect(prefs.containsKey('printedZoom'), isFalse);
    tmp.deleteSync(recursive: true);
  });

  testWidgets('تحديث من نسخة قديمة: «علامة التوقف» تفتح المكتوب بالتوبة ٣', (
    t,
  ) async {
    // نفس المفاتيح اللي حفظتها النسخ القديمة، والمطبوع كان مختار
    final s = await pump(
      t,
      const SurahListScreen(),
      prefs: {
        'stopSurah': 9,
        'stopAyah': 3,
        'lastQuranPage': 300,
        'printedMushaf': true,
      },
    );
    await t.tap(find.byKey(const Key('qtile_stop')));
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 600));
    expect(reader(t).initialPage, QuranService.pageOf(9, 3));
    expect(
      find.byKey(const ValueKey('stop_chip'), skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.textContaining('التوبة، الآية ٣', skipOffstage: false),
      findsOneWidget,
    );
    // المصحف المكتوب، مو صورة
    expect(find.byType(Image, skipOffstage: false), findsNothing);
    expect(s.stopSurah, 9);
    await finish(t);
  });

  testWidgets('ما اكو علامة: سطر قصير، وما ينفتح شي', (t) async {
    await pump(t, const SurahListScreen());
    await t.tap(find.byKey(const Key('qtile_stop')));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(QuranReaderScreen), findsNothing);
    await finish(t);
  });

  testWidgets('تحديث من نسخة قديمة: «آخر صفحة» تفتح الصفحة المحفوظة', (
    t,
  ) async {
    await pump(t, const SurahListScreen(), prefs: {'lastQuranPage': 300});
    await t.tap(find.byKey(const Key('quran_last_opened')));
    await t.pump(const Duration(milliseconds: 900));
    expect(reader(t).initialPage, 300);
    await finish(t);
  });

  testWidgets('الصوت موقّف: القراءة ترجع تحفظ «آخر صفحة»', (t) async {
    // وكّف الاستماع بالبقرة وبقى الصوت موقّف (هذا اللي صار بتلفونه)
    PlayerService.playingAyah.value = (2, 1);
    PlayerService.isPlaying.value = false;
    final s = await pump(
      t,
      const QuranReaderScreen(initialPage: 300),
      prefs: {'lastQuranPage': 2},
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(s.lastQuranPage, 300);
    await finish(t);
  });

  test('«اسمع الآية» وهو يقرا ما يغيّر مكان الاستماع', () {
    final heard = <(int, int)>[];
    PlayerService.onAyahHeard = (su, a) => heard.add((su, a));
    // من ورقة الآية (بدون استماع طويل): ما يتحفظ
    PlayerService.debugHear([(9, 3)], 0);
    expect(heard, isEmpty);
    // من الاستماع (كمّل الاستماع / صوت مع مصحف): يتحفظ
    PlayerService.debugHear([(18, 10)], 0, resumeReciter: 'afasy');
    expect(heard, [(18, 10)]);
  });

  // ١.١٥.٠ (أحمد فكرة ٨): الشريط ظاهر من أول ما ينفتح، ودكّة خفيفة تخفيه
  testWidgets('الشريط ظاهر من أول ما ينفتح، ودكّة خفيفة تخفيه', (t) async {
    await pump(t, const QuranReaderScreen(initialPage: 2));
    expect(find.byKey(const ValueKey('quran_font_bigger')), findsOneWidget);
    await t.tapAt(const Offset(3, 450));
    await t.pump();
    expect(find.byKey(const ValueKey('quran_font_bigger')), findsNothing);
    await finish(t);
  });
}
