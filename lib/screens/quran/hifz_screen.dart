import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../settings_screen.dart' show pickOption;

/// يقسّم الآية لكلمات. علامات الوقف والرموز الصغيرة تلتصق بالكلمة اللي قبلها
/// حتى ما تنحسب كلمة لوحدها.
List<String> hifzWords(String verse) {
  final out = <String>[];
  for (final t in verse.split(RegExp(r'\s+'))) {
    if (t.isEmpty) continue;
    final letters = t.replaceAll(RegExp(r'[^\u0621-\u064A\u0671-\u06D3]'), '');
    if (letters.isEmpty && out.isNotEmpty) {
      out[out.length - 1] = '${out.last} $t';
    } else {
      out.add(t);
    }
  }
  return out;
}

/// التسميع: تختار سورة ومقطع، الآية تنخفي، تقرأها من حفظك، تكشفها
/// كلمة كلمة أو كلها، وتأشر نفسك. (التصحيح بالصوت بتحديث جاي.)
class HifzScreen extends StatefulWidget {
  const HifzScreen({super.key, this.surah = 1});
  final int surah;
  @override
  State<HifzScreen> createState() => _HifzScreenState();
}

class _HifzScreenState extends State<HifzScreen> {
  late int _surah = widget.surah.clamp(1, 114);
  int _from = 1;
  late int _to = _defaultTo(_surah);
  bool _playAfter = true;

  // أثناء التسميع
  List<int> _queue = [];
  int _idx = -1; // -1 = شاشة الاختيار، _queue.length = النتيجة
  int _shown = 0;
  final Map<int, bool> _results = {};

  static int _defaultTo(int surah) =>
      QuranService.surah(surah).ayahCount.clamp(1, 10);

  int get _count => QuranService.surah(_surah).ayahCount;

  @override
  void dispose() {
    PlayerService.stop();
    super.dispose();
  }

  List<String> _words(int ayah) =>
      hifzWords(QuranService.display(_surah, ayah, stripBasmala: true));

  void _start(List<int> ayahs) {
    setState(() {
      _queue = ayahs;
      _idx = 0;
      _shown = 0;
      _results.clear();
    });
  }

  Future<void> _play(int ayah) async {
    final s = AppScope.read(context);
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        _surah,
        ayah,
        ayah,
        saveData: s.ayahSaveData,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.tr('net_error'))));
    }
  }

  void _reveal(int n) {
    final total = _words(_queue[_idx]).length;
    final was = _shown;
    setState(() => _shown = (_shown + n).clamp(0, total));
    if (_playAfter && was < total && _shown >= total) _play(_queue[_idx]);
  }

  void _mark(bool ok) {
    setState(() {
      _results[_queue[_idx]] = ok;
      _idx++;
      _shown = 0;
    });
    PlayerService.stop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('hifz_title'))),
      body: SafeArea(
        child: _idx < 0
            ? _setup(context)
            : _idx >= _queue.length
            ? _summary(context)
            : _test(context),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final ayahs = [for (var i = 1; i <= _count; i++) i];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr('hifz_intro'),
          style: TextStyle(fontSize: 16, color: AppColors.textSoft),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            key: const Key('hifz_surah'),
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(context.tr('hifz_surah')),
            subtitle: Text(
              context.surahName(_surah, QuranService.surah(_surah).name),
            ),
            trailing: const Icon(Icons.expand_more),
            onTap: () async {
              final i = await pickOption(context, context.tr('hifz_surah'), [
                for (var n = 1; n <= 114; n++)
                  '${context.num(n)}. ${context.surahName(n, QuranService.surah(n).name)}',
              ], _surah - 1);
              if (i == null) return;
              setState(() {
                _surah = i + 1;
                _from = 1;
                _to = _defaultTo(_surah);
              });
            },
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(context.tr('hifz_from'))),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('hifz_from'),
                      value: _from,
                      items: [
                        for (final a in ayahs)
                          DropdownMenuItem(
                            value: a,
                            child: Text(context.num(a)),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        _from = v!;
                        if (_to < _from) _to = _from;
                      }),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(context.tr('hifz_to'))),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      key: const Key('hifz_to'),
                      value: _to,
                      items: [
                        for (final a in ayahs.where((a) => a >= _from))
                          DropdownMenuItem(
                            value: a,
                            child: Text(context.num(a)),
                          ),
                      ],
                      onChanged: (v) => setState(() => _to = v!),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          child: SwitchListTile(
            key: const Key('hifz_play_after'),
            title: Text(context.tr('hifz_play_after')),
            subtitle: Text(context.tr('hifz_play_after_hint')),
            value: _playAfter,
            onChanged: (v) => setState(() => _playAfter = v),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const Key('hifz_start'),
          icon: const Icon(Icons.play_arrow),
          label: Text(context.tr('hifz_start')),
          onPressed: () => _start([for (var a = _from; a <= _to; a++) a]),
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('hifz_voice_soon'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textSoft),
        ),
      ],
    );
  }

  Widget _test(BuildContext context) {
    final ayah = _queue[_idx];
    final words = _words(ayah);
    final done = _shown >= words.length;
    final style = TextStyle(
      fontFamily: AppTheme.quranFont,
      fontSize: 26,
      height: 1.9,
      color: AppColors.text,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr('hifz_progress', {
            'i': context.num(_idx + 1),
            'n': context.num(_queue.length),
          }),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.textSoft),
        ),
        const SizedBox(height: 4),
        Text(
          '${context.surahName(_surah, QuranService.surah(_surah).name)} • ${context.num(ayah)}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < words.length; i++)
                    i < _shown
                        ? Text(words[i], style: style)
                        : Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              words[i],
                              style: style.copyWith(color: Colors.transparent),
                            ),
                          ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (!done) ...[
          Text(
            context.tr('hifz_recite_now'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('hifz_word'),
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(context.tr('hifz_next_word')),
                  onPressed: () => _reveal(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  key: const Key('hifz_all'),
                  icon: const Icon(Icons.done_all),
                  label: Text(context.tr('hifz_show_ayah')),
                  onPressed: () => _reveal(words.length),
                ),
              ),
            ],
          ),
        ] else ...[
          Text(
            context.tr('hifz_how_did_you_do'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('hifz_ok'),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(context.tr('hifz_ok')),
                  onPressed: () => _mark(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('hifz_wrong'),
                  icon: const Icon(Icons.refresh),
                  label: Text(context.tr('hifz_wrong')),
                  onPressed: () => _mark(false),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        TextButton.icon(
          key: const Key('hifz_listen'),
          icon: const Icon(Icons.volume_up_outlined),
          label: Text(context.tr('hifz_listen')),
          onPressed: () => _play(ayah),
        ),
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final wrong = [
      for (final a in _queue)
        if (_results[a] == false) a,
    ];
    final ok = _queue.length - wrong.length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(
          wrong.isEmpty ? Icons.emoji_events_outlined : Icons.task_alt,
          size: 56,
          color: AppColors.accent,
        ),
        const SizedBox(height: 10),
        Text(
          context.tr('hifz_result', {
            'ok': context.num(ok),
            'n': context.num(_queue.length),
          }),
          key: const Key('hifz_result'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (wrong.isNotEmpty)
          Text(
            context.tr('hifz_review_list', {
              'list': wrong.map(context.num).join('، '),
            }),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textSoft),
          ),
        const SizedBox(height: 18),
        if (wrong.isNotEmpty)
          FilledButton.icon(
            key: const Key('hifz_redo_wrong'),
            icon: const Icon(Icons.replay),
            label: Text(context.tr('hifz_redo_wrong')),
            onPressed: () => _start(wrong),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('hifz_again'),
          icon: const Icon(Icons.tune),
          label: Text(context.tr('hifz_new')),
          onPressed: () => setState(() => _idx = -1),
        ),
      ],
    );
  }
}
