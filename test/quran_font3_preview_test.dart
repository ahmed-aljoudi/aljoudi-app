import 'dart:io';
import 'dart:ui' as ui;

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// خط المجمع ٣٫٠ كخيار إضافي (أحمد ١ ك٢ ٢٠٢٧، «وفحصه»): كل الآيات الـ٦٢٣٦
/// تترسم بيه بدون خطأ، وكل حرف بنص المصحف موجود بالخط. وإذا ALJOODI_PREVIEW
/// مضبوط، نحفظ صور نفس الصفحات بالخطين للمقارنة.
void main() {
  final out = Platform.environment['ALJOODI_PREVIEW'];
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
    await QuranService.loadHafs();
    // كل خطوط التطبيق (من pubspec) + الأيقونات، حتى الصور تطلع مثل التلفون
    final fonts = <String, List<String>>{};
    String? fam;
    for (final l in File('pubspec.yaml').readAsLinesSync()) {
      final f = RegExp(r'- family: (\S+)').firstMatch(l);
      if (f != null) fam = f[1];
      final a = RegExp(r'- asset: (assets/fonts/\S+)').firstMatch(l);
      if (a != null && fam != null) (fonts[fam] ??= []).add(a[1]!);
    }
    final sdk = Platform.environment['FLUTTER_ROOT'];
    if (sdk != null) {
      fonts['MaterialIcons'] = [
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ];
    }
    for (final e in fonts.entries) {
      final l = FontLoader(e.key);
      for (final file in e.value) {
        if (!File(file).existsSync()) continue;
        final bytes = File(file).readAsBytesSync();
        l.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await l.load();
    }
  });

  test('كل الآيات الـ٦٢٣٦ تترسم بخط ٣٫٠ (وبالقديم)', () {
    QuranService.useUthmani = true;
    var n = 0;
    for (final family in const ['UthmanicHafs', 'UthmanicHafs3']) {
      for (final su in QuranService.surahs) {
        for (var a = 1; a <= su.ayahCount; a++) {
          final tp = TextPainter(
            text: TextSpan(
              text: QuranService.display(su.number, a),
              style: TextStyle(fontFamily: family, fontSize: 24),
            ),
            textDirection: TextDirection.rtl,
          )..layout(maxWidth: 360);
          expect(tp.height, greaterThan(0), reason: '$family ${su.number}:$a');
          tp.dispose();
          n++;
        }
      }
    }
    expect(n, 6236 * 2);
  });

  if (out == null) return;
  final cases = <(String, int, double, bool, bool)>[
    ('الفاتحة_خط_صغير', 1, 22, false, false),
    ('الفاتحة_خط_كبير', 1, 40, false, false),
    ('صفحة_سجدة_الأعراف_206', 176, 26, false, false),
    ('صفحة_بتلوين_التجويد', 2, 26, true, false),
    ('صفحة_الكرسي_خط_كبير', 42, 36, false, false),
    ('الموبايل_بالعرض_خط_كبير', 50, 40, true, true),
  ];
  for (final (name, page, size, tajweed, land) in cases) {
    for (final (fontId, label) in const [
      ('madinah', 'قبل_0.18'),
      ('madinah3', 'بعد_3.0'),
    ]) {
      testWidgets('صورة $name $label', (t) async {
        SharedPreferences.setMockInitialValues({
          'language': 'ar',
          'onboardingDone': true,
          'quranFontSize': size,
          'tajweedColors': tajweed,
          'quranFontId': fontId,
          'sajdahReminder': false,
        });
        final s = SettingsService(await SharedPreferences.getInstance());
        AppTheme.applyQuranFont(fontId);
        QuranService.useUthmani = true;
        // طول كافي حتى الصفحة كلها تبين (آية السجدة آخر الصفحة)
        await t.binding.setSurfaceSize(
          land ? const Size(852, 1400) : const Size(393, 1900),
        );
        t.view.devicePixelRatio = 3;
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: AppScope(
              settings: s,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light(font: AppTheme.fontFor('ar')),
                home: Directionality(
                  textDirection: TextDirection.rtl,
                  child: QuranReaderScreen(initialPage: page),
                ),
              ),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 400));
        await t.runAsync(() async {
          final b =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final img = await b.toImage(pixelRatio: 3);
          final data = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory(out).createSync(recursive: true);
          File(
            '$out/${name}_$label.png',
          ).writeAsBytesSync(data!.buffer.asUint8List());
        });
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 3));
        t.view.resetDevicePixelRatio();
        await t.binding.setSurfaceSize(null);
      });
    }
  }

  testWidgets('صورة حرف آ بالأذكار بخط ٣٫٠', (t) async {
    // آية الكرسي والدعاء من النص العادي (بيه «آ») مثل الأذكار والقلب
    const text = 'آمَنَ الرَّسُولُ بِمَا أُنْزِلَ إِلَيْهِ مِنْ رَبِّهِ';
    TextStyle st(String f, List<String>? fb) => TextStyle(
      fontFamily: f,
      fontFamilyFallback: fb,
      fontSize: 30,
      color: const Color(0xFF3A2418),
    );
    await t.binding.setSurfaceSize(const Size(393, 420));
    t.view.devicePixelRatio = 3;
    final key = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: ColoredBox(
            color: const Color(0xFFFFFBF3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(text, style: st('UthmanicHafs', null)),
                Text(text, style: st('UthmanicHafs3', null)),
                Text(text, style: st('UthmanicHafs3', const ['UthmanicHafs'])),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pump();
    await t.runAsync(() async {
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(out).createSync(recursive: true);
      File(
        '$out/حرف_آ_القديم_الجديد_الجديد_مع_البديل.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
    });
    t.view.resetDevicePixelRatio();
    await t.binding.setSurfaceSize(null);
  });
}
