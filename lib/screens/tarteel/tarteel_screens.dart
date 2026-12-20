import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/tarteel_log.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../quran/hifz_screen.dart';
import 'tarteel_home_screen.dart';
import 'tarteel_widgets.dart';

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
      appBar: AppBar(title: Text(context.tr('tarteel_review'))),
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
class TarteelMistakesScreen extends StatelessWidget {
  const TarteelMistakesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final log = AppScope.of(context).tarteel;
    final list = log.mistakeList;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tarteel_my_mistakes')),
        actions: [
          if (list.isNotEmpty)
            IconButton(
              key: const Key('tarteel_mistakes_clear'),
              tooltip: context.tr('tarteel_mistakes_clear'),
              icon: const Icon(Icons.delete_sweep_outlined),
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
      body: list.isEmpty
          ? const _Empty(Icons.verified_rounded, 'tarteel_mistakes_empty')
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final m = list[i];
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
                                        fontSize: 20,
                                        color: TarteelColors.red,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            icon: const Icon(Icons.mic_rounded),
                            label: Text(
                              context.tr('tarteel_recite_page', {
                                'p': context.num(page),
                              }),
                            ),
                            onPressed: () =>
                                TarteelHomeScreen.openReader(context, page),
                          ),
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
    final log = AppScope.of(context).tarteel;
    final now = DateTime.now();
    final hours = log.totalSecs / 3600;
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
      appBar: AppBar(title: Text(context.tr('tarteel_stats'))),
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
            ],
          ),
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

/// اسمع وكرر: تختار آيات وقارئ، ويكررها بعدد المرات اللي تريده،
/// وبعدها تسمّعها
class TarteelRepeatScreen extends StatefulWidget {
  const TarteelRepeatScreen({super.key});
  @override
  State<TarteelRepeatScreen> createState() => _TarteelRepeatScreenState();
}

class _TarteelRepeatScreenState extends State<TarteelRepeatScreen> {
  int _surah = 1;
  int _from = 1;
  int _to = 7;
  int _ayahRepeat = 3;
  int _rangeRepeat = 1;

  int get _count => QuranService.surah(_surah).ayahCount;

  Future<void> _pickSurah() async {
    final n = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: 114,
          itemBuilder: (ctx, i) => ListTile(
            title: Text(
              '${ctx.num(i + 1)}. ${ctx.surahName(i + 1, QuranService.surah(i + 1).name)}',
            ),
            onTap: () => Navigator.of(ctx).pop(i + 1),
          ),
        ),
      ),
    );
    if (n == null) return;
    setState(() {
      _surah = n;
      _from = 1;
      _to = _count.clamp(1, 10);
    });
  }

  Widget _stepper(
    String labelKey,
    int value,
    ValueChanged<int> onChanged, {
    required int min,
    required int max,
    String? valueText,
    Key? key,
  }) => Row(
    key: key,
    children: [
      Expanded(
        child: Text(context.tr(labelKey), style: const TextStyle(fontSize: 16)),
      ),
      IconButton(
        icon: const Icon(Icons.remove_circle_outline),
        onPressed: value > min ? () => onChanged(value - 1) : null,
      ),
      SizedBox(
        width: 48,
        child: Text(
          valueText ?? context.num(value),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      IconButton(
        icon: const Icon(Icons.add_circle_outline),
        onPressed: value < max ? () => onChanged(value + 1) : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final reciter = ayahReciterById(s.ayahReciter);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tarteel_listen_repeat'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              key: const Key('repeat_surah'),
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(
                context.surahName(_surah, QuranService.surah(_surah).name),
              ),
              subtitle: Text(context.tr('tarteel_change_surah')),
              trailing: const GoChevron(),
              onTap: _pickSurah,
            ),
          ),
          _stepper(
            'tarteel_from',
            _from,
            (v) => setState(() {
              _from = v;
              if (_to < v) _to = v;
            }),
            min: 1,
            max: _count,
            key: const Key('repeat_from'),
          ),
          _stepper(
            'tarteel_to',
            _to,
            (v) => setState(() => _to = v),
            min: _from,
            max: _count,
            key: const Key('repeat_to'),
          ),
          _stepper(
            'tarteel_ayah_times',
            _ayahRepeat,
            (v) => setState(() => _ayahRepeat = v),
            min: 1,
            max: 20,
          ),
          _stepper(
            'tarteel_range_times',
            _rangeRepeat,
            (v) => setState(() => _rangeRepeat = v),
            min: 0,
            max: 10,
            valueText: _rangeRepeat == 0 ? '∞' : null,
          ),
          const SizedBox(height: 6),
          Text(
            context.tr('tarteel_reciter_is', {'n': reciter.name(s.language)}),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSoft),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('repeat_play'),
            style: FilledButton.styleFrom(
              backgroundColor: TarteelColors.green,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(context.tr('tarteel_play')),
            onPressed: () async {
              try {
                await PlayerService.playAyahs(
                  reciter,
                  _surah,
                  _from,
                  _to,
                  ayahRepeat: _ayahRepeat,
                  rangeRepeat: _rangeRepeat,
                  saveData: s.ayahSaveData,
                );
              } catch (_) {
                if (context.mounted) {
                  showSnack(context, context.tr('net_error'));
                }
              }
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('repeat_recite'),
            icon: const Icon(Icons.mic_rounded),
            label: Text(context.tr('tarteel_recite_now')),
            onPressed: () async {
              await PlayerService.stop().catchError((_) {});
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => HifzScreen(surah: _surah)),
              );
            },
          ),
        ],
      ),
    );
  }
}
