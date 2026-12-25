import 'package:material_ui/material_ui.dart';

import '../../config/media_config.dart';
import '../../data/ayah_reciters.dart';
import '../../services/media_api.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../config/library_config.dart';
import '../settings_screen.dart' show pickOption, pickEdition;
import 'ayah_card_screen.dart';
import '../../widgets/common.dart';
import '../../l10n/strings.dart';
import '../../services/quran_text_api.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../services/tajweed.dart';
import 'tajweed_screen.dart' show showTajweedRuleSheet;

/// نافذة الآية: النص، التفسير الميسّر، ترجمة المعاني، مشاركة ونسخ
class VerseSheet extends StatefulWidget {
  const VerseSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.text,
    required this.reference,
    required this.onShare,
    required this.onCopy,
  });
  final int surah;
  final int ayah;
  final String text;
  final String reference;
  final Future<void> Function(BuildContext btnCtx) onShare;
  final Future<void> Function() onCopy;

  @override
  State<VerseSheet> createState() => _VerseSheetState();
}

enum _Tab { verse, tafsir, translation }

class _VerseSheetState extends State<VerseSheet> {
  _Tab _tab = _Tab.verse;

  /// أول ما تنفتح (بالضغطة المطوّلة): كل المساعدات ظاهرة سوه. التفسير
  /// والترجمة يفتحون نفس النافذة كاملة بمكانها (بدون نافذة ثانية مكررة).
  bool _full = false;

  @override
  void initState() {
    super.initState();
    // قائمة ترجمات المختصر (من QuranEnc نفسه): أول مرة تنجاب
    if (QuranTextApi.qencInfo.isEmpty) {
      QuranTextApi.loadQencList().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _listen() async {
    final s = AppScope.read(context);
    final nav = Navigator.of(context);
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        widget.surah,
        widget.ayah,
        widget.ayah,
        saveData: s.ayahSaveData,
      );
      nav.pop();
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  /// التكرار: يختار لحد أي آية وكم مرة، ويشغّل
  Future<void> _repeat() async {
    final r = await showModalBottomSheet<(int, int, int)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _RangeSheet(surah: widget.surah, from: widget.ayah),
    );
    if (r == null || !mounted) return;
    final s = AppScope.read(context);
    final nav = Navigator.of(context);
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        widget.surah,
        widget.ayah,
        r.$1,
        ayahRepeat: r.$2,
        rangeRepeat: r.$3,
        saveData: s.ayahSaveData,
      );
      nav.pop();
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  /// شرح الأحكام: أحكام التجويد اللي بهاي الآية، وكل حكم يفتح شرحه
  /// (نفس شروحات التطبيق، والتلوين من نسخة المصحف الملوّن)
  void _rules() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => AyahRulesSheet(surah: widget.surah, ayah: widget.ayah),
    );
  }

  Widget _quick(BuildContext context) {
    final s = AppScope.of(context);
    ButtonStyle big() =>
        FilledButton.styleFrom(minimumSize: const Size.fromHeight(56));
    ButtonStyle small() =>
        FilledButton.styleFrom(minimumSize: const Size.fromHeight(52));
    const bigText = TextStyle(fontSize: 19, fontWeight: FontWeight.w700);
    const smallText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    final rec = ayahReciterById(s.ayahReciter);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          key: const ValueKey('verse_quick'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.reference,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            // تلاوة شغالة: الإيقاف هنا نفسه
            ValueListenableBuilder<NowPlaying?>(
              valueListenable: PlayerService.now,
              builder: (context, np, _) => np == null || np.isLive
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: FilledButton.icon(
                        key: const ValueKey('sheet_stop_audio'),
                        style: big(),
                        onPressed: PlayerService.stop,
                        icon: const Icon(Icons.stop_rounded, size: 30),
                        label: Text(context.tr('player_stop'), style: bigText),
                      ),
                    ),
            ),
            FilledButton.icon(
              key: const ValueKey('verse_quick_listen'),
              style: big(),
              onPressed: _listen,
              icon: const Icon(Icons.play_arrow_rounded, size: 30),
              label: Text(context.tr('ayah_listen'), style: bigText),
            ),
            // اسم القارئ تحت الزر: دوسة تغيّره، والاختيار ينحفظ
            TextButton.icon(
              key: const ValueKey('verse_reciter_line'),
              onPressed: () => pickAyahReciter(context),
              icon: const Icon(Icons.record_voice_over, size: 18),
              label: Text(
                '${rec.name(s.language)} • ${context.tr('change')}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
            ),
            const SizedBox(height: 4),
            FilledButton.tonalIcon(
              key: const ValueKey('verse_quick_tafsir'),
              style: big(),
              onPressed: () => setState(() {
                _full = true;
                _tab = _Tab.tafsir;
              }),
              icon: const Icon(Icons.menu_book_rounded, size: 28),
              label: Text(context.tr('tafsir_tab'), style: bigText),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              key: const ValueKey('verse_quick_rules'),
              style: big(),
              onPressed: _rules,
              icon: const Icon(Icons.palette_outlined, size: 28),
              label: Text(context.tr('ayah_rules'), style: bigText),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 56,
              child: _StopMarkButton(surah: widget.surah, ayah: widget.ayah),
            ),
            const SizedBox(height: 10),
            // الباقي ظاهر هنا نفسه (بدون «المزيد»)
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    key: const ValueKey('verse_quick_translation'),
                    style: small(),
                    onPressed: () => setState(() {
                      _full = true;
                      _tab = _Tab.translation;
                    }),
                    child: Text(
                      context.tr('translation_tab'),
                      style: smallText,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonal(
                    key: const ValueKey('verse_quick_repeat'),
                    style: small(),
                    onPressed: _repeat,
                    child: Text(context.tr('ayah_repeat'), style: smallText),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (btnCtx) => FilledButton.tonalIcon(
                      key: const ValueKey('verse_quick_share'),
                      style: small(),
                      onPressed: () => widget.onShare(btnCtx),
                      icon: const Icon(Icons.share),
                      label: Text(context.tr('share_verse'), style: smallText),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 52,
                  width: 64,
                  child: _FavAyahButton(surah: widget.surah, ayah: widget.ayah),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_full) return _quick(context);
    final s = AppScope.of(context);
    final maxH = MediaQuery.of(context).size.height * 0.45;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.reference,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _StopMarkButton(
                    surah: widget.surah,
                    ayah: widget.ayah,
                  ),
                ),
                const SizedBox(width: 8),
                _FavAyahButton(surah: widget.surah, ayah: widget.ayah),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<_Tab>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: _Tab.verse,
                  label: Text(context.tr('verse_tab')),
                ),
                ButtonSegment(
                  value: _Tab.tafsir,
                  label: Text(context.tr('tafsir_tab')),
                ),
                ButtonSegment(
                  value: _Tab.translation,
                  label: Text(context.tr('translation_tab')),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (v) => setState(() => _tab = v.first),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxH),
              child: SingleChildScrollView(
                child: switch (_tab) {
                  _Tab.verse => Text(
                    // نفس كتابة الصفحة (العثماني إذا الخط مصحف المدينة)
                    AppTheme.qt(
                      QuranService.display(
                        widget.surah,
                        widget.ayah,
                        stripBasmala: true,
                      ),
                    ),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontSize: 24,
                      height: 2,
                    ),
                  ),
                  _Tab.tafsir => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // تفسير السورة بالصوت، والتشغيل والإيقاف بنفس الزر
                      AudioTafsirButton(surah: widget.surah),
                      const SizedBox(height: 8),
                      _EditionText(
                        key: ValueKey('t${s.tafsirId}'),
                        editions: [
                          // المختصر أول شي، وترجمته بلغة التطبيق إذا موجودة
                          LibraryConfig.mukhtasar,
                          ...QuranTextApi.mukhtasarTranslations(s.language),
                          ...MediaConfig.tafsirs,
                          ...LibraryConfig.tafsirs.skip(1).take(3),
                        ],
                        type: 'tafsir',
                        selected: s.tafsirId,
                        onSelect: s.setTafsirId,
                        surah: widget.surah,
                        ayah: widget.ayah,
                      ),
                    ],
                  ),
                  _Tab.translation => _EditionText(
                    key: ValueKey('r${s.translationId}'),
                    editions: MediaConfig.translations,
                    type: 'translation',
                    selected: s.translationId,
                    onSelect: s.setTranslationId,
                    surah: widget.surah,
                    ayah: widget.ayah,
                  ),
                },
              ),
            ),
            const SizedBox(height: 10),
            _ListenRow(surah: widget.surah, ayah: widget.ayah),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (btnCtx) => FilledButton.icon(
                      onPressed: () => widget.onShare(btnCtx),
                      icon: const Icon(Icons.share),
                      label: Text(context.tr('share_verse')),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onCopy,
                    icon: const Icon(Icons.copy),
                    label: Text(context.tr('copy_verse')),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  tooltip: context.tr('ayah_card'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AyahCardScreen(
                        text: QuranService.display(
                          widget.surah,
                          widget.ayah,
                          stripBasmala: true,
                        ),
                        reference: widget.reference,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.image_outlined),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// نص التفسير أو الترجمة، مع اختيار النسخة. ينجاب من النت أول مرة ويتخزن.
class _EditionText extends StatefulWidget {
  const _EditionText({
    super.key,
    required this.editions,
    required this.type,
    required this.selected,
    required this.onSelect,
    required this.surah,
    required this.ayah,
  });
  final List<TextEdition> editions;
  final String type;
  final String selected;
  final Future<void> Function(String) onSelect;
  final int surah;
  final int ayah;
  @override
  State<_EditionText> createState() => _EditionTextState();
}

class _EditionTextState extends State<_EditionText> {
  late Future<String> _future;

  /// القائمة القصيرة + المختار لو مو بيها (اختاره من الإعدادات أو من «المزيد»)
  List<TextEdition> get _chips => [
    ...widget.editions,
    if (!widget.editions.any((e) => e.id == widget.selected))
      QuranTextApi.edition(widget.selected),
  ];

  TextEdition get _edition => _chips.firstWhere(
    (e) => e.id == widget.selected,
    orElse: () => widget.editions.first,
  );

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = QuranTextApi.ayah(_edition.id, widget.surah, widget.ayah);
  }

  @override
  Widget build(BuildContext context) {
    final e = _edition;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final x in _chips)
              ChoiceChip(
                label: Text(context.isAr ? x.nameAr : x.nameEn),
                selected: x.id == e.id,
                onSelected: (_) => widget.onSelect(x.id),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: Text(context.tr('more_editions')),
              onPressed: () async {
                final id = await pickEdition(context, widget.type, e.id);
                if (id != null) await widget.onSelect(id);
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        FutureBuilder<String>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError || (snap.data ?? '').isEmpty) {
              return Column(
                children: [
                  Text(
                    context.tr('text_needs_net'),
                    textAlign: TextAlign.center,
                  ),
                  TextButton.icon(
                    onPressed: () => setState(_load),
                    icon: const Icon(Icons.refresh),
                    label: Text(context.tr('retry')),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  snap.data!,
                  textDirection: e.isRtl
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  textAlign: e.isRtl ? TextAlign.right : TextAlign.left,
                  style: const TextStyle(fontSize: 19, height: 1.7),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('edition_credit', {
                    'name': QuranTextApi.credit(e),
                  }),
                  style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// أزرار الاستماع: الآية وحدها، من هنا لآخر السورة، أو مقطع ويا تكرار للحفظ
class _ListenRow extends StatelessWidget {
  const _ListenRow({required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  Future<void> _play(
    BuildContext context,
    int from,
    int to, {
    int ayahRepeat = 1,
    int rangeRepeat = 1,
  }) async {
    final s = AppScope.read(context);
    final nav = Navigator.of(context);
    try {
      await PlayerService.playAyahs(
        ayahReciterById(s.ayahReciter),
        surah,
        from,
        to,
        ayahRepeat: ayahRepeat,
        rangeRepeat: rangeRepeat,
        saveData: s.ayahSaveData,
      );
      nav.pop();
    } catch (_) {
      if (context.mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rec = ayahReciterById(s.ayahReciter);
    final last = QuranService.surah(surah).verses.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // إذا اكو تلاوة شغالة: زر إيقاف واضح فوك أزرار الاستماع
        ValueListenableBuilder<NowPlaying?>(
          valueListenable: PlayerService.now,
          builder: (context, np, _) => np == null || np.isLive
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton.icon(
                    key: const ValueKey('sheet_stop_audio'),
                    onPressed: PlayerService.stop,
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(context.tr('player_stop')),
                  ),
                ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => _play(context, ayah, ayah),
              icon: const Icon(Icons.play_arrow),
              label: Text(context.tr('ayah_listen')),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _play(context, ayah, last),
              icon: const Icon(Icons.playlist_play),
              label: Text(context.tr('ayah_from_here')),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                final r = await showModalBottomSheet<(int, int, int)>(
                  context: context,
                  showDragHandle: true,
                  isScrollControlled: true,
                  builder: (_) => _RangeSheet(surah: surah, from: ayah),
                );
                if (r != null && context.mounted) {
                  await _play(
                    context,
                    ayah,
                    r.$1,
                    ayahRepeat: r.$2,
                    rangeRepeat: r.$3,
                  );
                }
              },
              icon: const Icon(Icons.repeat),
              label: Text(context.tr('ayah_range')),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: () => pickAyahReciter(context),
          icon: const Icon(Icons.record_voice_over, size: 18),
          label: Text(
            '${context.tr('ayah_reciter')}: ${rec.name(s.language)}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// اختيار القارئ للتلاوة آية بآية، ويا خيار توفير النت
Future<void> pickAyahReciter(BuildContext context) async {
  final s = AppScope.read(context);
  final i = await pickOption(context, context.tr('ayah_reciter'), [
    for (final r in kAyahReciters)
      '${r.name(s.language)} • ${r.country(s.language)}',
  ], kAyahReciters.indexWhere((r) => r.id == s.ayahReciter));
  if (i != null) await s.setAyahReciter(kAyahReciters[i].id);
}

/// نافذة المقطع: لحد أي آية، وكم مرة تتكرر كل آية، وكم مرة يتكرر المقطع
class _RangeSheet extends StatefulWidget {
  const _RangeSheet({required this.surah, required this.from});
  final int surah;
  final int from;
  @override
  State<_RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<_RangeSheet> {
  late int _to;
  int _ayahRepeat = 1;
  int _rangeRepeat = 1;

  @override
  void initState() {
    super.initState();
    final last = QuranService.surah(widget.surah).verses.length;
    _to = (widget.from + 4).clamp(widget.from, last);
  }

  Widget _chips(List<int> values, int selected, ValueChanged<int> on) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      for (final v in values)
        ChoiceChip(
          label: Text(v == 0 ? context.tr('repeat_forever') : context.num(v)),
          selected: v == selected,
          onSelected: (_) => setState(() => on(v)),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final last = QuranService.surah(widget.surah).verses.length;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('ayah_range_title', {
                'from': context.num(widget.from),
                'to': context.num(_to),
              }),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            if (last > widget.from)
              Slider(
                value: _to.toDouble(),
                min: widget.from.toDouble(),
                max: last.toDouble(),
                divisions: last - widget.from,
                label: context.num(_to),
                onChanged: (v) => setState(() => _to = v.round()),
              ),
            const SizedBox(height: 6),
            Text(context.tr('repeat_each_ayah')),
            _chips(
              const [1, 2, 3, 5, 7, 10],
              _ayahRepeat,
              (v) => _ayahRepeat = v,
            ),
            const SizedBox(height: 10),
            Text(context.tr('repeat_range')),
            _chips(
              const [1, 2, 3, 5, 10, 0],
              _rangeRepeat,
              (v) => _rangeRepeat = v,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.pop(context, (_to, _ayahRepeat, _rangeRepeat)),
              icon: const Icon(Icons.play_arrow),
              label: Text(context.tr('play')),
            ),
            const SizedBox(height: 6),
            SourceNote(textKey: 'source_ayah_audio'),
          ],
        ),
      ),
    );
  }
}

/// "خليها علامة توقف": يحفظ الآية حتى يرجعلها من الرئيسية أو قائمة السور
class _StopMarkButton extends StatelessWidget {
  const _StopMarkButton({required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final here = s.isStopMark(surah, ayah);
    final messenger = ScaffoldMessenger.of(context);
    return FilledButton.tonalIcon(
      onPressed: () async {
        final msg = here
            ? context.tr('stop_mark_removed')
            : context.tr('stop_mark_set', {'n': context.num(ayah)});
        if (here) {
          await s.clearStopMark();
        } else {
          await s.setStopMark(surah, ayah);
        }
        if (context.mounted) Navigator.pop(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      },
      icon: Icon(here ? Icons.bookmark_remove : Icons.bookmark_add),
      label: Text(context.tr(here ? 'stop_mark_remove' : 'stop_mark_make')),
    );
  }
}

/// المفضلة: يحفظ الآية لوحدها حتى يرجعلها من «العلامات والمفضلة»
class _FavAyahButton extends StatelessWidget {
  const _FavAyahButton({required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final fav = s.isFavAyah(surah, ayah);
    return IconButton.filledTonal(
      key: const ValueKey('fav_ayah_btn'),
      tooltip: context.tr(fav ? 'fav_ayah_remove' : 'fav_ayah_add'),
      icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
      color: fav ? const Color(0xFFC0546A) : null,
      onPressed: () async {
        final added = context.tr('fav_ayah_added');
        final removed = context.tr('fav_ayah_removed');
        final now = await s.toggleFavAyah(
          surah,
          ayah,
          page: QuranService.pageOf(surah, ayah),
        );
        if (context.mounted) showSnack(context, now ? added : removed);
      },
    );
  }
}

/// أحكام التجويد اللي بآية وحدة: كل حكم بلونه، ودوسة تفتح شرحه ومثاله من
/// نفس الآية
class AyahRulesSheet extends StatefulWidget {
  const AyahRulesSheet({super.key, required this.surah, required this.ayah});
  final int surah;
  final int ayah;
  @override
  State<AyahRulesSheet> createState() => _AyahRulesSheetState();
}

class _AyahRulesSheetState extends State<AyahRulesSheet> {
  late Future<List<TajweedRule>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<TajweedRule>> _load() async {
    final list = await QuranTextApi.surah(Tajweed.edition, widget.surah);
    if (widget.ayah - 1 >= list.length) return const [];
    var pieces = Tajweed.parse(list[widget.ayah - 1]);
    if (widget.ayah == 1 &&
        widget.surah != 1 &&
        Tajweed.startsWithBasmala(pieces)) {
      pieces = Tajweed.stripBasmala(pieces);
    }
    final seen = <String>{};
    return [
      for (final p in pieces)
        if (p.rule != null && seen.add(p.rule!.code)) p.rule!,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('ayah_rules'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<TajweedRule>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Column(
                    children: [
                      Text(
                        context.tr('text_needs_net'),
                        textAlign: TextAlign.center,
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _future = _load()),
                        icon: const Icon(Icons.refresh),
                        label: Text(context.tr('retry')),
                      ),
                    ],
                  );
                }
                final rules = snap.data ?? const [];
                if (rules.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      context.tr('ayah_rules_none'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final r in rules)
                      Card(
                        child: ListTile(
                          key: ValueKey('ayah_rule_${r.code}'),
                          minTileHeight: 56,
                          leading: CircleAvatar(
                            radius: 12,
                            backgroundColor: r.shown,
                          ),
                          title: Text(
                            r.name(s.language),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: const GoChevron(),
                          onTap: () => showTajweedRuleSheet(
                            context,
                            r,
                            at: (widget.surah, widget.ayah),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// «اسمع تفسير السورة»: تفسير صوتي من mp3quran.net. نفس الزر يشغّل ويوكّف
/// «اسمع تفسير السورة» بالصوت. [compact]: للشريط الفوك وقت الاستماع
/// (أحمد ٢٥ ك١: ضغطة وحدة تشغّل تفسير السورة اللي ديقرأها القارئ هسه).
class AudioTafsirButton extends StatefulWidget {
  const AudioTafsirButton({
    super.key,
    required this.surah,
    this.compact = false,
  });
  final int surah;
  final bool compact;
  @override
  State<AudioTafsirButton> createState() => AudioTafsirButtonState();
}

class AudioTafsirButtonState extends State<AudioTafsirButton> {
  bool _busy = false;
  String? _url;

  Future<void> _tap() async {
    final mine = _url != null && PlayerService.playingUrl.value == _url;
    if (mine) {
      // «وقّف»: التفسير يوكّف والتلاوة ترجع من نفس الآية
      await PlayerService.endTafsir();
      return;
    }
    setState(() => _busy = true);
    (String, String)? t;
    try {
      t = await MediaApi.audioTafsirFor(widget.surah);
    } catch (_) {
      t = null;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (t == null) {
      showSnack(context, context.tr('audio_tafsir_none'));
      return;
    }
    _url = t.$1;
    final name = context.surahName(
      widget.surah,
      QuranService.surah(widget.surah).name,
    );
    try {
      await PlayerService.playTafsir(
        t.$1,
        context.tr('audio_tafsir_title', {'s': name}),
        subtitle: t.$2,
      );
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: PlayerService.playingUrl,
    builder: (context, playing, _) {
      final on = _url != null && playing == _url;
      if (widget.compact) {
        return TextButton.icon(
          key: const ValueKey('audio_tafsir_bar'),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: _busy ? null : _tap,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(on ? Icons.stop_rounded : Icons.headphones_rounded),
          label: Text(
            context.tr(on ? 'audio_tafsir_stop_short' : 'audio_tafsir_short'),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        );
      }
      return OutlinedButton.icon(
        key: const ValueKey('audio_tafsir'),
        onPressed: _busy ? null : _tap,
        icon: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(on ? Icons.stop_rounded : Icons.headphones_rounded),
        label: Text(
          context.tr(on ? 'audio_tafsir_stop' : 'audio_tafsir_play'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      );
    },
  );
}
