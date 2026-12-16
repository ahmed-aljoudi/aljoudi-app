import 'package:aljoodi/services/salawat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('كل ساعة من ٨ الصبح لحد ١٠ بالليل', () {
    final p = salawatPlan(
      every: 60,
      from: 480,
      to: 1320,
      quietAtPrayers: false,
    );
    expect(p.daily.length, 15);
    expect(p.daily.first, 480);
    expect(p.daily.last, 1320);
    expect(p.friday, isEmpty);
  });

  test('يسكت قرب الصلاة', () {
    // الظهر ١٢:٠٠ والعصر ٣:٠٥
    final p = salawatPlan(
      every: 30,
      from: 600,
      to: 960,
      prayerMinutes: [720, 905],
    );
    // ١١:٥٠ (٧١٠) أول الهدوء، ١٢:٠٠ و١٢:٢٠ ساكتين، و٣:٠٠ و٣:٣٠ ساكتين
    expect(p.daily.contains(720), isFalse);
    expect(p.daily.contains(690), isTrue);
    expect(p.daily.contains(750), isTrue);
    expect(p.daily.contains(900), isFalse);
    expect(p.daily.contains(930), isFalse);
    expect(p.daily.contains(960), isTrue);
  });

  test('الجمعة بين الأوقات، وما يتجاوز الحد', () {
    final p = salawatPlan(
      every: 60,
      from: 480,
      to: 600,
      fridayMore: true,
      quietAtPrayers: false,
    );
    expect(p.daily, [480, 540, 600]);
    expect(p.friday, [510, 570]);
    final big = salawatPlan(
      every: 15,
      from: 0,
      to: 1439,
      quietAtPrayers: false,
      maxSlots: 16,
    );
    expect(big.daily.length + big.friday.length, 16);
  });

  test('يلف على نص الليل', () {
    final p = salawatPlan(
      every: 120,
      from: 1320,
      to: 120,
      quietAtPrayers: false,
    );
    expect(p.daily, [1320, 0, 120]);
  });

  test('كل النصوص بيها الصلاة أو مصدرها', () {
    for (final t in [...kSalawatTexts, kSalawatFriday]) {
      expect(
        t.ar.contains('صَلِّ') ||
            t.ar.contains('رواه') ||
            t.ar.contains('الأحزاب'),
        isTrue,
      );
      expect(t.en, isNotEmpty);
    }
  });
}
