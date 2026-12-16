import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('كل الألوان بيها ٢٤ مجموعة وأسماء ومعرّفات ما تتكرر', () {
    expect(kPalettes.length, 24);
    expect(kPalettes.first.id, 'warm');
    expect(kPalettes.map((p) => p.id).toSet().length, kPalettes.length);
    expect(kPalettes.where((p) => p.calm).length, 18);
    expect(kPalettes.where((p) => p.nightBg != null).length, 4);
    for (final p in kPalettes) {
      expect(p.nameAr.trim(), isNotEmpty);
      expect(p.nameEn.trim(), isNotEmpty);
    }
  });

  test('الكتابة البيضاء تبين على اللون الأساسي بكل الدرجات', () {
    for (final p in kPalettes.where((p) => p.calm)) {
      final mid = p.shaded('mid');
      final light = p.shaded('light');
      final deep = p.shaded('deep');
      expect(
        contrastRatio(mid.primary, Colors.white),
        greaterThanOrEqualTo(4.5),
        reason: p.id,
      );
      expect(
        contrastRatio(light.primary, Colors.white),
        greaterThanOrEqualTo(3.4),
        reason: '${p.id} light',
      );
      expect(
        contrastRatio(deep.primary, Colors.white),
        greaterThan(contrastRatio(mid.primary, Colors.white)),
        reason: '${p.id} deep',
      );
      expect(
        contrastRatio(mid.primaryDark, Colors.white),
        greaterThanOrEqualTo(3.0),
        reason: '${p.id} dark mode',
      );
      // الفاتح أفتح والغامق أغمق
      expect(
        light.primary.computeLuminance(),
        greaterThan(mid.primary.computeLuminance()),
      );
      expect(
        deep.primary.computeLuminance(),
        lessThan(mid.primary.computeLuminance()),
      );
    }
  });

  test('الألوان الليلية تغيّر خلفية الوضع الليلي', () {
    AppTheme.applyPalette('night_blue');
    AppTheme.applyDark(true);
    expect(AppColors.cream, const Color(0xFF141B2D));
    expect(AppColors.surface, isNot(const Color(0xFF241C17)));
    AppTheme.applyPalette('warm');
    expect(AppColors.cream, const Color(0xFF17110D));
    AppTheme.applyDark(false);
  });

  test('تغيير الدرجة يغيّر اللون، ونفس الاختيار ما يعيد الرسم', () {
    expect(AppTheme.applyPalette('olive', 'mid'), isTrue);
    final mid = AppColors.palette.primary;
    expect(AppTheme.applyPalette('olive', 'mid'), isFalse);
    expect(AppTheme.applyPalette('olive', 'deep'), isTrue);
    expect(AppColors.palette.primary, isNot(mid));
    AppTheme.applyPalette('warm');
  });
}
