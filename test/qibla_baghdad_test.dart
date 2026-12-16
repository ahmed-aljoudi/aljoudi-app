import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('qibla from Baghdad is about 200 degrees from north', () {
    const baghdad = City('بغداد', 33.3152, 44.3661, 'Baghdad');
    final q = PrayerService.qiblaFor(baghdad);
    expect(q, closeTo(199.9, 0.6));
  });
}
