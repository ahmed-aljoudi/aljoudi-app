import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('تنبيه قبل الشروق اختياري، ينحفظ ويعيد جدولة التنبيهات', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    expect(s.sunriseOn, isFalse);
    expect(s.sunriseMinutes, 15);
    final key = s.notificationKey;
    await s.setExtras(sunrise: true, sunriseMin: 20);
    final s2 = SettingsService(prefs);
    expect(s2.sunriseOn, isTrue);
    expect(s2.sunriseMinutes, 20);
    expect(s2.notificationKey, isNot(key));
  });

  test('الليلي الأسود الكامل يخلي الخلفية سوده بس بالليلي', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.blackNight, isFalse);
    await s.setBlackNight(true);
    expect(s.blackNight, isTrue);
    AppTheme.applyDark(true, black: true);
    expect(AppColors.cream, Colors.black);
    AppTheme.applyDark(true);
    expect(AppColors.cream, isNot(Colors.black));
    AppTheme.applyDark(false, black: true);
    expect(AppColors.cream, isNot(Colors.black));
    AppTheme.applyDark(false);
  });
}
