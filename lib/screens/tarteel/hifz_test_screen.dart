import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/surah_search_picker.dart';

/// «اختبار الحفظ» بـ«صحّح ترتيلي» (أحمد ٣١ ك١: «وين هاي بترتيل صح»،
/// «اعتمدها»): يختار سورة وصعوبة، وتختفي كلمات من الشاشة، ويضغط على
/// المخفية حتى تبين. نص القرآن نفسه ما يتغيّر: الكلمة بس تتغطّى.
class HifzTestScreen extends StatefulWidget {
  const HifzTestScreen({super.key, this.surah = 112, this.seed});
  final int surah;

  /// للاختبار والمعاينة: نفس الكلمات المخفية كل مرة
  final int? seed;

  @override
  State<HifzTestScreen> createState() => _HifzTestScreenState();
}

/// كلمة من الآية، وهل تنخفي (العلامات وحدها ما تنخفي)
class HifzWord {
  const HifzWord(this.text, this.ayah, this.hideable);
  final String text;
  final int ayah;
  final bool hideable;
}

/// كلمات الآيات [from]..[to] بنص الجودي نفسه، مقسومة على الفراغات
List<HifzWord> hifzWords(int surah, int from, int to) {
  final letter = RegExp('[\u0621-\u064A\u0671-\u06D3]');
  return [
    for (var a = from; a <= to; a++)
      for (final w in QuranService.verse(
        surah,
        a,
        stripBasmala: true,
      ).split(' ').where((w) => w.isNotEmpty))
        HifzWord(w, a, letter.hasMatch(w)),
  ];
}

/// نسبة الكلمات المخفية لكل صعوبة
const List<double> kHifzLevels = [0.2, 0.4, 0.6];

class _HifzTestScreenState extends State<HifzTestScreen> {
  static const int _perPage = 10;
  late int _surah = widget.surah;
  int _from = 1;
  int _level = 1;
  late Random _rng = Random(widget.seed);
  List<HifzWord> _words = const [];
  Set<int> _hidden = {};
  final Set<int> _shown = {};

  int get _count => QuranService.surah(_surah).verses.length;
  int get _to => min(_from + _perPage - 1, _count);

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _words = hifzWords(_surah, _from, _to);
    _shuffle();
  }

  void _shuffle() {
    final idx = [
      for (var i = 0; i < _words.length; i++)
        if (_words[i].hideable) i,
    ]..shuffle(_rng);
    final n = max(1, (idx.length * kHifzLevels[_level]).round());
    _hidden = idx.take(min(n, idx.length)).toSet();
    _shown.clear();
  }

  Future<void> _pickSurah() async {
    final n = await showSurahSearchPicker(context);
    if (n == null || !mounted) return;
    setState(() {
      _surah = n;
      _from = 1;
      _rng = Random(widget.seed);
      _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = context.surahName(_surah, QuranService.surah(_surah).name);
    final hidden = _hidden.length;
    final open = _shown.length;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('hifz_test'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
              child: Column(
                children: [
                  TextButton.icon(
                    key: const ValueKey('hifz_surah'),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: _pickSurah,
                  ),
                  Wrap(
                    spacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (var i = 0; i < kHifzLevels.length; i++)
                        ChoiceChip(
                          key: ValueKey('hifz_level_$i'),
                          label: Text(
                            context.tr(
                              ['hifz_easy', 'hifz_medium', 'hifz_hard'][i],
                            ),
                          ),
                          selected: _level == i,
                          onSelected: (_) => setState(() {
                            _level = i;
                            _shuffle();
                          }),
                        ),
                    ],
                  ),
                  if (_count > _perPage)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          key: const ValueKey('hifz_prev'),
                          tooltip: context.tr('player_prev'),
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: _from > 1
                              ? () => setState(() {
                                  _from = max(1, _from - _perPage);
                                  _load();
                                })
                              : null,
                        ),
                        Text(
                          context.tr('hifz_range', {
                            'a': context.num(_from),
                            'b': context.num(_to),
                          }),
                          key: const ValueKey('hifz_range'),
                        ),
                        IconButton(
                          key: const ValueKey('hifz_next'),
                          tooltip: context.tr('player_next'),
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: _to < _count
                              ? () => setState(() {
                                  _from += _perPage;
                                  _load();
                                })
                              : null,
                        ),
                      ],
                    ),
                  const Divider(height: 20),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      runSpacing: 6,
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (var i = 0; i < _words.length; i++) ...[
                          _word(i),
                          if (i == _words.length - 1 ||
                              _words[i + 1].ayah != _words[i].ayah)
                            Text(
                              '﴿${Arabic.digits(_words[i].ayah)}﴾',
                              style: TextStyle(
                                fontFamily: AppTheme.quranFont,
                                fontFamilyFallback: AppTheme.quranFallback,
                                fontSize: 18,
                                color: AppColors.primaryMid,
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(Icons.touch_app_rounded, color: AppColors.primary),
              title: Text(context.tr('hifz_hint')),
              subtitle: Text(
                context.tr('hifzt_progress', {
                  'n': context.num(open),
                  't': context.num(hidden),
                }),
                key: const ValueKey('hifz_progress'),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const ValueKey('hifz_shuffle'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => setState(_shuffle),
                  child: Text(
                    context.tr('hifz_shuffle'),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('hifz_reveal_all'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => setState(() => _shown.addAll(_hidden)),
                  child: Text(
                    context.tr('hifz_reveal_all'),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 0),
            child: Text(
              context.tr('hifz_note'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }

  Widget _word(int i) {
    final w = _words[i];
    final style = TextStyle(
      fontFamily: AppTheme.quranFont,
      fontFamilyFallback: AppTheme.quranFallback,
      fontSize: 23,
      height: 1.7,
      color: AppColors.text,
    );
    final text = Text(AppTheme.qt(w.text), style: style);
    if (!_hidden.contains(i)) return text;
    final open = _shown.contains(i);
    return InkWell(
      key: ValueKey('hifz_word_$i'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => setState(() => open ? _shown.remove(i) : _shown.add(i)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: open ? AppColors.accentSoft : AppColors.primarySoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.primaryMid.withValues(alpha: 0.6),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // الكلمة نفسها تحجز مكانها، ومخفية لحد ما يضغط
            Opacity(opacity: open ? 1 : 0, child: text),
            if (!open)
              Icon(
                Icons.visibility_rounded,
                size: 20,
                color: AppColors.primaryMid,
              ),
          ],
        ),
      ),
    );
  }
}
