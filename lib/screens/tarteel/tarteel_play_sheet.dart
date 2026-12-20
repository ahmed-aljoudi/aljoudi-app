import 'package:material_ui/material_ui.dart';

import '../../data/ayah_reciters.dart';
import '../../l10n/strings.dart';
import '../../services/player_service.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'tarteel_recordings_screen.dart';
import 'tarteel_widgets.dart';

/// سرعات التلاوة المتاحة
const List<double> kTarteelSpeeds = [0.5, 0.75, 1, 1.25, 1.5, 1.75];

/// أول وآخر آية بالصفحة
((int, int), (int, int)) tarteelPageRange(int page) {
  final segs = QuranService.page(page.clamp(1, QuranService.totalPages));
  return (
    (segs.first.surah, segs.first.start),
    (segs.last.surah, segs.last.end),
  );
}

/// أول وآخر آية بالجزء (أجزاء مصحف المدينة تبدي بأول الصفحة)
((int, int), (int, int)) tarteelJuzRange(int juz) {
  var first = 0, last = 0;
  for (var p = 1; p <= QuranService.totalPages; p++) {
    if (QuranService.juzOfPage(p) == juz) {
      if (first == 0) first = p;
      last = p;
    }
  }
  if (first == 0) first = last = 1;
  return (tarteelPageRange(first).$1, tarteelPageRange(last).$2);
}

/// «حدد الآيات»: من وين لوين، القارئ، السرعة، وكم مرة تتكرر الآية والمقطع.
/// [page] الصفحة اللي هو بيها، و[surah]:[ayah] الآية اللي يبدي منها.
Future<void> showTarteelPlaySheet(
  BuildContext context, {
  required int page,
  required int surah,
  required int ayah,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.surface,
  builder: (ctx) => SizedBox(
    height: MediaQuery.of(ctx).size.height * 0.92,
    child: TarteelPlayPanel(page: page, surah: surah, ayah: ayah),
  ),
);

class TarteelPlayPanel extends StatefulWidget {
  const TarteelPlayPanel({
    super.key,
    required this.page,
    required this.surah,
    required this.ayah,
    this.asSheet = true,
  });
  final int page;
  final int surah;
  final int ayah;

  /// بالشيت (فوگ زر إغلاق) أو بشاشة كاملة
  final bool asSheet;

  @override
  State<TarteelPlayPanel> createState() => _TarteelPlayPanelState();
}

class _TarteelPlayPanelState extends State<TarteelPlayPanel> {
  late (int, int) _from;
  late (int, int) _to;
  String? _quick;

  @override
  void initState() {
    super.initState();
    final (pf, pt) = tarteelPageRange(widget.page);
    _from = (widget.surah, widget.ayah);
    if (_cmp(_from, pf) < 0 || _cmp(_from, pt) > 0) _from = pf;
    _to = pt;
    _quick = _from == pf ? 'page' : null;
  }

  static int _cmp((int, int) a, (int, int) b) =>
      a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2);

  void _setQuick(String q) {
    setState(() {
      _quick = q;
      switch (q) {
        case 'page':
          final r = tarteelPageRange(widget.page);
          _from = r.$1;
          _to = r.$2;
        case 'surah':
          final su = _from.$1;
          _from = (su, 1);
          _to = (su, QuranService.surah(su).ayahCount);
        case 'juz':
          final r = tarteelJuzRange(QuranService.juzOfPage(widget.page));
          _from = r.$1;
          _to = r.$2;
        default:
          _from = (1, 1);
          _to = (114, QuranService.surah(114).ayahCount);
      }
    });
  }

  String _label((int, int) r) =>
      '${context.surahName(r.$1, QuranService.surah(r.$1).name)} - '
      '${context.num(r.$1)}:${context.num(r.$2)}';

  /// يختار السورة وبعدها الآية
  Future<(int, int)?> _pick((int, int) cur) async {
    final su = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.75,
        child: ListView.builder(
          itemCount: 114,
          controller: ScrollController(
            initialScrollOffset: ((cur.$1 - 3) * 56.0).clamp(0, 1e6),
          ),
          itemBuilder: (ctx, i) => ListTile(
            key: Key('play_pick_surah_${i + 1}'),
            selected: i + 1 == cur.$1,
            title: Text(
              '${ctx.num(i + 1)}. ${ctx.surahName(i + 1, QuranService.surah(i + 1).name)}',
            ),
            onTap: () => Navigator.of(ctx).pop(i + 1),
          ),
        ),
      ),
    );
    if (su == null || !mounted) return null;
    final n = QuranService.surah(su).ayahCount;
    if (n == 1) return (su, 1);
    final a = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.6,
        child: GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 64,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
          ),
          itemCount: n,
          itemBuilder: (ctx, i) => OutlinedButton(
            key: Key('play_pick_ayah_${i + 1}'),
            style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.of(ctx).pop(i + 1),
            child: Text(ctx.num(i + 1)),
          ),
        ),
      ),
    );
    return a == null ? null : (su, a);
  }

  Widget _rangeRow(String labelKey, (int, int) value, Key key, bool isFrom) =>
      InkWell(
        key: key,
        onTap: () async {
          final r = await _pick(value);
          if (r == null) return;
          setState(() {
            _quick = null;
            if (isFrom) {
              _from = r;
              if (_cmp(_to, r) < 0) _to = r;
            } else {
              _to = _cmp(r, _from) < 0 ? _from : r;
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(labelKey),
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              Text(
                _label(value),
                style: TextStyle(fontSize: 16, color: AppColors.textSoft),
              ),
              const SizedBox(width: 6),
              Icon(Icons.unfold_more_rounded, color: AppColors.textSoft),
            ],
          ),
        ),
      );

  Widget _chips<T>({
    required List<T> values,
    required T selected,
    required String Function(T) label,
    required ValueChanged<T> onTap,
    required String keyPrefix,
  }) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final v in values)
        ChoiceChip(
          key: Key('$keyPrefix$v'),
          label: Text(label(v)),
          selected: v == selected,
          showCheckmark: false,
          selectedColor: TarteelColors.button,
          labelStyle: TextStyle(
            color: v == selected ? Colors.white : AppColors.text,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) => onTap(v),
        ),
    ],
  );

  String _times(int v) => v == 0
      ? context.tr('tarteel_rep_endless')
      : v == 1
      ? context.tr('tarteel_rep_once')
      : v == 2
      ? context.tr('tarteel_rep_twice')
      : context.tr('tarteel_rep_n', {'n': context.num(v)});

  Widget _heading(String key) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      context.tr(key),
      style: TextStyle(fontSize: 15, color: AppColors.textSoft),
    ),
  );

  Future<void> _start(SettingsService s) async {
    final reciter = ayahReciterById(s.ayahReciter);
    final nav = Navigator.of(context);
    try {
      await PlayerService.playRange(
        reciter,
        _from.$1,
        _from.$2,
        _to.$1,
        _to.$2,
        ayahRepeat: s.tarteelAyahRep,
        rangeRepeat: s.tarteelRangeRep,
        speed: s.tarteelSpeed,
        saveData: s.ayahSaveData,
      );
      if (widget.asSheet && nav.canPop()) nav.pop();
    } catch (_) {
      if (mounted) showSnack(context, context.tr('net_error'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final count = PlayerService.rangeAyahs(
      _from.$1,
      _from.$2,
      _to.$1,
      _to.$2,
    ).length;
    return Column(
      key: const Key('tarteel_play_panel'),
      children: [
        if (widget.asSheet)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              key: const Key('tarteel_play_close'),
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            children: [
              Text(
                context.tr('tarteel_pick_ayat'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              _rangeRow(
                'tarteel_from_ayah',
                _from,
                const Key('play_from'),
                true,
              ),
              _rangeRow('tarteel_to_ayah', _to, const Key('play_to'), false),
              Text(
                context.tr('tarteel_ayat_count', {'n': context.num(count)}),
                style: TextStyle(color: AppColors.textSoft),
              ),
              _heading('tarteel_quick'),
              _chips<String>(
                values: const ['page', 'surah', 'juz', 'all'],
                selected: _quick ?? '',
                label: (v) => context.tr('tarteel_quick_$v'),
                onTap: _setQuick,
                keyPrefix: 'play_quick_',
              ),
              const SizedBox(height: 18),
              Text(
                context.tr('tarteel_audio_settings'),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              _heading('tarteel_reciter'),
              DropdownButton<String>(
                key: const Key('play_reciter'),
                isExpanded: true,
                value: ayahReciterById(s.ayahReciter).id,
                items: [
                  for (final r in kAyahReciters)
                    DropdownMenuItem(
                      value: r.id,
                      child: Text(
                        '${r.name(s.language)} • ${r.country(s.language)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) s.setAyahReciter(v);
                },
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  key: const Key('play_downloads'),
                  icon: const Icon(Icons.download_for_offline_rounded),
                  label: Text(context.tr('tarteel_recordings')),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TarteelRecordingsScreen(),
                    ),
                  ),
                ),
              ),
              _heading('tarteel_speed'),
              _chips<double>(
                values: kTarteelSpeeds,
                selected: s.tarteelSpeed,
                label: (v) =>
                    '${context.num(v == v.roundToDouble() ? v.toInt() : v)}x',
                onTap: (v) => s.setTarteelView(speed: v),
                keyPrefix: 'play_speed_',
              ),
              _heading('tarteel_rep_ayah'),
              _chips<int>(
                values: const [1, 2, 3, 0],
                selected: s.tarteelAyahRep,
                label: _times,
                onTap: (v) => s.setTarteelView(ayahRep: v),
                keyPrefix: 'play_ayahrep_',
              ),
              _heading('tarteel_rep_range'),
              _chips<int>(
                values: const [1, 2, 3, 0],
                selected: s.tarteelRangeRep,
                label: _times,
                onTap: (v) => s.setTarteelView(rangeRep: v),
                keyPrefix: 'play_rangerep_',
              ),
              if (s.tarteelAyahRep == 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    context.tr('tarteel_rep_endless_tip'),
                    style: TextStyle(color: AppColors.textSoft),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            6,
            18,
            12 + MediaQuery.of(context).padding.bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('play_start'),
              style: FilledButton.styleFrom(
                backgroundColor: TarteelColors.button,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(
                context.tr('tarteel_play_start'),
                style: const TextStyle(fontSize: 18),
              ),
              onPressed: () => _start(s),
            ),
          ),
        ),
      ],
    );
  }
}
