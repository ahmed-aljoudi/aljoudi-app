// تنقّل الترتيل (مثل الفيديو): تصفح بالكتابة، «قرأت مؤخرًا»، واختيار
// المكان بالسورة أو الجزء أو الحزب. يرجّع رقم الصفحة.
import 'package:material_ui/material_ui.dart';

import '../../services/settings_service.dart';
import '../../data/hizb_data.dart';
import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../theme/app_theme.dart';
import 'tarteel_widgets.dart';
import 'voice_search_screen.dart';

Future<int?> showTarteelNav(BuildContext context) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  builder: (_) =>
      const FractionallySizedBox(heightFactor: 0.88, child: TarteelNavSheet()),
);

class TarteelNavSheet extends StatefulWidget {
  const TarteelNavSheet({super.key});

  @override
  State<TarteelNavSheet> createState() => _TarteelNavSheetState();
}

class _TarteelNavSheetState extends State<TarteelNavSheet> {
  String _tab = 'surah';

  /// أول صفحة بكل جزء (من صفحات المصحف نفسها)
  static List<int> get _juzPages => [
    for (var j = 1; j <= 30; j++)
      [
        for (var p = 1; p <= 604; p++) p,
      ].firstWhere((p) => QuranService.juzOfPage(p) == j),
  ];

  Widget _row({
    required Key key,
    required String number,
    required String title,
    required String sub,
    required int page,
  }) => ListTile(
    key: key,
    leading: CircleAvatar(
      radius: 17,
      backgroundColor: TarteelColors.green.withValues(alpha: 0.12),
      child: Text(
        number,
        style: const TextStyle(
          color: TarteelColors.green,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    ),
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: Text(
      context.tr('tarteel_page_short', {'p': context.num(page)}),
      style: TextStyle(color: AppColors.textSoft),
    ),
    onTap: () => Navigator.pop(context, page),
  );

  String _where(int surah, int ayah) => context.tr('tarteel_surah_ayah', {
    's': context.surahName(surah, QuranService.surah(surah).name),
    'a': context.num(ayah),
  });

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final recent = s.tarteelRecent;
    final List<Widget> rows;
    switch (_tab) {
      case 'juz':
        final pages = _juzPages;
        rows = [
          for (var j = 1; j <= 30; j++)
            _row(
              key: Key('nav_juz_$j'),
              number: context.num(j),
              title: context.tr('tarteel_juz_n', {'n': context.num(j)}),
              sub: _where(
                QuranService.page(pages[j - 1]).first.surah,
                QuranService.page(pages[j - 1]).first.start,
              ),
              page: pages[j - 1],
            ),
        ];
      case 'hizb':
        rows = [
          for (var h = 1; h <= kHizbStarts.length; h++)
            _row(
              key: Key('nav_hizb_$h'),
              number: context.num(h),
              title: context.tr('tarteel_hizb_n', {'n': context.num(h)}),
              sub: _where(kHizbStarts[h - 1].$1, kHizbStarts[h - 1].$2),
              page: QuranService.pageOf(
                kHizbStarts[h - 1].$1,
                kHizbStarts[h - 1].$2,
              ),
            ),
        ];
      default:
        rows = [
          for (var n = 1; n <= 114; n++)
            _row(
              key: Key('nav_surah_$n'),
              number: context.num(n),
              title: context.surahName(n, QuranService.surah(n).name),
              sub: context.tr('tarteel_ayat_count', {
                'n': context.num(QuranService.surah(n).ayahCount),
              }),
              page: QuranService.firstPageOf(n),
            ),
        ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
            key: const Key('nav_text_search'),
            icon: const Icon(Icons.search_rounded),
            label: Text(context.tr('tarteel_browse_text')),
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            onPressed: () async {
              final page = await Navigator.of(context).push<int>(
                MaterialPageRoute(builder: (_) => const VoiceSearchScreen()),
              );
              if (page != null && context.mounted) {
                Navigator.pop(context, page);
              }
            },
          ),
        ),
        if (recent.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              context.tr('tarteel_recent'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(
            height: 66,
            child: ListView(
              key: const Key('nav_recent'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final (page, surah, ayah) in recent)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(
                      key: Key('nav_recent_$page'),
                      avatar: const Icon(
                        Icons.history_rounded,
                        color: TarteelColors.green,
                      ),
                      label: Text(
                        '${_where(surah, ayah)}\n'
                        '${context.tr('tarteel_page_short', {'p': context.num(page)})}',
                        style: const TextStyle(fontSize: 13, height: 1.3),
                      ),
                      onPressed: () => Navigator.pop(context, page),
                    ),
                  ),
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: SegmentedButton<String>(
            key: const Key('nav_tabs'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'surah',
                label: Text(
                  context.tr('tarteel_tab_surah', {'n': context.num(114)}),
                ),
              ),
              ButtonSegment(
                value: 'juz',
                label: Text(
                  context.tr('tarteel_tab_juz', {'n': context.num(30)}),
                ),
              ),
              ButtonSegment(
                value: 'hizb',
                label: Text(
                  context.tr('tarteel_tab_hizb', {'n': context.num(60)}),
                ),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (v) => setState(() => _tab = v.first),
          ),
        ),
        Expanded(
          child: ListView(key: Key('nav_list_$_tab'), children: rows),
        ),
      ],
    );
  }
}
