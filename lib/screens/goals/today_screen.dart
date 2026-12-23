import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../services/day_summary.dart';
import '../../services/feel_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../adhkar/adhkar_list_screen.dart';
import '../quran/quran_reader_screen.dart';
import '../tasbeeh_screen.dart';
import 'goals_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «إنجاز اليوم»: الصلوات (يأشّر عليها بنفسه)، الأذكار، القراءة، التسبيح،
/// وأهدافه، ونسبة للتشجيع وآخر ٧ أيام. كله على الجهاز ويبدي من جديد كل يوم.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).snapshotDay();
    });
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (!mounted) return;
    AppScope.read(context).snapshotDay();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final d = DaySummary.of(s);
    final quranMin = d.quranSecs ~/ 60;
    final goalMin = d.quranGoalSecs ~/ 60;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('today_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  TodayRing(percent: d.percent, size: 96),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      context.tr(d.messageKey),
                      key: const ValueKey('today_msg'),
                      style: const TextStyle(
                        fontSize: 18,
                        height: 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _Section(
            icon: Icons.mosque_rounded,
            title: context.tr('today_prayers'),
            trailing: context.tr('today_count', {
              'done': context.num(d.prayed.length),
              'total': context.num(kDayPrayers.length),
            }),
            done: d.prayed.length == kDayPrayers.length,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('today_prayers_hint'),
                  style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in kDayPrayers)
                      FilterChip(
                        key: ValueKey('prayed_$k'),
                        label: Text(
                          context.tr('prayer_$k'),
                          style: const TextStyle(fontSize: 16),
                        ),
                        selected: d.prayed.contains(k),
                        onSelected: (_) {
                          FeelService.tick('light');
                          s.togglePrayed(k);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          _Section(
            icon: Icons.wb_sunny_rounded,
            title: context.tr('today_adhkar'),
            trailing: context.tr('today_count', {
              'done': context.num(d.adhkarFull),
              'total': context.num(d.adhkar.length),
            }),
            done: d.adhkar.isNotEmpty && d.adhkarFull == d.adhkar.length,
            child: Column(
              children: [
                for (final e in d.adhkar.entries)
                  if (adhkarById(e.key) case final c?)
                    ListTile(
                      key: ValueKey('today_adhkar_${e.key}'),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: e.value >= 1
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.primary,
                            )
                          : SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                value: e.value,
                                strokeWidth: 3,
                                color: AppColors.primary,
                                backgroundColor: AppColors.primarySoft,
                              ),
                            ),
                      title: Text(
                        c.titleFor(context.isAr),
                        style: const TextStyle(fontSize: 16),
                      ),
                      // السهم يتقلب وحده حسب اتجاه اللغة
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _push(AdhkarListScreen(category: c)),
                    ),
              ],
            ),
          ),
          _Section(
            icon: Icons.menu_book_rounded,
            title: context.tr('today_quran'),
            trailing: d.quranDone
                ? context.tr('today_quran_done')
                : context.tr('today_quran_min', {
                    'done': context.num(quranMin.clamp(0, goalMin)),
                    'goal': context.num(goalMin),
                  }),
            done: d.quranDone,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('today_open_quran'),
                icon: const Icon(Icons.auto_stories_rounded),
                label: Text(context.tr('today_open')),
                onPressed: () => _push(
                  QuranReaderScreen(
                    initialPage: s.lastQuranPage > 0 ? s.lastQuranPage : 1,
                  ),
                ),
              ),
            ),
          ),
          _Section(
            icon: Icons.blur_circular_rounded,
            title: context.tr('today_dhikr'),
            trailing: context.num(d.dhikr),
            done: d.dhikr >= kDayDhikrGoal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.tr('today_dhikr_count', {
                    'n': context.num(d.dhikr),
                    'i': context.num(d.istighfar),
                  }),
                  key: const ValueKey('today_dhikr_count'),
                  style: const TextStyle(fontSize: 15),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(Icons.touch_app_rounded),
                    label: Text(context.tr('today_open')),
                    onPressed: () => _push(const TasbeehScreen()),
                  ),
                ),
              ],
            ),
          ),
          if (d.goalsTotal > 0)
            _Section(
              icon: Icons.flag_rounded,
              title: context.tr('today_goals'),
              trailing: context.tr('today_count', {
                'done': context.num(d.goalsDone),
                'total': context.num(d.goalsTotal),
              }),
              done: d.goalsDone == d.goalsTotal,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.checklist_rounded),
                  label: Text(context.tr('today_open')),
                  onPressed: () => _push(const GoalsScreen()),
                ),
              ),
            ),
          _WeekBars(percents: s.dayPercents, todayPct: d.percent),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
            child: Text(
              context.tr('today_private'),
              style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.done,
    required this.child,
  });
  final IconData icon;
  final String title;
  final String trailing;
  final bool done;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primaryMid),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (done)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                Text(
                  trailing,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryMid,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    );
  }
}

/// دائرة النسبة
class TodayRing extends StatelessWidget {
  const TodayRing({super.key, required this.percent, this.size = 64});
  final int percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: percent / 100,
              strokeWidth: size / 9,
              color: AppColors.primary,
              backgroundColor: AppColors.primarySoft,
            ),
          ),
          Text(
            context.isAr ? '${context.num(percent)}٪' : '$percent%',
            style: TextStyle(
              fontSize: size / 4,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// أعمدة آخر ٧ أيام (اليوم آخرها)
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.percents, required this.todayPct});
  final Map<String, int> percents;
  final int todayPct;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('today_week'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in days)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final today = day.day == now.day;
                          final pct = today
                              ? todayPct
                              : percents[SettingsService.dayKey(day)] ?? 0;
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                context.num(pct),
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                height: 4 + 60 * pct / 100,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: today
                                      ? AppColors.primary
                                      : AppColors.primaryMid.withValues(
                                          alpha: 0.55,
                                        ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                context.num(day.day),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: today
                                      ? FontWeight.w800
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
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
