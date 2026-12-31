import 'package:aljoodi/screens/settings/appearance_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// لونك الخاص: شريط كل الألوان + فاتح/غامق + قوة اللون، والكتابة تبين دائماً
void main() {
  // عيّنة من كل الألوان: كل ٢٠ درجة × فاتح لغامق × قوي لرمادي
  final samples = <Color>[
    Colors.white,
    Colors.black,
    for (var h = 0.0; h < 360; h += 20)
      for (final l in const [.05, .2, .35, .5, .65, .8, .95])
        for (final sat in const [0.0, .4, 1.0])
          HSLColor.fromAHSL(1, h, sat, l).toColor(),
  ];

  test('الكتابة تبين على أي لون (غامقة على الفاتح وفاتحة على الغامق)', () {
    for (final c in samples) {
      expect(
        contrastRatio(c, readableOn(c)),
        greaterThanOrEqualTo(4.0),
        reason: '$c',
      );
    }
  });

  test('لونك الخاص للتطبيق: الأزرار والخلفية مقروءة بأي لون', () {
    for (final c in samples) {
      final p = customPalette(c);
      expect(
        contrastRatio(p.primary, Colors.white),
        greaterThanOrEqualTo(4.5),
        reason: '$c',
      );
      expect(
        contrastRatio(p.cream, const Color(0xFF3A2418)),
        greaterThanOrEqualTo(4.5),
        reason: '$c',
      );
    }
  });

  test('لون المصحف الخاص: الآيات واسم السورة يبينون بأي لون', () {
    for (final c in samples) {
      final m = customMushafPalette(c);
      expect(contrastRatio(m.page, m.text), greaterThanOrEqualTo(4.0));
      expect(
        contrastRatio(m.banner, m.bannerText),
        greaterThanOrEqualTo(4.5),
        reason: '$c',
      );
    }
  });

  testWidgets(
    'تختار لون من الشريط، وزر رجوع للأصلي يرجّعه، والألوان الجاهزة باقية',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'language': 'ar',
        'onboardingDone': true,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      // الألوان الجاهزة كلها باقية (١٨ هادئ + ٦ كلاسيك)، ولونك الخاص زيادة
      expect(kPalettes.where((p) => p.calm).length, 18);
      expect(kPalettes.length, 24);
      expect(kPalettes.any((p) => p.id == kCustomPaletteId), isFalse);
      await tester.binding.setSurfaceSize(const Size(412, 1400));
      await tester.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SingleChildScrollView(child: PaletteChooser()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      // الأصلي: زر الرجوع مطفي
      final reset = find.byKey(const Key('color_reset'));
      expect(tester.widget<TextButton>(reset).onPressed, isNull);

      await tester.tap(find.byKey(const Key('custom_color_tile')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hue_bar')), findsOneWidget);
      expect(find.byKey(const Key('light_bar')), findsOneWidget);
      expect(find.byKey(const Key('sat_bar')), findsOneWidget);
      // دكّة قرب آخر الشريط (أحمر/وردي)
      final bar = tester.getRect(find.byKey(const Key('hue_bar')));
      await tester.tapAt(Offset(bar.left + bar.width * .9, bar.center.dy));
      await tester.pump();
      await tester.tap(find.byKey(const Key('rainbow_done')));
      await tester.pumpAndSettle();

      expect(s.colorTheme, kCustomPaletteId);
      expect(s.customColor, isNot(0));
      final hue = HSVColor.fromColor(Color(s.customColor)).hue;
      expect(hue, closeTo(324, 6));

      await tester.tap(reset);
      await tester.pumpAndSettle();
      expect(s.colorTheme, kDefaultPaletteId);
      expect(s.colorShade, 'mid');
      // اللون الخاص يبقى محفوظ حتى يرجعله
      expect(s.customColor, isNot(0));
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('لون المصحف الخاص يتحفظ ويرجع للأصلي', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    // الأصلي صار «عاجي هادئ» (أحمد ٣١ ك١)
    expect(s.mushafPalette, same(kMushafColors[kDefaultMushafColor]));
    await s.setMushafCustomColor(0xFF203040);
    expect(s.mushafPalette.nameKey, 'mushaf_color_custom');
    expect(s.mushafPalette.page, const Color(0xFF203040));
    await s.setMushafColor(kDefaultMushafColor);
    expect(s.mushafPalette, same(kMushafColors[kDefaultMushafColor]));
  });
}
