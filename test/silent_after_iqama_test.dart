import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ملاحظة أحمد: الهزاز من الأذان لحد بعد الإقامة بـ ١٠ دقايق، والفجر ٣٠،
/// والمدة اختيارية لكل صلاة
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('المدة الافتراضية: الإقامة + ١٠، والفجر الإقامة + ٣٠', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.silentOn, isFalse); // اختياري، مطفي بالبداية
    expect(s.silentExtra('fajr'), 30);
    for (final k in ['dhuhr', 'asr', 'maghrib', 'isha']) {
      expect(s.silentExtra(k), 10);
    }
    expect(s.silentTotal('fajr'), s.iqamaAfter('fajr') + 30);
    expect(s.silentTotal('maghrib'), s.iqamaAfter('maghrib') + 10);
  });

  test('المستخدم يغيّر مدة كل صلاة وتنحفظ', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    await s.setSilentAfterIqama('asr', 20);
    await s.setIqamaMinutes('asr', 12);
    expect(s.silentTotal('asr'), 32);
    final again = SettingsService(prefs);
    expect(again.silentExtra('asr'), 20);
    expect(again.silentExtra('fajr'), 30);
  });
}
