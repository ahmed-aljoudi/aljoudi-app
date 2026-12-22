import 'package:aljoodi/screens/goals/goals_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SettingsService> fresh() async {
    SharedPreferences.setMockInitialValues({});
    return SettingsService(await SharedPreferences.getInstance());
  }

  test('الأهداف الافتراضية كلها موجودة بالقائمة', () async {
    for (final id in kDefaultGoals) {
      expect(goalById(id), isNotNull, reason: id);
    }
  });

  test('التأشير والإلغاء، واليوم الجديد يرجع فاضي', () async {
    final s = await fresh();
    final d1 = DateTime(2026, 12, 16, 10);
    await s.toggleGoal('salawat', d1);
    expect(s.goalsDoneToday(d1), ['salawat']);
    await s.toggleGoal('salawat', d1);
    expect(s.goalsDoneToday(d1), isEmpty);
    await s.toggleGoal('salawat', d1);
    expect(s.goalsDoneToday(DateTime(2026, 12, 17, 6)), isEmpty);
  });

  test('الأيام الكاملة ورا بعض تنحسب', () async {
    final s = await fresh();
    await s.setGoalsSelected(['salawat', 'istighfar']);
    for (final day in [14, 15, 16]) {
      final d = DateTime(2026, 12, day, 20);
      await s.toggleGoal('salawat', d);
      await s.toggleGoal('istighfar', d);
    }
    // اليوم ١٧ بعده ما كمّل، فنحسب من البارحة
    expect(s.goalsStreak(DateTime(2026, 12, 17, 9)), 3);
    // إذا شال وحدة باليوم ١٦ ينقطع
    await s.toggleGoal('istighfar', DateTime(2026, 12, 16, 22));
    expect(s.goalsStreak(DateTime(2026, 12, 17, 9)), 0);
    expect(s.goalsStreak(DateTime(2026, 12, 15, 23)), 2);
  });

  test('كل هدف إله نص بكل اللغات', () {
    // تتأكد منها اختبارات تطابق المفاتيح، وهنا نتأكد إن الهدف إله مفتاح
    for (final g in kDailyGoals) {
      expect(g.key(), startsWith('goal_'));
    }
  });

  test('يوم العذر ما يكسر السلسلة وما ينحسب', () async {
    final s = await fresh();
    await s.setGoalsSelected(['salawat']);
    for (final day in [13, 14, 16]) {
      await s.toggleGoal('salawat', DateTime(2026, 12, day, 20));
    }
    // ١٥ فاتت: السلسلة تنقطع
    expect(s.goalsStreak(DateTime(2026, 12, 17, 9)), 1);
    await s.toggleExcuseDay(DateTime(2026, 12, 15));
    expect(s.isExcuseDay(DateTime(2026, 12, 15, 12)), isTrue);
    expect(s.goalsStreak(DateTime(2026, 12, 17, 9)), 3);
    // اليوم نفسه عذر: يبقى العدد مثل ما هو
    await s.toggleExcuseDay(DateTime(2026, 12, 17));
    expect(s.goalsStreak(DateTime(2026, 12, 17, 9)), 3);
    await s.toggleExcuseDay(DateTime(2026, 12, 15));
    expect(s.goalsStreak(DateTime(2026, 12, 17, 9)), 1);
  });

  test('أعمال الخير الجديدة موجودة واختيارية', () async {
    expect(goalById('sadaqa'), isNotNull);
    expect(goalById('help_others'), isNotNull);
    expect(kDefaultGoals.contains('sadaqa'), isFalse);
  });
}
