import 'dart:convert';
// ignore_for_file: invalid_use_of_visible_for_testing_member
// إثبات 1.13.2: نفس اللي سوّاه أحمد بتلفونه، خطوة خطوة، صور حقيقية من التطبيق.
//   flutter test tool/screenshots/proof_1132_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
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
    await _loadFont('Harmattan', ['assets/fonts/Harmattan-Regular.ttf']);
    await _loadFont('NotoKufiArabic', ['assets/fonts/NotoKufiArabic.ttf']);
    await _loadFont('NotoSansArabic', ['assets/fonts/NotoSansArabic.ttf']);
    await QuranService.loadHafs();
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  testWidgets('proof_1132', (t) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    const size = Size(392, 870);
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final tmp = Directory.systemTemp.createTempSync('proof');
    String moshaf(int id, String name) => jsonEncode({
      'id': id,
      'name': name,
      'server': 'https://x/',
      'surah_list': List.generate(114, (i) => i + 1).join(','),
      'moshaf_type': 11,
    });
    final names = ['مشاري العفاسي', 'عبد الباسط عبد الصمد', 'ماهر المعيقلي'];
    File('${tmp.path}/reciters.json').writeAsStringSync(
      '{"reciters":[${[for (var i = 0; i < names.length; i++) '{"id":${i + 1},"name":"${names[i]}","moshaf":[${moshaf(i + 1, 'حفص عن عاصم - مرتل')}]}'].join(',')}]}',
    );
    PathProviderPlatform.instance = _Paths(tmp.path);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'locationAsked': true,
      'colorTheme': 'teal',
      'printedOffered': true,
      // نسخة قديمة: المطبوع كان مختار، وآخر صفحة البقرة
      'printedMushaf': true,
      'lastQuranPage': 2,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    var n = 0;
    Future<void> snap(String name) async {
      await t.pump(const Duration(milliseconds: 500));
      n++;
      await expectLater(
        find.byType(AljoodiApp),
        matchesGoldenFile(
          'preview/proof_${n.toString().padLeft(2, '0')}_$name.png',
        ),
      );
    }

    // زر الرجوع مال التلفون
    Future<void> back() async {
      // ignore: invalid_use_of_protected_member
      await t.binding.handlePopRoute();
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      // ignore: avoid_print
      print(
        'BACK readers=${find.byType(QuranReaderScreen, skipOffstage: false).evaluate().length} sheets=${find.byType(BottomSheet).evaluate().length}',
      );
    }

    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 800));
    // ١. صفحة القرآن
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('القرآن'),
      ),
    );
    await t.pump(const Duration(milliseconds: 800));
    final tawba = find.text('سورة التوبة');
    await t.scrollUntilVisible(
      tawba,
      200,
      scrollable: find.byType(Scrollable).at(1),
    );
    await t.pump(const Duration(milliseconds: 300));
    await snap('quran_tab');
    // ٢. يفتح التوبة: المصحف المكتوب، الشاشة كلها للقرآن
    await t.tap(tawba);
    await t.pump();
    await t.pump(const Duration(milliseconds: 1200));
    expect(find.byType(Image), findsNothing);
    await snap('tawba_text');
    // ٣. ضغطة مطوّلة على الآية ٣
    final first = QuranService.display(
      9,
      3,
      stripBasmala: true,
    ).split(' ').first;
    Offset? at;
    for (final rp in t.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    )) {
      var off = 0;
      rp.text.visitChildren((span) {
        if (at != null) return false;
        if (span is TextSpan) {
          final txt = span.text ?? '';
          if (span.recognizer is LongPressGestureRecognizer &&
              txt.contains(first)) {
            final b = rp
                .getBoxesForSelection(
                  TextSelection(
                    baseOffset: off,
                    extentOffset: off + txt.length,
                  ),
                )
                .first;
            at = rp.localToGlobal(
              Offset((b.left + b.right) / 2, (b.top + b.bottom) / 2),
            );
          }
          off += txt.length;
        } else if (span is PlaceholderSpan) {
          off += 1;
        }
        return true;
      });
      if (at != null) break;
    }
    expect(at, isNotNull, reason: 'ayah 3 text');
    await t.longPressAt(at!);
    await t.pump();
    await t.pump(const Duration(milliseconds: 800));
    expect(find.textContaining('الآية ٣'), findsWidgets);
    await snap('long_press_ayah3');
    // ٤. «خليها علامة توقف»
    await t.tap(find.text('اجعلها علامة توقف'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(s.stopSurah, 9);
    expect(s.stopAyah, 3);
    await snap('stop_mark_set');
    await t.pump(const Duration(seconds: 4));
    // ٥. يرجع لصفحة القرآن، ويدوس «علامة التوقف»
    await back();
    await back();
    await t.tap(find.byKey(const Key('qtile_stop')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1200));
    expect(find.byKey(const ValueKey('stop_chip')), findsOneWidget);
    await snap('stop_icon_opens_tawba3');
    // ٦. يقرا: يقلب صفحتين لقدّام
    for (var i = 0; i < 2; i++) {
      await t.fling(find.byType(PageView), const Offset(300, 0), 1500);
      for (var k = 0; k < 6; k++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }
    final readTo = s.lastQuranPage;
    expect(readTo, greaterThan(QuranService.pageOf(9, 3)));
    await t.tapAt(const Offset(5, 450));
    await t.pump(const Duration(milliseconds: 400));
    await snap('read_two_pages');
    // ٧. يرجع ويدوس «آخر صفحة»
    await back();
    await t.tap(find.byKey(const Key('quran_last_opened')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1200));
    await t.tapAt(const Offset(5, 450));
    await t.pump(const Duration(milliseconds: 400));
    expect(s.lastQuranPage, readTo);
    await snap('last_page_opens_it');
    await back();
    // ٨. يسمع الكهف بقسم الاستماع ويوكّف بالآية ١٠
    await t.runAsync(() async {
      PlayerService.debugHear([(18, 10)], 0, resumeReciter: 'ar.alafasy');
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    PlayerService.playingAyah.value = null;
    // قسم «استماع» بالشريط تحت (أول زر من اليسار)
    final hp = t.getCenter(find.byIcon(Icons.headphones_rounded).last);
    await t.tapAt(hp);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pump(const Duration(milliseconds: 800));
    await snap('listen_resume_kahf10');
    expect(find.textContaining('الكهف'), findsWidgets);
    // ٩. يرجع للقرآن: علامة التوقف بعدها التوبة ٣، وآخر صفحة ما تغيّرت
    await t.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('القرآن'),
      ),
    );
    await t.pump(const Duration(milliseconds: 800));
    await t.tap(find.byKey(const Key('qtile_stop')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1200));
    expect(s.stopSurah, 9);
    expect(s.lastQuranPage, readTo);
    await snap('stop_still_tawba3');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
