import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../data/tajweed_lessons.dart';
import '../../l10n/strings.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../services/tajweed.dart';
import '../../services/tajweed_match.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../settings_screen.dart';
import '../quran/tajweed_screen.dart' show TajweedRuleCard, WaqfMarksCard;
import 'reciter_screen.dart';

/// قسم «دروس التجويد» بالاستماع (كان «أحكام التجويد»): الدروس بالتفصيل، وكل مثال آية من المصحف
/// تنسمع وحدها وكلمة الحكم ملوّنة، ويّا القرّاء المعلّمين وإذاعات التعليم
/// (أحمد ٢٥ ك١: «اريد قسم الاحكام ادرس الموضوع معمق جدا»).
class TajweedSection extends StatelessWidget {
  const TajweedSection({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    key: const ValueKey('tajweed_section'),
    padding: const EdgeInsets.only(bottom: 24),
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Text(
          context.tr('tj_intro'),
          style: const TextStyle(fontSize: 16, height: 1.6),
        ),
      ),
      const TajweedReciterLine(),
      for (final c in kTajweedLessons) TajweedChapterCard(chapter: c),
      const TajweedColorsCard(),
      const TajweedWaqfCard(),
      const MuallimReciters(),
      const TajweedRadios(),
      const SourceNote(textKey: 'source_tajweed'),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
        child: Text(
          kTajweedLessonsSource,
          style: TextStyle(fontSize: 13, color: AppColors.textSoft),
        ),
      ),
    ],
  );
}

/// قارئ الأمثلة: سطر واحد ودوسة تغيّره
class TajweedReciterLine extends StatelessWidget {
  const TajweedReciterLine({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final r = ayahReciterById(s.tajweedReciter);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextButton.icon(
        key: const ValueKey('tj_reciter'),
        onPressed: () async {
          final i = await pickOption(context, context.tr('tj_reciter'), [
            for (final x in kAyahReciters)
              '${x.name(s.language)} • ${x.country(s.language)}',
          ], kAyahReciters.indexOf(r));
          if (i != null) await s.setTajweedReciter(kAyahReciters[i].id);
        },
        icon: const Icon(Icons.record_voice_over, size: 20),
        label: Text(
          '${context.tr('tj_reciter')}: ${r.name(s.language)} • '
          '${context.tr('change')}',
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }
}

class TajweedChapterCard extends StatelessWidget {
  const TajweedChapterCard({super.key, required this.chapter});
  final TjChapter chapter;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      key: ValueKey('tj_ch_${chapter.id}'),
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Text(
          context.num(kTajweedLessons.indexOf(chapter) + 1),
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      title: Text(
        chapter.title,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(chapter.intro, style: const TextStyle(fontSize: 14)),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      children: [for (final it in chapter.items) TajweedItemView(item: it)],
    ),
  );
}

class TajweedItemView extends StatelessWidget {
  const TajweedItemView({super.key, required this.item});
  final TjItem item;

  Color colorOf(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (item.code == null) return AppColors.primary;
    return kTajweedRules.firstWhere((r) => r.code == item.code).colorOn(dark);
  }

  @override
  Widget build(BuildContext context) {
    final c = colorOf(context);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.06),
        border: Border(right: BorderSide(color: c, width: 4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            item.title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: c,
            ),
          ),
          const SizedBox(height: 6),
          Text(item.body, style: const TextStyle(fontSize: 16, height: 1.7)),
          if (item.letters != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.withValues(alpha: 0.4)),
              ),
              child: Text(
                item.letters!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: c,
                ),
              ),
            ),
          for (final e in item.examples)
            TajweedExampleView(example: e, color: c),
        ],
      ),
    );
  }
}

/// مثال: الآية من نص المصحف بالتطبيق، وكلمة الحكم ملوّنة، وزر يسمعها
class TajweedExampleView extends StatelessWidget {
  const TajweedExampleView({
    super.key,
    required this.example,
    required this.color,
  });
  final TjExample example;
  final Color color;

  /// للآيات الطويلة: كم كلمة قبل وبعد كلمة الحكم
  static const around = 5;

  Future<void> _play(BuildContext context) async {
    final s = AppScope.read(context);
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.tajweedReciter),
        example.surah,
        example.ayah,
        example.ayah,
        saveData: s.ayahSaveData,
      );
    } catch (_) {
      if (context.mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = QuranService.display(
      example.surah,
      example.ayah,
      stripBasmala: true,
    );
    final hits = TajweedMatch.find(text, example.words) ?? const [];
    final tokens = TajweedMatch.tokens(text);
    var from = 0, to = text.length;
    var cutStart = false, cutEnd = false;
    if (hits.isNotEmpty) {
      final first = tokens.indexOf(hits.first);
      final last = tokens.indexOf(hits.last);
      if (first - around > 0) {
        from = tokens[first - around].$1;
        cutStart = true;
      }
      if (last + around < tokens.length - 1) {
        to = tokens[last + around].$2;
        cutEnd = true;
      }
    }
    final base = Theme.of(context).textTheme.bodyLarge?.color;
    final spans = <TextSpan>[if (cutStart) const TextSpan(text: '… ')];
    var at = from;
    for (final (a, b) in hits) {
      if (a > at) spans.add(TextSpan(text: AppTheme.qt(text.substring(at, a))));
      spans.add(
        TextSpan(
          text: AppTheme.qt(text.substring(a, b)),
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
      );
      at = b;
    }
    if (at < to) spans.add(TextSpan(text: AppTheme.qt(text.substring(at, to))));
    if (cutEnd) spans.add(const TextSpan(text: ' …'));
    final ref =
        '${context.surahName(example.surah, QuranService.surah(example.surah).name)}: '
        '${context.num(example.ayah)}';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          IconButton(
            key: ValueKey('tj_play_${example.surah}_${example.ayah}'),
            tooltip: context.tr('ayah_listen'),
            iconSize: 34,
            color: color,
            onPressed: () => _play(context),
            icon: ValueListenableBuilder<(int, int)?>(
              valueListenable: PlayerService.playingAyah,
              builder: (context, p, _) => Icon(
                p == (example.surah, example.ayah)
                    ? Icons.graphic_eq_rounded
                    : Icons.play_circle_fill_rounded,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text.rich(
                    TextSpan(children: spans),
                    style: TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontFamilyFallback: AppTheme.quranFallback,
                      fontSize: 23,
                      height: 1.9,
                      color: base,
                    ),
                  ),
                ),
                Text(
                  [ref, if (example.note != null) example.note!].join(' • '),
                  style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// القرّاء المعلّمون من mp3quran.net (نفس مصدر القرّاء بالتطبيق)
class MuallimReciters extends StatelessWidget {
  const MuallimReciters({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Reciter>>(
    future: MediaApi.reciters().catchError((_) => <Reciter>[]),
    builder: (context, snap) {
      final list = (snap.data ?? const <Reciter>[])
          .where((r) => r.hasType(RecitationType.muallim))
          .toList();
      if (list.isEmpty) return const SizedBox.shrink();
      return Column(
        key: const ValueKey('tj_muallim'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(context.tr('tj_muallim'), icon: Icons.school_rounded),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
            child: Text(
              context.tr('tj_muallim_hint'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
          for (final r in list)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: ListTile(
                key: ValueKey('tj_muallim_${r.id}'),
                leading: Icon(Icons.school_rounded, color: AppColors.primary),
                title: Text(
                  r.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: const GoChevron(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReciterScreen(
                      reciter: r,
                      prefer: RecitationType.muallim,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// إذاعات التعليم والتجويد من قائمة إذاعات mp3quran.net
class TajweedRadios extends StatelessWidget {
  const TajweedRadios({super.key});

  static bool isTeaching(String name) =>
      RegExp('تجويد|تعليم|معلم|تحفيظ').hasMatch(name);

  @override
  Widget build(BuildContext context) => FutureBuilder<List<LiveStation>>(
    future: MediaApi.radios().catchError((_) => <LiveStation>[]),
    builder: (context, snap) {
      final list = (snap.data ?? const <LiveStation>[])
          .where((r) => isTeaching(r.name))
          .toList();
      if (list.isEmpty) return const SizedBox.shrink();
      return Column(
        key: const ValueKey('tj_radios'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(context.tr('tj_radios'), icon: Icons.radio_rounded),
          ValueListenableBuilder<NowPlaying?>(
            valueListenable: PlayerService.now,
            builder: (context, np, _) => Column(
              children: [
                for (final r in list)
                  Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 3,
                    ),
                    child: ListTile(
                      key: ValueKey('tj_radio_${r.id}'),
                      leading: Icon(Icons.radio, color: AppColors.primaryMid),
                      title: Text(r.name),
                      trailing: Icon(
                        np?.isLive == true && np?.title == r.name
                            ? Icons.graphic_eq
                            : Icons.play_circle_fill,
                        color: AppColors.primaryMid,
                        size: 30,
                      ),
                      onTap: () => PlayerService.playLive(r),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// ألوان التجويد بالمصحف: شرح كل لون بمثال. تشغيل الألوان وشكلها يبقى
/// بإعدادات المصحف (أحمد ٢٥ ك١: «قسم القران لاتلعب بتجويد والاحكام»).
class TajweedColorsCard extends StatelessWidget {
  const TajweedColorsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: const ValueKey('tj_ch_colors'),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Icon(Icons.palette_rounded, color: AppColors.primary),
        ),
        title: Text(
          context.tr('tj_colors_title'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          context.tr('tj_colors_sub'),
          style: const TextStyle(fontSize: 14),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          // ▶ ما موجود بالخط، فنرسم أيقونة التشغيل بمكانه
          Text.rich(
            TextSpan(
              children: [
                for (final (i, part)
                    in context.tr('tajweed_intro').split('▶').indexed) ...[
                  if (i > 0)
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Icon(Icons.play_circle_outline, size: 20),
                    ),
                  TextSpan(text: part),
                ],
              ],
            ),
            style: const TextStyle(height: 1.6),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('tj_colors_switch_hint'),
            style: TextStyle(fontSize: 13, color: AppColors.textSoft),
          ),
          const SizedBox(height: 10),
          for (final r in kTajweedRules) TajweedRuleCard(rule: r),
        ],
      ),
    );
  }
}

/// علامات الوقف بالمصحف: كل علامة ومعناها
class TajweedWaqfCard extends StatelessWidget {
  const TajweedWaqfCard({super.key});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      key: const ValueKey('tj_ch_waqf_marks'),
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Icon(Icons.pause_circle_outline, color: AppColors.primary),
      ),
      title: Text(
        context.tr('tajweed_tab_waqf'),
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        context.tr('waqf_intro'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      children: const [WaqfMarksCard()],
    ),
  );
}
