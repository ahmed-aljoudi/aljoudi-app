import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/services/compass_math.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('qibla from Baghdad is about 200 degrees from north', () {
    const baghdad = City('بغداد', 33.3152, 44.3661, 'Baghdad');
    final q = PrayerService.qiblaFor(baghdad);
    expect(q, closeTo(199.9, 0.6));
  });

  test('distance from Baghdad to the Kaaba is about 1,400 km', () {
    final km = QiblaGeo.kaabaKm(33.3152, 44.3661);
    expect(km, closeTo(1399, 8));
  });

  test('great-circle path starts and ends at the two points', () {
    final p = QiblaGeo.path(33.3, 44.4, kKaabaLat, kKaabaLng);
    expect(p.first.lat, closeTo(33.3, 1e-6));
    expect(p.last.lng, closeTo(kKaabaLng, 1e-6));
  });

  test('moon position is sensible (full moon rises opposite the sun)', () {
    // بدر ١٥ رمضان تقريبًا: 2025-03-14 18:00 UTC
    final when = DateTime.utc(2025, 3, 14, 18);
    final m = QiblaGeo.moon(when, 33.3152, 44.3661);
    final sun = CompassMath.sun(when, 33.3152, 44.3661);
    expect(sun.altitude, lessThan(0));
    expect(m.altitude, greaterThan(0));
    expect(CompassMath.diff180(m.azimuth, sun.azimuth).abs(), greaterThan(150));
  });
}
