// أحمد ٣١ ك١: «ضيف اختيار الدقايق»: تذكير أذكار بعد الصلاة يجي بعد
// ١٠ أو ١٥ أو ٢٠ أو ٣٠ دقيقة من الأذان، والأصل ٢٠ مثل ما چان.
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('default 20, choice saved, odd values ignored', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = SettingsService(p);
    expect(s.afterPrayerMinutes, 20);
    final k1 = s.notificationKey;
    await s.setAfterPrayerMinutes(10);
    expect(s.notificationKey, isNot(k1));
    await s.setAfterPrayerMinutes(7);
    expect(SettingsService(p).afterPrayerMinutes, 10);
    SharedPreferences.setMockInitialValues({'afterPrayerMinutes': 99});
    final s2 = SettingsService(await SharedPreferences.getInstance());
    expect(s2.afterPrayerMinutes, 20);
  });

  test('hint has the minutes in every language', () {
    for (final l in kLanguages) {
      for (final k in ['after_fajr_maghrib_hint_n', 'after_others_hint_n']) {
        expect(
          Strings.get(l.code, k, {'n': 15}),
          contains('15'),
          reason: '${l.code} $k',
        );
      }
      expect(
        Strings.get(l.code, 'after_minutes_title'),
        isNot('after_minutes_title'),
      );
    }
  });
}
