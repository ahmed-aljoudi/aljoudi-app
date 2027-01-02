// ignore_for_file: invalid_use_of_visible_for_testing_member
//   flutter test tool/screenshots/store_1181_test.dart --update-goldens
// صور المتجر الجديدة (أحمد ٢ ك٢ ٢٠٢٧: «تغير الصور نغير شي من واجهه التطبيق»)
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/lock/lock_screen.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';
import 'package:aljoodi/screens/kids/kids_screen.dart';
import 'package:aljoodi/screens/prayer_times_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/screens/heart_screen.dart';
import 'package:aljoodi/screens/qibla_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter/services.dart';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir;
  @override
  Future<String?> getTemporaryPath() async => dir;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
    await QuranService.load();
    // نص ملوّن لمثال القلقلة (سورة الفلق آية ١) حتى المعاينة تشتغل بدون نت
    QuranTextApi.seed(Tajweed.edition, 2, [
      for (var a = 1; a <= 286; a++)
        a >= 40 && a <= 43
            ? QuranService.verse(2, a).replaceAll('\u0670', '[n[\u0670]')
            : QuranService.verse(2, a),
    ]);
    QuranTextApi.seed(Tajweed.edition, 113, [
      'قُلْ أَعُوذُ بِرَبِّ [h[ٱ]لْفَلَ[q[قِ]',
    ]);
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
    await _loadFont('AmiriQuran', ['assets/fonts/AmiriQuran-Regular.ttf']);
    await _loadFont('ScheherazadeNew', [
      'assets/fonts/ScheherazadeNew-Regular.ttf',
    ]);
    await _loadFont('NotoNaskhArabic', [
      'assets/fonts/NotoNaskhArabic-Regular.ttf',
    ]);
    await _loadFont('Lateef', ['assets/fonts/Lateef-Regular.ttf']);
    await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    await _loadFont('UthmanicHafs3', ['assets/fonts/UthmanicHafs3.ttf']);
    await _loadFont('Harmattan', ['assets/fonts/Harmattan-Regular.ttf']);
    await _loadFont('NotoKufiArabic', ['assets/fonts/NotoKufiArabic.ttf']);
    await _loadFont('NotoSansArabic', ['assets/fonts/NotoSansArabic.ttf']);
    await QuranService.loadHafs();
    // لغات غير العربي والإنكليزي تستعمل خط النظام، نحمّل خط حقيقي بداله
    await _loadFont('Roboto', [
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    ]);
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  Future<SettingsService> settings(Map<String, Object> extra) async {
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'lastQuranPage': 293,
      'tasbeeh':
          '{"subhan":33,"hamd":33,"akbar":12,"istighfar":100,"salawat":21}',
      ...extra,
    });
    return SettingsService(await SharedPreferences.getInstance());
  }

  Future<void> shot(
    WidgetTester t,
    String name,
    Map<String, Object> prefs,
    Widget? page, {
    Future<void> Function(WidgetTester t)? before,
    Size size = const Size(360, 640),
    double bottomPad = 0,
  }) async {
    // ظلال حقيقية بدل الخط الأسود اللي يرسمه وضع الاختبار
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    if (bottomPad > 0) {
      t.view.padding = FakeViewPadding(top: 36 * 3, bottom: bottomPad * 3);
      t.view.viewPadding = FakeViewPadding(top: 36 * 3, bottom: bottomPad * 3);
    }
    addTearDown(t.view.reset);
    final s = await settings(prefs);
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 500));
    if (page != null) {
      final ctx = t.element(find.byType(Scaffold).first);
      Navigator.of(ctx).push(MaterialPageRoute(builder: (_) => page));
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
    }
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 600));
    if (before != null) await before(t);
    await t.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('preview/store_1181/$name.png'),
    );
  }

  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('store');
    PathProviderPlatform.instance = _Paths(tmp.path);
  });
  // أحمد ٢ ك٢: «خلي صور متغيره الوانه»، بعدين «كثر الصور وقلل من الاوان الصارخه»:
  // ألوان هادئة حقيقية من التطبيق، وخلفيات الرئيسية الحقيقية، وصور للتابلت.
  Map<String, Object> p(String c, [String scene = 'none']) => {
        'language': 'ar',
        'homeAllShown1173': true,
        'colorTheme': c,
        'homeScene': scene,
      };
  Future<void> qibla(WidgetTester t, String name, String c, Size size) async {
    final s = await settings(p(c));
    final q = PrayerService.qiblaFor(s.city);
    QiblaScreen.debugEvents = Stream.value(CompassEvent.fromList([q - 25, 0, 10]));
    addTearDown(() => QiblaScreen.debugEvents = null);
    await shot(t, name, p(c), const QiblaScreen(), size: size);
  }

  // الموبايل: ٨ صور (أكثر شي يقبله Google Play)، 1080×1920
  testWidgets('phone 1 home', (t) => shot(t, 'phone/1_home', p('teal', 'portal_dusk'), null));
  testWidgets('phone 2 quran', (t) => shot(t, 'phone/2_quran', p('sand'),
      QuranReaderScreen(initialPage: QuranService.firstPageOf(36))));
  testWidgets('phone 3 heart', (t) => shot(t, 'phone/3_heart', p('dusty_rose'), const HeartScreen()));
  testWidgets('phone 4 wish', (t) => shot(t, 'phone/4_wish', p('sky'), const HeartScreen(wishes: true)));
  testWidgets('phone 5 adhkar', (t) => shot(t, 'phone/5_adhkar', p('green_gold'), AdhkarListScreen(category: kAdhkar.first)));
  // «قفل الشاشه خلي صوره اله»: «شاشة الجودي» نفسها
  testWidgets('phone 6 lock', (t) => shot(t, 'phone/6_lock', {...p('teal'), 'lockScreenColor': 'gold', 'lockScreenFace': 'dial', 'lockScreenStyle': 'classic'}, const LockScreenPage()));
  testWidgets('phone 7 listen', (t) => shot(t, 'phone/7_listen', p('slate'), const ListenScreen()));
  testWidgets('phone 8 tasbeeh', (t) => shot(t, 'phone/8_tasbeeh', p('soft_gold'), const TasbeehScreen()));

  // التابلت: ٧ إنش 1260×2240 و١٠ إنش 1620×2880 (نسبة 9:16)، شاشات ثانية حتى تكثر الصور
  for (final tab in const [('tab7', Size(630, 1120)), ('tab10', Size(810, 1440))]) {
    final n = tab.$1, z = tab.$2;
    testWidgets('$n 1 home', (t) => shot(t, '$n/1_home', p('olive', 'mosque_green_dawn'), null, size: z));
    testWidgets('$n 2 quran', (t) => shot(t, '$n/2_quran', p('teal'),
        QuranReaderScreen(initialPage: QuranService.firstPageOf(18)), size: z));
    testWidgets('$n 3 heart', (t) => shot(t, '$n/3_heart', p('lavender'), const HeartStateScreen(index: 0), size: z));
    testWidgets('$n 4 adhkar', (t) => shot(t, '$n/4_adhkar', p('peach'), const AdhkarMenuScreen(), size: z));
    testWidgets('$n 5 kids', (t) => shot(t, '$n/5_kids', p('coffee'), const KidsScreen(), size: z));
    testWidgets('$n 6 times', (t) => shot(t, '$n/6_times', p('sky', 'judi_sunrise'), const PrayerTimesScreen(), size: z));
    testWidgets('$n 7 lock', (t) => shot(t, '$n/7_lock', {...p('mint'), 'lockScreenColor': 'emerald', 'lockScreenFace': 'dial', 'lockScreenStyle': 'classic'}, const LockScreenPage(), size: z));
    testWidgets('$n 8 qibla', (t) => qibla(t, '$n/8_qibla', 'mint', z));
  }

}
