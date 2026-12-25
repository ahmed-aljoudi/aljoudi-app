import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('car dua: saves switch, devices and the native text', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    expect(s.carDuaOn, isFalse);
    await s.setCarDuaOn(true);
    await s.toggleCarDevice('AA:BB');
    await s.toggleCarDevice('CC:DD');
    await s.toggleCarDevice('AA:BB');
    expect(prefs.getBool('carDuaOn'), isTrue);
    expect(prefs.getString('carDevices'), 'CC:DD');
    expect(prefs.getString('carDuaTitle'), 'دعاء الركوب');
    expect(
      prefs.getString('carDuaText'),
      contains('سُبْحَانَ الَّذِي سَخَّرَ'),
    );
    await s.setLanguage('en');
    expect(prefs.getString('carDuaTitle'), 'Riding supplication');
    final s2 = SettingsService(prefs);
    expect(s2.carDuaOn, isTrue);
    expect(s2.carDevices, ['CC:DD']);
  });

  test('car off: getting-off reminder saves its own text', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    expect(s.carOffOn, isFalse);
    await s.setCarDuaOn(true);
    await s.setCarOffOn(true);
    expect(prefs.getBool('carOffOn'), isTrue);
    expect(prefs.getString('carOffTitle'), 'عندما تنزل في مكان');
    expect(prefs.getString('carOffText'), contains('بِكَلِمَاتِ اللَّهِ'));
    expect(SettingsService(prefs).carOffOn, isTrue);
  });
}
