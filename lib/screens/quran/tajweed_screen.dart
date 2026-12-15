import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/quran_text_api.dart';
import '../../services/settings_service.dart';
import '../../services/tajweed.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// أحكام التجويد: كل حكم بلونه وشرح مبسّط ومثال ملوّن تقدر تسمعه
class TajweedScreen extends StatelessWidget {
  const TajweedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('tajweed_lessons'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            context.tr('tajweed_intro'),
            style: const TextStyle(height: 1.6),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(context.tr('tajweed_colors')),
            subtitle: Text(context.tr('tajweed_colors_hint')),
            value: s.tajweedColors,
            onChanged: s.setTajweedColors,
          ),
          const SizedBox(height: 8),
          for (final r in kTajweedRules) _RuleCard(rule: r),
          const SizedBox(height: 8),
          const SourceNote(textKey: 'source_tajweed'),
        ],
      ),
    );
  }
}

class _RuleCard extends StatefulWidget {
  const _RuleCard({required this.rule});
  final TajweedRule rule;
  @override
  State<_RuleCard> createState() => _RuleCardState();
}

class _RuleCardState extends State<_RuleCard> {
  List<TajweedPiece>? _pieces;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final (surah, ayah) = widget.rule.example;
    try {
      final txt = await QuranTextApi.ayah(Tajweed.edition, surah, ayah);
      var p = Tajweed.parse(txt);
      if (ayah == 1 && surah != 1 && Tajweed.startsWithBasmala(p)) {
        p = Tajweed.stripBasmala(p);
      }
      if (mounted) setState(() => _pieces = p);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _play() async {
    final s = AppScope.read(context);
    final (surah, ayah) = widget.rule.example;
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
    final (surah, ayah) = r.example;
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
                          text: p.text,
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
                  style: const TextStyle(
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
              '${context.surahName(surah, QuranService.surah(surah).name)} • ${context.num(ayah)}',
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
