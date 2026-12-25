import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../data/waqf_marks.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/quran_text_api.dart';
import '../../services/settings_service.dart';
import '../../services/tajweed.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// أحكام التجويد: ثلاث تبويبات (الكل، الأحكام، علامات الوقف).
/// كل حكم بلونه وشرح مبسّط ومثال ملوّن تقدر تسمعه، وكل علامة وقف بمعناها.
class TajweedScreen extends StatelessWidget {
  const TajweedScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final intro = [
      Text(context.tr('tajweed_intro'), style: const TextStyle(height: 1.6)),
      const SizedBox(height: 8),
    ];
    Widget heading(String k) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(
        context.tr(k),
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
    final rules = [for (final r in kTajweedRules) TajweedRuleCard(rule: r)];
    const source = [SizedBox(height: 8), SourceNote(textKey: 'source_tajweed')];
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab.clamp(0, 2),
      child: Scaffold(
        bottomNavigationBar: const PlayerBar(),
        appBar: JAppBar(
          title: Text(context.tr('tajweed_lessons')),
          bottom: TabBar(
            tabs: [
              Tab(text: context.tr('tajweed_tab_all')),
              Tab(text: context.tr('tajweed_tab_rules')),
              Tab(text: context.tr('tajweed_tab_waqf')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ...intro,
                heading('tajweed_tab_rules'),
                ...rules,
                heading('tajweed_tab_waqf'),
                const WaqfMarksCard(),
                ...source,
              ],
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [...intro, ...rules, ...source],
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  context.tr('waqf_intro'),
                  style: const TextStyle(height: 1.6),
                ),
                const SizedBox(height: 10),
                const WaqfMarksCard(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// علامات الوقف: كل علامة تنفتح وتبين معناها
class WaqfMarksCard extends StatelessWidget {
  const WaqfMarksCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ar = context.isAr;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final m in kWaqfMarks)
            ExpansionTile(
              leading: SizedBox(
                width: 44,
                child: Center(
                  child: m.mark == '∴'
                      ? _ThreeDots(color: AppColors.accent)
                      : Text(
                          m.mark,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: AppTheme.quranFont,
                            fontSize: 24,
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              title: Text(
                ar ? m.nameAr : m.nameEn,
                style: const TextStyle(fontSize: 18),
              ),
              childrenPadding: const EdgeInsetsDirectional.fromSTEB(
                72,
                0,
                16,
                14,
              ),
              expandedAlignment: AlignmentDirectional.centerStart,
              children: [
                Text(
                  ar ? m.descAr : m.descEn,
                  style: const TextStyle(height: 1.6, fontSize: 16),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// نافذة صغيرة تطلع من تضغط حرف ملوّن بالمصحف: اسم الحكم وشرحه ومثال تسمعه
Future<void> showTajweedRuleSheet(
  BuildContext context,
  TajweedRule rule, {
  VoidCallback? onVerse,
  (int, int)? at,
}) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TajweedRuleCard(rule: rule, at: at),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                if (onVerse != null)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onVerse();
                    },
                    icon: const Icon(Icons.more_horiz),
                    label: Text(ctx.tr('tajweed_verse_options')),
                  ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TajweedScreen()),
                    );
                  },
                  icon: const Icon(Icons.school_outlined),
                  label: Text(ctx.tr('tajweed_show_all')),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class TajweedRuleCard extends StatefulWidget {
  const TajweedRuleCard({super.key, required this.rule, this.at});
  final TajweedRule rule;

  /// الآية اللي ضغطها (سورة، آية): تنعرض وتنسمع هي بدل مثال الحكم
  final (int, int)? at;
  @override
  State<TajweedRuleCard> createState() => _TajweedRuleCardState();
}

class _TajweedRuleCardState extends State<TajweedRuleCard> {
  List<TajweedPiece>? _pieces;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (surah, ayah) = widget.at ?? widget.rule.example;
    try {
      final txt = await QuranTextApi.ayah(Tajweed.edition, surah, ayah);
      var p = Tajweed.parse(txt);
      if (ayah == 1 && surah != 1 && Tajweed.startsWithBasmala(p)) {
        p = Tajweed.stripBasmala(p);
      }
      p = Tajweed.forDisplay(p, surah, ayah);
      // ما نعرض علامة منفصلة (دائرة منقطة) أبد
      if (Tajweed.hasOrphanMark(p)) p = [TajweedPiece(Tajweed.plain(p), null)];
      if (mounted) setState(() => _pieces = p);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _play() async {
    final s = AppScope.read(context);
    final (surah, ayah) = widget.at ?? widget.rule.example;
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        surah,
        ayah,
        ayah,
        saveData: s.ayahSaveData,
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rule;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (surah, ayah) = widget.at ?? r.example;
    final base = Theme.of(context).textTheme.bodyLarge?.color;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 9, backgroundColor: r.colorOn(dark)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    r.name(context.lang),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.tr('ayah_listen'),
                  icon: const Icon(Icons.play_circle_outline),
                  onPressed: _play,
                ),
              ],
            ),
            Text(r.desc(context.lang), style: const TextStyle(height: 1.5)),
            const SizedBox(height: 10),
            if (_pieces != null)
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text.rich(
                  TextSpan(
                    children: [
                      for (final p in _pieces!)
                        TextSpan(
                          text: AppTheme.qt(p.text),
                          style: TextStyle(
                            color: p.rule == null
                                ? base
                                : p.rule!.code == r.code
                                ? r.colorOn(dark)
                                : base?.withValues(alpha: 0.55),
                            fontWeight: p.rule?.code == r.code
                                ? FontWeight.bold
                                : null,
                          ),
                        ),
                    ],
                  ),
                  style: TextStyle(
                    fontFamily: AppTheme.quranFont,
                    fontSize: 24,
                    height: 1.9,
                  ),
                ),
              )
            else if (_failed)
              Text(
                context.tr('tajweed_need_net'),
                style: const TextStyle(fontSize: 13),
              )
            else
              const LinearProgressIndicator(),
            const SizedBox(height: 4),
            Text(
              '${context.surahName(surah, QuranService.surah(surah).name)}: ${context.num(ayah)}',
              style: TextStyle(
                fontSize: 12,
                color: base?.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws the "embracing pause" mark (three dots, one on top) so it never
/// shows as an empty box in fonts that lack the ∴ glyph.
class _ThreeDots extends StatelessWidget {
  const _ThreeDots({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot(),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [dot(), const SizedBox(width: 6), dot()],
        ),
      ],
    );
  }
}
