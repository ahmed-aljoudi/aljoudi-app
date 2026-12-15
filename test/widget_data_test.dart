import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/widget_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  test('widget data: 14 days, 5 ordered prayers, Hijri date', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    final d = WidgetService.build(s);
    final days = d['days']! as List;
    expect(days.length, 14);
    expect((d['labels']! as List).length, 5);
    for (final day in days.cast<Map<String, Object>>()) {
      final t = (day['t']! as List).cast<int>();
      expect(t.length, 5);
      for (var i = 1; i < 5; i++) {
        expect(t[i], greaterThan(t[i - 1]));
      }
      expect((day['s']! as List).length, 5);
      expect(day['h'], isNotEmpty);
    }
  });
}
