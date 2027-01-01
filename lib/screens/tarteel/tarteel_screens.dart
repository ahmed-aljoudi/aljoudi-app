import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/tarteel_log.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'tarteel_home_screen.dart';
import 'tarteel_play_sheet.dart';
import 'tarteel_widgets.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

String _surahOfPage(BuildContext context, int page) {
  final seg = QuranService.page(page).first;
  return context.surahName(seg.surah, QuranService.surah(seg.surah).name);
}

class _Empty extends StatelessWidget {
  const _Empty(this.icon, this.textKey);
  final IconData icon;
  final String textKey;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: AppColors.accent),
          const SizedBox(height: 12),
          Text(
            context.tr(textKey),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, color: AppColors.textSoft),
          ),
        ],
      ),
    ),
  );
}

/// مراجعة اليوم: الصفحات اللي وكت مراجعتها (المراجعة تتباعد كل ما تنقرى زين)
class TarteelReviewScreen extends StatelessWidget {
  const TarteelReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final log = AppScope.of(context).tarteel;
    final now = DateTime.now();
    final due = log.dueOn(now);
    final soon =
        log.pages.values
            .where(
              (p) =>
                  p.due.compareTo(TarteelLog.dayKey(now)) > 0 &&
                  p.due.compareTo(
                        TarteelLog.dayKey(now.add(const Duration(days: 7))),
                      ) <=
                      0,
            )
            .toList()
          ..sort((a, b) => a.due.compareTo(b.due));
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('tarteel_review'))),
      body: due.isEmpty && soon.isEmpty
          ? const _Empty(Icons.event_available_rounded, 'tarteel_review_empty')
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                if (due.isNotEmpty)
                  SectionTitle(
                    context.tr('tarteel_review_now', {
                      'n': context.num(due.length),
                    }),
                  ),
                for (final p in due) _PageRow(p: p, due: true),
                if (soon.isNotEmpty)
                  SectionTitle(context.tr('tarteel_review_soon')),
                for (final p in soon) _PageRow(p: p, due: false),
                const SizedBox(height: 8),
                Text(
                  context.tr('tarteel_review_rule'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSoft, fontSize: 14),
                ),
              ],
            ),
    );
  }
}

class _PageRow extends StatelessWidget {
  const _PageRow({required this.p, required this.due});
  final TarteelPage p;
  final bool due;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      key: Key('tarteel_review_${p.page}'),
      leading: CircleAvatar(
        backgroundColor: due
            ? TarteelColors.green
            : AppColors.accent.withValues(alpha: 0.25),
        child: Text(
          context.num(p.page),
          style: TextStyle(
            color: due ? Colors.white : AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        '${context.tr('page_n', {'n': context.num(p.page)})} • ${_surahOfPage(context, p.page)}',
      ),
      subtitle: Row(
        children: [
          for (var i = 0; i < TarteelLog.intervals.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 3),
              child: Icon(
                Icons.circle,
                size: 9,
                color: i < p.stage
                    ? TarteelColors.green
                    : AppColors.textSoft.withValues(alpha: 0.3),
              ),
            ),
          const SizedBox(width: 6),
          Flexible(child: Text(tarteelStageName(context, p))),
        ],
      ),
      trailing: Icon(
        due ? Icons.mic_rounded : Icons.schedule_rounded,
        color: due ? TarteelColors.green : AppColors.textSoft,
      ),
      onTap: () => TarteelHomeScreen.openReader(context, p.page),
    ),
  );
}

/// أغلاطي: الآيات اللي غلط بيها، الأكثر أول، وكل وحدة تنفتح تسميعها
class TarteelMistakesScreen extends StatefulWidget {
  const TarteelMistakesScreen({super.key, this.current = const {}});

  /// أغلاط الصفحة المفتوحة هسه (بعدها ما انحفظت بالسجل): تطلع ويا الباقي
  /// حتى العدد الأحمر بالشريط والقائمة هنا يتطابقون
  final Map<(int, int), List<String>> current;

  @override
  State<TarteelMistakesScreen> createState() => _TarteelMistakesScreenState();
}

class _TarteelMistakesScreenState extends State<TarteelMistakesScreen> {
  /// بس الأغلاط اللي تكررت بأكثر من جلسة
  bool _repeatedOnly = false;

  Future<void> _listen(TarteelMistake m) async {
    final s = AppScope.read(context);
    try {
      await PlayerService.playRange(
        ayahReciterById(s.ayahReciter),
        m.surah,
        m.ayah,
        m.surah,
        m.ayah,
        speed: s.tarteelSpeed,
        saveData: s.ayahSaveData,
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final log = AppScope.of(context).tarteel;
    final all = [
      // أغلاط هاي الصفحة أول شي (وإذا نفس الآية بالسجل، تنجمع وياها)
      for (final e in widget.current.entries)
        if (!log.mistakes.containsKey('${e.key.$1}:${e.key.$2}'))
          TarteelMistake(
            e.key.$1,
            e.key.$2,
            count: e.value.isEmpty ? 1 : e.value.length,
            times: 1,
            words: List.of(e.value),
          ),
      ...log.mistakeList,
    ];
    final repeated = log.repeatedMistakes;
    final list = _repeatedOnly ? repeated : all;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('tarteel_my_mistakes')),
        actions: [
          if (all.isNotEmpty)
            // زر بكلمته (كل زر بيه اسمه)، ومسح الكل يسأل قبل
            TextButton.icon(
              key: const Key('tarteel_mistakes_clear'),
              style: TextButton.styleFrom(
                foregroundColor: IconTheme.of(context).color,
              ),
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(context.tr('tarteel_mistakes_clear_short')),
              onPressed: () async {
                final ok = await confirmDanger(
                  context,
                  titleKey: 'tarteel_mistakes_clear',
                  messageKey: 'tarteel_mistakes_clear_msg',
                );
                if (ok) await log.clearAllMistakes();
              },
            ),
        ],
      ),
      body: all.isEmpty
          ? const _Empty(Icons.verified_rounded, 'tarteel_mistakes_empty')
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: list.length + 1,
              itemBuilder: (context, j) {
                if (j == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          key: const Key('mistakes_all'),
                          label: Text(
                            context.tr('tarteel_mistakes_all', {
                              'n': context.num(all.length),
                            }),
                          ),
                          selected: !_repeatedOnly,
                          onSelected: (_) =>
                              setState(() => _repeatedOnly = false),
                        ),
                        ChoiceChip(
                          key: const Key('mistakes_repeated'),
                          label: Text(
                            context.tr('tarteel_mistakes_repeated', {
                              'n': context.num(repeated.length),
                            }),
                          ),
                          selected: _repeatedOnly,
                          onSelected: (_) =>
                              setState(() => _repeatedOnly = true),
                        ),
                      ],
                    ),
                  );
                }
                final m = list[j - 1];
                final page = QuranService.pageOf(m.surah, m.ayah);
                return Card(
                  key: Key('tarteel_mistake_${m.key}'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${context.surahName(m.surah, QuranService.surah(m.surah).name)} • ${context.tr('ayah_n', {'n': context.num(m.ayah)})}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: TarteelColors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                context.tr('tarteel_times', {
                                  'n': context.num(m.count),
                                }),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            IconButton(
                              tooltip: context.tr('tarteel_mistake_fixed'),
                              icon: const Icon(Icons.check_circle_outline),
                              onPressed: () async {
                                final ok = await confirmDanger(
                                  context,
                                  titleKey: 'tarteel_mistake_fixed',
                                  messageKey: 'tarteel_mistake_fixed_msg',
                                );
                                if (ok) await log.clearMistake(m.key);
                              },
                            ),
                          ],
                        ),
                        if (m.words.isNotEmpty)
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                for (final w in m.words)
                                  Chip(
                                    label: Text(
                                      AppTheme.qt(w),
                                      style: TextStyle(
                                        fontFamily: AppTheme.quranFont,
                                        fontFamilyFallback:
                                            AppTheme.quranFallback,
                                        fontSize: 20,
                                        color: TarteelColors.red,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (m.repeated)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              context.tr('tarteel_repeated_n', {
                                'n': context.num(m.times),
                              }),
                              style: const TextStyle(
                                color: TarteelColors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        Wrap(
                          spacing: 4,
                          children: [
                            TextButton.icon(
                              key: Key('mistake_listen_${m.key}'),
                              icon: const Icon(Icons.volume_up_rounded),
                              label: Text(context.tr('tarteel_listen_ayah')),
                              onPressed: () => _listen(m),
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.mic_rounded),
                              label: Text(
                                context.tr('tarteel_recite_page', {
                                  'p': context.num(page),
                                }),
                              ),
                              onPressed: () =>
                                  TarteelHomeScreen.openReader(context, page),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// إحصائياتي: الأيام، الوقت، الكلمات، خريطة الأجزاء، والسور اللي تحتاج مراجعة
class TarteelStatsScreen extends StatelessWidget {
  const TarteelStatsScreen({super.key});

  static List<int> _pagesOfJuz(int juz) => [
    for (var p = 1; p <= QuranService.totalPages; p++)
      if (QuranService.juzOfPage(p) == juz) p,
  ];

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context);
    final log = settings.tarteel;
    final now = DateTime.now();
    final hours = log.totalSecs / 3600;
    String pct(double v) =>
        '${context.num(v.toStringAsFixed(v < 10 ? 1 : 0))}%';
    final weak = log.mistakesBySurah.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final last14 = [
      for (var i = 13; i >= 0; i--) log.dayOf(now.subtract(Duration(days: i))),
    ];
    final maxWords = last14.fold<int>(1, (m, d) => d.words > m ? d.words : m);
    Widget stat(IconData icon, String value, String labelKey, {Key? key}) =>
        Card(
          key: key,
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  context.tr(labelKey),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        );
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('tarteel_stats'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.95,
            children: [
              stat(
                Icons.local_fire_department_rounded,
                context.num(log.streak(now)),
                'tarteel_stat_streak',
                key: const Key('tarteel_stat_streak'),
              ),
              stat(
                Icons.emoji_events_rounded,
                context.num(log.bestStreak),
                'tarteel_stat_best',
              ),
              stat(
                Icons.calendar_month_rounded,
                context.num(log.activeDays),
                'tarteel_stat_days',
              ),
              stat(
                Icons.timer_outlined,
                context.num(
                  hours >= 1
                      ? hours.toStringAsFixed(1)
                      : '${(log.totalSecs / 60).round()}',
                ),
                hours >= 1 ? 'tarteel_stat_hours' : 'tarteel_stat_minutes',
              ),
              stat(
                Icons.format_list_numbered_rounded,
                context.num(log.totalAyat),
                'tarteel_stat_ayat',
                key: const Key('tarteel_stat_ayat'),
              ),
              stat(
                Icons.short_text_rounded,
                context.num(log.totalWords),
                'tarteel_stat_words',
              ),
              stat(
                Icons.auto_stories_rounded,
                context.num(log.memorizedPages),
                'tarteel_stat_kept',
                key: const Key('tarteel_stat_kept'),
              ),
              stat(
                Icons.pie_chart_rounded,
                pct(log.memorizedPercent),
                'tarteel_stat_kept_pct',
                key: const Key('tarteel_stat_kept_pct'),
              ),
              stat(
                Icons.menu_book_rounded,
                settings.hasKhatma
                    ? pct(settings.khatmaPage * 100 / QuranService.totalPages)
                    : '—',
                'tarteel_stat_khatma',
                key: const Key('tarteel_stat_khatma'),
              ),
            ],
          ),
          if (settings.tarteelBadges) ...[
            SectionTitle(context.tr('tarteel_badges')),
            TarteelBadges(log: log),
          ],
          SectionTitle(context.tr('tarteel_stat_last14')),
          SizedBox(
            height: 90,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in last14)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Container(
                        height: 6 + 80 * d.words / maxWords,
                        decoration: BoxDecoration(
                          color: d.words > 0
                              ? TarteelColors.green
                              : AppColors.textSoft.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SectionTitle(context.tr('tarteel_stat_juz')),
          GridView.count(
            crossAxisCount: 6,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 5,
            crossAxisSpacing: 5,
            children: [
              for (var j = 1; j <= 30; j++)
                Builder(
                  builder: (context) {
                    final pages = _pagesOfJuz(j);
                    final kept = pages.where(log.isMemorized).length;
                    final v = pages.isEmpty ? 0.0 : kept / pages.length;
                    return Tooltip(
                      message: context.tr('tarteel_juz_kept', {
                        'j': context.num(j),
                        'n': context.num(kept),
                        't': context.num(pages.length),
                      }),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color.lerp(
                            AppColors.textSoft.withValues(alpha: 0.12),
                            TarteelColors.green,
                            v,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          context.num(j),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: v > 0.5 ? Colors.white : AppColors.text,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          if (weak.isNotEmpty) ...[
            SectionTitle(context.tr('tarteel_stat_weak')),
            for (final e in weak.take(5))
              ListTile(
                dense: true,
                leading: const Icon(
                  Icons.trending_down_rounded,
                  color: TarteelColors.red,
                ),
                title: Text(
                  context.surahName(e.key, QuranService.surah(e.key).name),
                ),
                trailing: Text(
                  context.tr('tarteel_times', {'n': context.num(e.value)}),
                ),
                onTap: () => TarteelHomeScreen.openReader(
                  context,
                  QuranService.firstPageOf(e.key),
                  surah: e.key,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// اسمع وكرر: تختار آيات وقارئ وسرعة، ويكررها بعدد المرات اللي تريده
/// (نفس «حدد الآيات» بوضع الاستماع)
class TarteelRepeatScreen extends StatelessWidget {
  const TarteelRepeatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final last = s.tarteel.lastPage > 0 ? s.tarteel.lastPage : 1;
    final seg = QuranService.page(last).first;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('tarteel_listen_repeat'))),
      body: TarteelPlayPanel(
        page: last,
        surah: seg.surah,
        ayah: seg.start,
        asSheet: false,
      ),
    );
  }
}
