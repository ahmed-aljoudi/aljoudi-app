import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/tarteel_log.dart';
import '../../theme/app_theme.dart';
import '../quran/hifz_screen.dart';
import '../quran/quran_reader_screen.dart';
import '../quran/recite_engine_screen.dart';
import 'tajweed_check_screen.dart';
import 'tarteel_recordings_screen.dart';
import 'tarteel_screens.dart';
import 'tarteel_voice_screen.dart';
import 'tarteel_widgets.dart';
import 'voice_search_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';
import 'hifz_test_screen.dart';

/// قسم «الترتيل»: عالم الحفظ والمراجعة لحاله، والقراءة العادية تبقى بسيطة.
/// كل شي بيه اختياري، ومحفوظ على الموبايل بس.
class TarteelHomeScreen extends StatelessWidget {
  const TarteelHomeScreen({super.key});

  static void openReader(BuildContext context, int page, {int? surah}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            QuranReaderScreen(initialPage: page, surah: surah, tarteel: true),
      ),
    );
  }

  /// يختار سورة ويبدي تسميعها من أول صفحة
  static Future<void> pickSurah(BuildContext context) async {
    final n = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          key: const Key('tarteel_surah_list'),
          itemCount: 114,
          itemBuilder: (ctx, i) {
            final s = QuranService.surah(i + 1);
            return ListTile(
              key: Key('tarteel_surah_${i + 1}'),
              leading: CircleAvatar(
                backgroundColor: AppColors.accent.withValues(alpha: 0.2),
                child: Text(
                  ctx.num(i + 1),
                  style: TextStyle(color: AppColors.primary, fontSize: 14),
                ),
              ),
              title: Text(ctx.surahName(i + 1, s.name)),
              subtitle: Text(ctx.tr('ayat_count', {'n': ctx.num(s.ayahCount)})),
              onTap: () => Navigator.of(ctx).pop(i + 1),
            );
          },
        ),
      ),
    );
    if (n != null && context.mounted) {
      openReader(context, QuranService.firstPageOf(n), surah: n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final log = s.tarteel;
    final now = DateTime.now();
    final today = log.dayOf(now);
    final streak = log.streak(now);
    final due = log.dueOn(now).length;
    final mistakes = log.mistakes.length;
    final continuePage = log.lastPage > 0
        ? log.lastPage
        : (s.lastQuranPage > 0 ? s.lastQuranPage : 1);
    return Scaffold(
      // كقسم بالشريط تحت: شريط التشغيل بالأساس، وإذا انفتح من مكان ثاني هنا
      bottomNavigationBar: ModalRoute.of(context)?.canPop ?? false
          ? const PlayerBar()
          : null,
      appBar: JAppBar(
        title: Text(context.tr('tarteel_section')),
        actions: [
          IconButton(
            key: const Key('tarteel_plan'),
            tooltip: context.tr('tarteel_plan'),
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => showTarteelPlanSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Card(
            color: AppColors.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: TarteelRing(
                          done: today.pages,
                          goal: log.goalPages,
                          size: 64,
                          stroke: 6,
                          label:
                              '${context.num(today.pages)}/${context.num(log.goalPages)}',
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('tarteel_goal_today', {
                                'n': context.num(today.pages),
                                'g': context.num(log.goalPages),
                              }),
                              style: TextStyle(
                                color: AppColors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  color: Color(0xFFFFB74D),
                                  size: 20,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    context.tr('tarteel_streak', {
                                      'n': context.num(streak),
                                    }),
                                    key: const Key('tarteel_streak'),
                                    style: TextStyle(
                                      color: AppColors.onColorSoft,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              context.tr('tarteel_minutes_today', {
                                'n': context.num((today.secs / 60).round()),
                              }),
                              style: TextStyle(
                                color: AppColors.onColorSoft,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('tarteel_continue'),
                    style: FilledButton.styleFrom(
                      backgroundColor: TarteelColors.button,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.mic_rounded),
                    label: Text(
                      context.tr('tarteel_continue', {
                        'p': context.num(continuePage),
                      }),
                      style: const TextStyle(fontSize: 17),
                    ),
                    onPressed: () => openReader(context, continuePage),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (s.tarteelChallenge)
            _ChallengeCard(
              day: today,
              challenge: TarteelChallenge.of(now),
              onStart: () => openReader(context, continuePage),
            ),
          _ProgressCard(s: s),
          if (s.tarteelBadges && log.badges.any((b) => b.$2)) ...[
            const SizedBox(height: 8),
            Card(
              child: InkWell(
                key: const Key('tarteel_home_badges'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TarteelStatsScreen()),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.tr('tarteel_badges_n', {
                          'n': context.num(
                            log.badges.where((b) => b.$2).length,
                          ),
                          't': context.num(log.badges.length),
                        }),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      TarteelBadges(log: log, onlyEarned: true),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          // فحص ٣١ ك١: بالتلفون الصغير والإنكليزي العنوان (سطرين) كان يطلع
          // من المربع. نفس الشكل، بس المربع ما يقصر أقل من اللي يلزم المحتوى.
          LayoutBuilder(
            builder: (context, c) {
              final w = (c.maxWidth - 8) / 2;
              final need =
                  24 +
                  30 +
                  6 +
                  MediaQuery.textScalerOf(context).scale(16 * 1.6 * 2);
              return GridView(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: w / 1.55 > need ? w / 1.55 : need,
                ),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _Tile(
                    key: const Key('tarteel_tile_surah'),
                    icon: Icons.menu_book_rounded,
                    title: context.tr('tarteel_pick_surah'),
                    onTap: () => pickSurah(context),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_review'),
                    icon: Icons.event_repeat_rounded,
                    title: context.tr('tarteel_review'),
                    badge: due,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TarteelReviewScreen(),
                      ),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_mistakes'),
                    icon: Icons.error_outline_rounded,
                    title: context.tr('tarteel_my_mistakes'),
                    badge: mistakes,
                    badgeColor: TarteelColors.red,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TarteelMistakesScreen(),
                      ),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_stats'),
                    icon: Icons.insights_rounded,
                    title: context.tr('tarteel_stats'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TarteelStatsScreen(),
                      ),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_search'),
                    icon: Icons.manage_search_rounded,
                    title: context.tr('tarteel_voice_search'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const VoiceSearchScreen(returnPage: false),
                      ),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_range'),
                    icon: Icons.format_list_numbered_rtl_rounded,
                    title: context.tr('tarteel_range'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HifzScreen()),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_engine'),
                    icon: s.reciteEngine == 'tarteel'
                        ? Icons.offline_bolt_rounded
                        : Icons.cloud_outlined,
                    title: context.tr('recite_engine'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ReciteEngineScreen(),
                      ),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_tajweed'),
                    icon: Icons.record_voice_over_rounded,
                    title: context.tr('tajweed_check'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TajweedCheckScreen(),
                      ),
                    ),
                  ),
                  // أحمد ٣١ ك١: «اختبار الحفظ» زر جديد داخل «صحّح ترتيلي»
                  _Tile(
                    key: const Key('tarteel_tile_hifz_test'),
                    icon: Icons.visibility_off_rounded,
                    title: context.tr('hifz_test'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HifzTestScreen()),
                    ),
                  ),
                  _Tile(
                    key: const Key('tarteel_tile_recordings'),
                    icon: Icons.download_for_offline_rounded,
                    title: context.tr('tarteel_recordings'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TarteelRecordingsScreen(),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('tarteel_private'),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSoft, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge = 0,
    this.badgeColor,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final int badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 30),
                const Spacer(),
                if (badge > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor ?? TarteelColors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      context.num(badge),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ),
  );
}

/// خطة الحفظ: كم صفحة باليوم، والتذكير اليومي (اختياري)
Future<void> showTarteelPlanSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  backgroundColor: AppColors.surface,
  builder: (ctx) {
    final s = AppScope.of(ctx);
    final log = s.tarteel;
    final m = s.tarteelRemindMinute;
    final time = TimeOfDay(hour: m ~/ 60, minute: m % 60);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ctx.tr('tarteel_plan'),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    ctx.tr('tarteel_goal_label'),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                IconButton(
                  key: const Key('tarteel_goal_minus'),
                  tooltip: context.tr('a11y_less'),
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: log.goalPages > 1
                      ? () => log.setGoal(log.goalPages - 1)
                      : null,
                ),
                Text(
                  ctx.num(log.goalPages),
                  key: const Key('tarteel_goal_value'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  key: const Key('tarteel_goal_plus'),
                  tooltip: context.tr('a11y_more'),
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: log.goalPages < 20
                      ? () => log.setGoal(log.goalPages + 1)
                      : null,
                ),
              ],
            ),
            Text(
              ctx.tr('tarteel_review_rule'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
            const Divider(height: 24),
            SwitchListTile(
              key: const Key('tarteel_hide_default'),
              contentPadding: EdgeInsets.zero,
              title: Text(ctx.tr('tarteel_hide_default')),
              subtitle: Text(ctx.tr('tarteel_hide_default_tip')),
              value: s.tarteelHide,
              onChanged: (v) => s.setTarteelView(hide: v),
            ),
            SwitchListTile(
              key: const Key('tarteel_badges_on'),
              contentPadding: EdgeInsets.zero,
              title: Text(ctx.tr('tarteel_badges_show')),
              value: s.tarteelBadges,
              onChanged: (v) => s.setTarteelView(badges: v),
            ),
            SwitchListTile(
              key: const Key('tarteel_challenge_on'),
              contentPadding: EdgeInsets.zero,
              title: Text(ctx.tr('tarteel_challenge_show')),
              value: s.tarteelChallenge,
              onChanged: s.setTarteelChallenge,
            ),
            SwitchListTile(
              key: const Key('tarteel_live_on'),
              contentPadding: EdgeInsets.zero,
              title: Text(ctx.tr('tarteel_live')),
              subtitle: Text(ctx.tr('tarteel_live_tip')),
              value: s.tarteelLive,
              onChanged: s.setTarteelLive,
            ),
            SwitchListTile(
              key: const Key('tarteel_save_voice'),
              contentPadding: EdgeInsets.zero,
              title: Text(ctx.tr('tarteel_save_voice')),
              subtitle: Text(ctx.tr('tarteel_save_voice_tip')),
              value: s.tarteelSaveVoice,
              onChanged: s.setTarteelSaveVoice,
            ),
            ListTile(
              key: const Key('tarteel_my_voice'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.headphones_rounded),
              title: Text(ctx.tr('tarteel_my_voice')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(ctx).push(
                MaterialPageRoute(builder: (_) => const TarteelVoiceScreen()),
              ),
            ),
            SwitchListTile(
              key: const Key('tarteel_remind'),
              contentPadding: EdgeInsets.zero,
              title: Text(ctx.tr('tarteel_remind')),
              subtitle: Text(
                s.tarteelRemindOn
                    ? ctx.tr('tarteel_remind_at', {'t': time.format(ctx)})
                    : ctx.tr('tarteel_remind_off'),
              ),
              value: s.tarteelRemindOn,
              onChanged: (v) => s.setTarteelRemind(on: v),
            ),
            if (s.tarteelRemindOn)
              OutlinedButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text(ctx.tr('tarteel_remind_change')),
                onPressed: () async {
                  final t = await showTimePicker(
                    context: ctx,
                    initialTime: time,
                  );
                  if (t != null) {
                    await s.setTarteelRemind(minute: t.hour * 60 + t.minute);
                  }
                },
              ),
          ],
        ),
      ),
    );
  },
);

/// يرجّع اسم مرحلة الصفحة بخطة المراجعة
String tarteelStageName(BuildContext context, TarteelPage p) => context.tr(
  p.stage >= TarteelLog.memorizedStage
      ? 'tarteel_stage_kept'
      : 'tarteel_stage_new',
);

/// تحدي اليوم (اختياري): شغلة صغيرة تتبدّل كل يوم، ويبين وين وصلت
class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.day,
    required this.challenge,
    required this.onStart,
  });
  final TarteelDay day;
  final TarteelChallenge challenge;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    final got = c.progress(day).clamp(0, c.target);
    final done = c.done(day);
    return Card(
      key: const Key('tarteel_challenge'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  done ? Icons.emoji_events_rounded : Icons.bolt_rounded,
                  color: done ? const Color(0xFFE8B21E) : TarteelColors.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('tarteel_challenge'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${context.num(got)} / ${context.num(c.target)}',
                  style: TextStyle(color: AppColors.textSoft),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              done
                  ? context.tr('tarteel_ch_done')
                  : context.tr('tarteel_ch_${c.kind}', {
                      'n': context.num(c.target),
                    }),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: got / c.target,
                minHeight: 8,
                color: TarteelColors.green,
                backgroundColor: TarteelColors.green.withValues(alpha: 0.15),
              ),
            ),
            if (!done)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const Key('tarteel_challenge_start'),
                  onPressed: onStart,
                  child: Text(context.tr('tarteel_ch_start')),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// تقدّمي: أطول مداومة، نسبة الحفظ، نسبة الختمة، الآيات، والوقت
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.s});
  final SettingsService s;

  @override
  Widget build(BuildContext context) {
    final log = s.tarteel;
    String pct(double v) =>
        '${context.num(v.toStringAsFixed(v < 10 ? 1 : 0))}%';
    final mins = (log.totalSecs / 60).round();
    Widget item(String value, String key, Key k) => Expanded(
      child: Column(
        key: k,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(
            context.tr(key),
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(fontSize: 12, color: AppColors.textSoft),
          ),
        ],
      ),
    );
    return Card(
      key: const Key('tarteel_progress_card'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            item(
              context.num(log.bestStreak),
              'tarteel_stat_best',
              const Key('progress_best'),
            ),
            item(
              pct(log.memorizedPercent),
              'tarteel_stat_kept_pct',
              const Key('progress_kept'),
            ),
            item(
              s.hasKhatma
                  ? pct(s.khatmaPage * 100 / QuranService.totalPages)
                  : '—',
              'tarteel_stat_khatma',
              const Key('progress_khatma'),
            ),
            item(
              context.num(log.totalAyat),
              'tarteel_stat_ayat',
              const Key('progress_ayat'),
            ),
            item(
              context.num(mins),
              'tarteel_stat_minutes',
              const Key('progress_time'),
            ),
          ],
        ),
      ),
    );
  }
}
