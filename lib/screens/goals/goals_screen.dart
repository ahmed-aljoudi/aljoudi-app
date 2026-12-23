import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/feel_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../adhkar/adhkar_menu_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// هدف يومي: اسمه وأيقونته، ووين يوديك إذا ضغطت السهم (إذا اكو)
class DailyGoal {
  final String id;
  final IconData icon;
  final String? adhkarId; // يفتح قسم الأذكار المناسب
  const DailyGoal(this.id, this.icon, {this.adhkarId});
  String key() => 'goal_$id';
}

/// كل الأهداف اللي يكدر يختار منها. كلها اختيارية.
const List<DailyGoal> kDailyGoals = [
  DailyGoal('five_prayers', Icons.mosque_rounded),
  DailyGoal('fajr_ontime', Icons.wb_twilight_rounded, adhkarId: 'fajr'),
  DailyGoal('morning_adhkar', Icons.wb_sunny_rounded, adhkarId: 'morning'),
  DailyGoal('evening_adhkar', Icons.nights_stay_rounded, adhkarId: 'evening'),
  DailyGoal('quran_page', Icons.menu_book_rounded),
  DailyGoal('salawat', Icons.favorite_rounded),
  DailyGoal('istighfar', Icons.spa_rounded),
  DailyGoal('duha', Icons.light_mode_rounded),
  DailyGoal('witr', Icons.bedtime_rounded),
  DailyGoal('sleep_adhkar', Icons.king_bed_rounded, adhkarId: 'sleep'),
  DailyGoal('parents', Icons.diversity_1_rounded),
  DailyGoal('sadaqa', Icons.volunteer_activism_rounded),
  DailyGoal('help_others', Icons.handshake_rounded),
];

DailyGoal? goalById(String id) {
  for (final g in kDailyGoals) {
    if (g.id == id) return g;
  }
  return null;
}

/// "أهدافي اليوم": قائمة بسيطة يأشّر عليها، وترجع فاضية كل يوم جديد
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  void _edit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => const _ChooseGoalsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final done = s.goalsDoneToday();
    final goals = [
      for (final id in s.goalsSelected)
        if (goalById(id) != null) goalById(id)!,
    ];
    final count = goals.where((g) => done.contains(g.id)).length;
    final streak = s.goalsStreak();
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('goals_title')),
        actions: [
          IconButton(
            tooltip: context.tr('goals_edit'),
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: () => _edit(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _ProgressCard(count: count, total: goals.length, streak: streak),
          if (goals.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr('goals_empty'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: AppColors.textSoft),
              ),
            ),
          for (final g in goals)
            Card(
              child: CheckboxListTile(
                value: done.contains(g.id),
                onChanged: (_) {
                  FeelService.tick(s.tasbeehHaptic);
                  s.toggleGoal(g.id);
                },
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.primary,
                title: Text(
                  context.tr(g.key()),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: done.contains(g.id)
                        ? AppColors.textSoft
                        : AppColors.text,
                  ),
                ),
                secondary: g.adhkarId == null
                    ? Icon(g.icon, color: AppColors.primaryMid)
                    : IconButton(
                        tooltip: context.tr('goals_open'),
                        icon: Icon(g.icon, color: AppColors.primaryMid),
                        onPressed: () =>
                            AdhkarMenuScreen.open(context, g.adhkarId!),
                      ),
              ),
            ),
          Card(
            child: SwitchListTile(
              key: const Key('goals_excuse'),
              value: s.isExcuseDay(),
              onChanged: (_) => s.toggleExcuseDay(),
              secondary: Icon(Icons.spa_rounded, color: AppColors.primaryMid),
              title: Text(
                context.tr('goals_excuse'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                context.tr('goals_excuse_hint'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              context.tr('goals_note'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.count,
    required this.total,
    required this.streak,
  });
  final int count;
  final int total;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final all = total > 0 && count == total;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: total == 0 ? 0 : count / total,
                      strokeWidth: 8,
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.12,
                      ),
                      color: all ? AppColors.accent : AppColors.primary,
                    ),
                  ),
                  Text(
                    context.tr('goals_count', {
                      'n': context.num(count),
                      'm': context.num(total),
                    }),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(all ? 'goals_all_done' : 'goals_today'),
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    streak > 0
                        ? context.tr('goals_streak', {'n': context.num(streak)})
                        : context.tr('goals_streak_none'),
                    style: TextStyle(fontSize: 15, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChooseGoalsSheet extends StatelessWidget {
  const _ChooseGoalsSheet();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                context.tr('goals_choose'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            for (final g in kDailyGoals)
              SwitchListTile(
                value: s.goalsSelected.contains(g.id),
                onChanged: (on) {
                  final list = [
                    for (final x in kDailyGoals)
                      if (x.id == g.id ? on : s.goalsSelected.contains(x.id))
                        x.id,
                  ];
                  s.setGoalsSelected(list);
                },
                secondary: Icon(g.icon, color: AppColors.primaryMid),
                title: Text(context.tr(g.key())),
              ),
          ],
        ),
      ),
    );
  }
}
