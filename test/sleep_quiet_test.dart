import 'package:aljoodi/services/salawat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('يرجع بعد إقامة الفجر بنص ساعة', () {
    // الفجر ٥:٣٢، الإقامة بعده ٢٠ دقيقة، ونص ساعة = ٦:٢٢
    expect(
      sleepWakeMinute(fajrMinute: 5 * 60 + 32, iqamaAfter: 20, afterFajr: 30),
      6 * 60 + 22,
    );
  });

  test('من ١٠ بالليل لحد الصحوة ماكو تذكير، والأذان مو داخل بيها', () {
    final w = awakeWindow(sleepOn: true, sleepFrom: 22 * 60, wake: 6 * 60 + 22);
    final plan = salawatPlan(
      every: 30,
      from: w.from,
      to: w.to,
      quietAtPrayers: false,
    );
    expect(plan.daily.first, 6 * 60 + 22);
    expect(
      plan.daily.every((m) => !inSleepWindow(m, 22 * 60, 6 * 60 + 22)),
      isTrue,
    );
    expect(plan.daily.last, lessThan(22 * 60));
    expect(plan.daily.contains(23 * 60), isFalse);
    expect(plan.daily.contains(3 * 60), isFalse);
  });

  test('كل ساعة، كل ساعتين، كل ٤ ساعات', () {
    final w = awakeWindow(sleepOn: true, sleepFrom: 22 * 60, wake: 6 * 60);
    for (final every in [30, 60, 120, 240]) {
      final p = salawatPlan(
        every: every,
        from: w.from,
        to: w.to,
        quietAtPrayers: false,
      );
      expect(p.daily[1] - p.daily[0], every);
    }
  });

  test('إذا وقت النوم مطفي، التذكير طول اليوم', () {
    final w = awakeWindow(sleepOn: false, sleepFrom: 22 * 60, wake: 6 * 60);
    final p = salawatPlan(
      every: 60,
      from: w.from,
      to: w.to,
      quietAtPrayers: false,
    );
    expect(p.daily.length, 24);
  });

  test('وقت نوم يختاره هو (مثلاً ٩ بالليل لحد ٧ الصبح)', () {
    expect(inSleepWindow(21 * 60 + 30, 21 * 60, 7 * 60), isTrue);
    expect(inSleepWindow(6 * 60 + 59, 21 * 60, 7 * 60), isTrue);
    expect(inSleepWindow(7 * 60, 21 * 60, 7 * 60), isFalse);
    expect(inSleepWindow(12 * 60, 21 * 60, 7 * 60), isFalse);
  });

  test('الساعات القديمة للاستغفار تتحول لأقرب فترة', () {
    expect(nearestDhikrEvery(3 * 60), 180);
    expect(nearestDhikrEvery(6 * 60), 240);
    expect(nearestDhikrEvery(60), 60);
    expect(nearestDhikrEvery(20), 30);
  });
}
