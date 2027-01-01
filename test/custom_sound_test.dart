import 'package:aljoodi/services/alert_sounds.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('custom adhan: add, use, remove resets to defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    final key0 = s.notificationKey;

    await s.addCustomSound('custom_1', 'مؤذن', 'content://media/x/1');
    expect(AlertSounds.byId('custom_1').uri, 'content://media/x/1');
    expect(AlertSounds.all.any((x) => x.id == 'custom_1'), isTrue);
    expect(s.notificationKey, isNot(key0));

    await s.setPrayerSound('fajr', 'custom_1');
    await s.setIqamaSound('custom_1');

    // يبقى محفوظ بعد ما يرجع يفتح التطبيق
    final s2 = SettingsService(prefs);
    expect(s2.customSounds.single['name'], 'مؤذن');
    expect(AlertSounds.byId('custom_1').isCustom, isTrue);

    await s2.removeCustomSound('custom_1');
    expect(s2.customSounds, isEmpty);
    expect(s2.prayerSound('fajr'), 'adhan_fajr_iant');
    expect(s2.iqamaSound, 'tone_short');
    expect(AlertSounds.all.any((x) => x.id == 'custom_1'), isFalse);
  });
}
