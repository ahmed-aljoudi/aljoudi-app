import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _lum(Color c) => c.computeLuminance();
double _contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

void main() {
  tearDown(() {
    AppTheme.applyStyle('flat');
    AppTheme.applyDark(false);
  });

  test('الزجاجي خيار رابع وينحفظ، والأصل مسطّح', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.uiStyle, 'flat');
    await s.setUiStyle('glass');
    expect(s.uiStyle, 'glass');
    final again = SettingsService(await SharedPreferences.getInstance());
    expect(again.uiStyle, 'glass');
  });

  test('الثيم الزجاجي: بطاقات شفافة وكل صفحة فوق خلفيتها', () {
    AppTheme.applyStyle('glass');
    final t = AppTheme.light();
    expect(t.cardTheme.elevation, 0);
    expect(t.cardTheme.color!.a, lessThan(1));
    expect(t.scaffoldBackgroundColor, Colors.transparent);
    expect(
      t.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<GlassPageTransitions>(),
    );
  });

  test('الكتابة تبقى واضحة فوق البطاقة الزجاجية (نهاري وليلي)', () {
    for (final dark in [false, true]) {
      AppTheme.applyDark(dark);
      AppTheme.applyStyle('glass');
      // أسوأ حالة: البطاقة فوق أغمق/أفتح بقعة بالخلفية
      final card = AppDeco.glassFill;
      for (final under in [
        AppColors.cream,
        AppColors.primary,
        AppColors.accent,
      ]) {
        final seen = Color.alphaBlend(
          card,
          Color.alphaBlend(under.withValues(alpha: .34), AppColors.cream),
        );
        expect(
          _contrast(AppColors.text, seen),
          greaterThan(4.5),
          reason: 'dark=$dark',
        );
      }
    }
  });
}
