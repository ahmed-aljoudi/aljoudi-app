// يقارن مواقيت الجودي بمواقيت مرجعية من موقع الأذان (aladhan.com) لنفس اليوم
// ونفس طريقة الحساب، لمدن من قارات مختلفة. المسموح فرق دقيقة وحدة بسبب التقريب.
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:aljoodi/services/prayer_service.dart';

class _Ref {
  final String name, method, zone;
  final double lat, lng;
  final DateTime day;
  final List<String> times; // fajr sunrise dhuhr asr maghrib isha
  /// فروقات مقصودة بالطريقة نفسها (لجنة رؤية الهلال تضيف دقائق احتياط
  /// للظهر +٥ والمغرب +٣، وموقع الأذان ما يضيفها)
  final Map<int, int> designed;
  const _Ref(
    this.name,
    this.lat,
    this.lng,
    this.zone,
    this.method,
    this.day,
    this.times, [
    this.designed = const {},
  ]);
}

final _refs = [
  _Ref(
    'Baghdad',
    33.3152,
    44.3661,
    'Asia/Baghdad',
    'mwl',
    DateTime(2026, 12, 15),
    ['05:30', '06:59', '11:58', '14:39', '16:57', '18:20'],
  ),
  _Ref(
    'Baghdad (summer)',
    33.3152,
    44.3661,
    'Asia/Baghdad',
    'mwl',
    DateTime(2026, 6, 21),
    ['03:10', '04:54', '12:04', '15:48', '19:15', '20:51'],
  ),
  _Ref(
    'Mecca',
    21.4225,
    39.8262,
    'Asia/Riyadh',
    'umm_al_qura',
    DateTime(2026, 12, 15),
    ['05:29', '06:51', '12:16', '15:20', '17:41', '19:11'],
  ),
  _Ref(
    'Cairo',
    30.0444,
    31.2357,
    'Africa/Cairo',
    'egyptian',
    DateTime(2026, 12, 15),
    ['05:11', '06:43', '11:50', '14:39', '16:57', '18:20'],
  ),
  _Ref(
    'Jakarta',
    -6.2088,
    106.8456,
    'Asia/Jakarta',
    'indonesia',
    DateTime(2026, 12, 15),
    ['04:08', '05:33', '11:48', '15:15', '18:02', '19:18'],
  ),
  _Ref(
    'London',
    51.5074,
    -0.1278,
    'Europe/London',
    'moonsighting',
    DateTime(2026, 12, 15),
    ['06:19', '08:00', '11:56', '13:36', '15:52', '17:29'],
    {2: 5, 4: 3},
  ),
  _Ref(
    'Karachi',
    24.8607,
    67.0011,
    'Asia/Karachi',
    'karachi',
    DateTime(2026, 12, 15),
    ['05:47', '07:09', '12:27', '15:26', '17:45', '19:07'],
  ),
  _Ref(
    'Istanbul',
    41.0082,
    28.9784,
    'Europe/Istanbul',
    'turkiye',
    DateTime(2026, 12, 15),
    ['06:43', '08:15', '13:04', '15:23', '17:44', '19:10'],
  ),
  _Ref(
    'New York',
    40.7128,
    -74.0060,
    'America/New_York',
    'isna',
    DateTime(2026, 12, 15),
    ['05:51', '07:13', '11:51', '14:12', '16:29', '17:52'],
  ),
];

void main() {
  setUpAll(tzdata.initializeTimeZones);

  for (final r in _refs) {
    test('prayer times match reference: ${r.name}', () {
      final loc = tz.getLocation(r.zone);
      final got = PrayerService.compute(
        r.day,
        lat: r.lat,
        lng: r.lng,
        params: PrayerService.paramsFor(methodKey: r.method, lat: r.lat),
        loc: loc,
      );
      final report = <String>[];
      var worst = 0;
      for (var i = 0; i < PrayerName.values.length; i++) {
        final t = got[PrayerName.values[i]]!;
        expect(
          t.day,
          r.day.day,
          reason: '${r.name} ${PrayerName.values[i]} date',
        );
        final p = r.times[i].split(':');
        final refMin = int.parse(p[0]) * 60 + int.parse(p[1]);
        final diff = (t.hour * 60 + t.minute) - refMin - (r.designed[i] ?? 0);
        if (diff.abs() > worst) worst = diff.abs();
        report.add('${PrayerName.values[i].name}:${diff >= 0 ? '+' : ''}$diff');
      }
      // ignore: avoid_print
      print('${r.name.padRight(18)} ${report.join('  ')}');
      expect(worst, lessThanOrEqualTo(1), reason: report.join(' '));
    });
  }
}
