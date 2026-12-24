import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'bookmarks_screen.dart';
import 'khatma_screen.dart';
import 'quran_reader_screen.dart';
import '../tarteel/tarteel_home_screen.dart';
import '../../widgets/app_bar.dart';

/// فهرس السور مع البحث، وزر "أكمل القراءة"
class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});
  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  final _controller = TextEditingController();
  String _query = '';
  bool _juz = false;

  /// أول صفحة بكل جزء (من صفحات المصحف نفسها)
  static final List<int> _juzPages = [
    for (var j = 1; j <= 30; j++)
      [
        for (var p = 1; p <= 604; p++) p,
      ].firstWhere((p) => QuranService.juzOfPage(p) == j),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _open(int page, {int? surah}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(initialPage: page, surah: surah),
      ),
    );
    if (mounted) AppScope.read(context).refreshLastPage();
  }

  Future<void> _goToPage() async {
    final c = TextEditingController();
    final page = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('go_to_page')),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 22),
          decoration: InputDecoration(hintText: context.tr('page_number_hint')),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(_toLatin(c.text.trim()));
              Navigator.pop(ctx, v);
            },
            child: Text(context.tr('go')),
          ),
        ],
      ),
    );
    if (page == null) return;
    if (page < 1 || page > QuranService.totalPages) {
      if (mounted) showSnack(context, context.tr('page_number_error'));
      return;
    }
    _open(page);
  }

  String _toLatin(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    return s.split('').map((ch) {
      final i = ar.indexOf(ch);
      return i >= 0 ? '$i' : ch;
    }).join();
  }

  String _surahLabel(BuildContext context, int n) =>
      context.surahName(n, QuranService.surah(n).name);

  /// بحث بالاسم العربي أو الرقم، وبالاسم الإنكليزي إذا الواجهة إنكليزية
  List<Surah> _search(BuildContext context) {
    final found = QuranService.search(_query);
    final q = _query.trim().toLowerCase().replaceAll(RegExp(r"[-' ]"), '');
    if (q.isEmpty || context.isAr) return found;
    final extra = [
      for (var i = 0; i < kSurahNamesEn.length; i++)
        if (kSurahNamesEn[i]
            .toLowerCase()
            .replaceAll(RegExp(r"[-' ]"), '')
            .contains(q))
          QuranService.surah(i + 1),
    ];
    return {...found, ...extra}.toList()
      ..sort((a, b) => a.number.compareTo(b.number));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final results = _search(context);
    final ayat = QuranService.searchAyat(_query);
    return Scaffold(
      appBar: JAppBar(
        title: Text(context.tr('quran_title')),
        actions: [
          IconButton(
            tooltip: context.tr('go_to_page'),
            icon: const Icon(Icons.find_in_page),
            onPressed: _goToPage,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: TextField(
              controller: _controller,
              onChanged: (v) => setState(() => _query = v),
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                hintText: context.tr('search_surah'),
                prefixIcon: Icon(
                  Icons.search,
                  color: AppColors.primary,
                  size: 28,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.tr('a11y_clear_search'),
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AppColors.accent),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: AppColors.accentSoft,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          // صف أيقونات صغار، والاسم داخل كل وحدة (بدون شرح، حتى ما تاخذ مساحة)
          if (_query.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
              child: Row(
                children: [
                  _QuranTile(
                    key: const Key('qtile_stop'),
                    icon: Icons.bookmark_added,
                    label: context.tr('qtile_stop'),
                    color: const Color(0xFFA8742F),
                    onTap: s.hasStopMark
                        ? () => _open(
                            QuranService.pageOf(s.stopSurah, s.stopAyah),
                          )
                        : () =>
                              showSnack(context, context.tr('qtile_stop_none')),
                  ),
                  _QuranTile(
                    key: const Key('quran_last_opened'),
                    icon: Icons.menu_book_rounded,
                    label: context.tr('qtile_last'),
                    color: AppColors.primary,
                    onTap: () =>
                        _open(s.lastQuranPage > 0 ? s.lastQuranPage : 1),
                  ),
                  _QuranTile(
                    key: const Key('qtile_khatma'),
                    icon: Icons.flag_rounded,
                    label: context.tr('khatma'),
                    color: const Color(0xFFB98A4E),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => KhatmaScreen(onOpen: _open),
                      ),
                    ),
                  ),
                  _QuranTile(
                    key: const Key('quran_saved_btn'),
                    icon: Icons.bookmarks_rounded,
                    label: context.tr('my_saved'),
                    color: const Color(0xFF6F8A9E),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BookmarksScreen(onOpen: _open),
                      ),
                    ),
                  ),
                  _QuranTile(
                    key: const Key('tarteel_open'),
                    icon: Icons.record_voice_over_rounded,
                    label: context.tr('tarteel_section'),
                    color: const Color(0xFF34C28A),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TarteelHomeScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // السور أو الأجزاء
          if (_query.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  key: const Key('quran_list_switch'),
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(
                        context.tr('quran_tab_surahs'),
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(
                        context.tr('quran_tab_juz'),
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ],
                  selected: {_juz},
                  onSelectionChanged: (v) => setState(() => _juz = v.first),
                  showSelectedIcon: false,
                ),
              ),
            ),
          if (_query.isEmpty && _juz)
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: 30,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, indent: 20, endIndent: 20),
                itemBuilder: (context, i) {
                  final page = _juzPages[i];
                  final first = QuranService.page(page).first;
                  return ListTile(
                    key: Key('juz_row_${i + 1}'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 4,
                    ),
                    leading: _NumberBadge(i + 1),
                    title: Text(
                      context.tr('juz_n', {'n': context.num(i + 1)}),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    subtitle: Text(
                      '${_surahLabel(context, first.surah)} • ${context.tr('page_n', {'n': context.num(page)})}',
                      style: TextStyle(fontSize: 16, color: AppColors.textSoft),
                    ),
                    onTap: () => _open(page),
                  );
                },
              ),
            )
          else
            Expanded(
              child: results.isEmpty && ayat.isEmpty
                  ? Center(
                      child: Text(
                        context.tr('no_surah_found'),
                        style: TextStyle(
                          fontSize: 19,
                          color: AppColors.textSoft,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount:
                          results.length + (ayat.isEmpty ? 0 : ayat.length + 1),
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, indent: 20, endIndent: 20),
                      itemBuilder: (context, i) {
                        if (i >= results.length) {
                          final k = i - results.length;
                          if (k == 0) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
                              child: Text(
                                context.tr('ayat_found_n', {
                                  'n': context.num(ayat.length),
                                }),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            );
                          }
                          final (sn, an) = ayat[k - 1];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 4,
                            ),
                            title: Text(
                              QuranService.verse(sn, an, stripBasmala: true),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 20,
                                height: 1.8,
                              ),
                            ),
                            subtitle: Text(
                              '${_surahLabel(context, sn)} • ${context.tr('ayah_n', {'n': context.num(an)})}',
                              style: TextStyle(
                                fontSize: 15,
                                color: AppColors.textSoft,
                              ),
                            ),
                            onTap: () => _open(QuranService.pageOf(sn, an)),
                          );
                        }
                        final surah = results[i];
                        final page = QuranService.firstPageOf(surah.number);
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 4,
                          ),
                          leading: _NumberBadge(surah.number),
                          title: Text(
                            _surahLabel(context, surah.number),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          subtitle: Text(
                            context.tr('surah_info', {
                              'place': context.tr(
                                surah.place == 'مكية' ? 'meccan' : 'medinan',
                              ),
                              'n': context.num(surah.ayahCount),
                              'page': context.num(page),
                            }),
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.textSoft,
                            ),
                          ),
                          onTap: () => _open(page, surah: surah.number),
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}

/// أيقونة صغيرة بصفحة القرآن، والاسم مكتوب داخلها
class _QuranTile extends StatelessWidget {
  const _QuranTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: SizedBox(
              height: 92,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 30),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    // كل كلمة بسطر، والكلمة الطويلة تصغر شوية بدل ما تنقسم
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label.replaceAll(' ', '\n'),
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge(this.n);
  final int n;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primarySoft,
        border: Border.all(color: AppColors.accent, width: 1.5),
      ),
      child: Text(
        context.num(n),
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
