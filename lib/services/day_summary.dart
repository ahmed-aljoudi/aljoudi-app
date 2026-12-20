import '../data/adhkar_data.dart';
import 'settings_service.dart';

/// أقسام الأذكار اللي تنحسب بإنجاز اليوم: الصباح والمساء وأذكار كل صلاة
const List<String> kDayAdhkar = [
  'morning',
  'evening',
  'after_fajr',
  'after_dhuhr',
  'after_asr',
  'after_maghrib',
  'after_isha',
];

/// الصلوات الخمس اللي يأشّر عليها
const List<String> kDayPrayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/// كم ذكر بالمسبحة يعتبر جزء الذكر كامل
const int kDayDhikrGoal = 100;

/// «إنجاز اليوم»: خلاصة بسيطة لشنو سوّى اليوم، كلها من الجهاز نفسه.
/// النسبة للتشجيع بس: معدّل الأجزاء (الصلوات، الأذكار، القراءة، الذكر،
/// والأهداف إذا مختار أهداف).
class DaySummary {
  final List<String> prayed;
  final Map<String, double> adhkar; // كل قسم: كم خلص منه (٠ إلى ١)
  final int quranSecs;
  final int quranGoalSecs;
  final int dhikr;
  final int istighfar;
  final int goalsDone;
  final int goalsTotal;

  const DaySummary({
    required this.prayed,
    required this.adhkar,
    required this.quranSecs,
    required this.quranGoalSecs,
    required this.dhikr,
    required this.istighfar,
    required this.goalsDone,
    required this.goalsTotal,
  });

  static DaySummary of(SettingsService s, [DateTime? now]) {
    final adhkar = <String, double>{};
    for (final id in kDayAdhkar) {
      final c = adhkarById(id);
      if (c == null || c.items.isEmpty) continue;
      final p = s.adhkarProgress(id);
      var done = 0;
      for (var i = 0; i < c.items.length; i++) {
        if ((p[i] ?? 0) >= c.items[i].count) done++;
      }
      adhkar[id] = done / c.items.length;
    }
    final goals = s.goalsSelected;
    final done = s.goalsDoneToday(now);
    return DaySummary(
      prayed: [
        for (final k in s.prayedToday(now))
          if (kDayPrayers.contains(k)) k,
      ],
      adhkar: adhkar,
      quranSecs: s.quranReadToday(now),
      // إذا هدف القراءة مطفي نحسب ٥ دقايق
      quranGoalSecs: (s.quranGoalMin > 0 ? s.quranGoalMin : 5) * 60,
      dhikr: s.dhikrToday,
      istighfar: s.istighfarToday,
      goalsDone: goals.where(done.contains).length,
      goalsTotal: goals.length,
    );
  }

  double get prayersPart => prayed.length / kDayPrayers.length;
  double get adhkarPart => adhkar.isEmpty
      ? 0
      : adhkar.values.reduce((a, b) => a + b) / adhkar.length;
  int get adhkarFull => adhkar.values.where((v) => v >= 1).length;
  bool get quranDone => quranSecs >= quranGoalSecs;
  double get quranPart => (quranSecs / quranGoalSecs).clamp(0.0, 1.0);
  double get dhikrPart => (dhikr / kDayDhikrGoal).clamp(0.0, 1.0);
  double? get goalsPart => goalsTotal == 0 ? null : goalsDone / goalsTotal;

  /// النسبة من ١٠٠
  int get percent {
    final parts = [prayersPart, adhkarPart, quranPart, dhikrPart, ?goalsPart];
    final avg = parts.reduce((a, b) => a + b) / parts.length;
    return (avg * 100).round().clamp(0, 100);
  }

  /// كلمة تشجيع حسب النسبة (بدون أي لوم)
  String get messageKey => switch (percent) {
    0 => 'today_msg_0',
    < 40 => 'today_msg_1',
    < 80 => 'today_msg_2',
    < 100 => 'today_msg_3',
    _ => 'today_msg_4',
  };
}
