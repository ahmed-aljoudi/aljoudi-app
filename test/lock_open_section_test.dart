// ٢٥ ك١: أزرار «مربعات» بشاشة القفل تفتح قسمها (مو أول التطبيق)
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('زر القسم من شاشة القفل ينقرا مرة وحدة، والقديم ينترك', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(await s.takeLockOpen(), isNull);
    await s.setLockOpen('qibla');
    expect(await s.takeLockOpen(), 'qibla');
    expect(await s.takeLockOpen(), isNull);
    SharedPreferences.setMockInitialValues({
      'lockOpenSection':
          'quran|${DateTime.now().millisecondsSinceEpoch - 10 * 60 * 1000}',
    });
    final s2 = SettingsService(await SharedPreferences.getInstance());
    expect(await s2.takeLockOpen(), isNull);
  });
}
