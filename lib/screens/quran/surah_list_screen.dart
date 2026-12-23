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
          if (s.hasStopMark && _query.isEmpty)
            Card(
              color: AppColors.accent.withValues(alpha: 0.18),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: Icon(
                  Icons.bookmark_added,
                  color: AppColors.primary,
                  size: 32,
                ),
                title: Text(
                  context.tr('stop_mark_continue'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  '${_surahLabel(context, s.stopSurah)} • ${context.tr('ayah_n', {'n': context.num(s.stopAyah)})}',
                  style: const TextStyle(fontSize: 16),
                ),
                trailing: const GoChevron(),
                onTap: () =>
                    _open(QuranService.pageOf(s.stopSurah, s.stopAyah)),
              ),
            ),
          // «كمّل القراءة»: آخر مكان فتحه. إذا اكو علامة توقف بغير صفحة
          // (نسى يحركها) تبين البطاقتين حتى ما يضيع آخر مكان
          if (s.lastQuranPage > 0 &&
              _query.isEmpty &&
              (!s.hasStopMark ||
                  QuranService.pageOf(s.stopSurah, s.stopAyah) !=
                      s.lastQuranPage))
            Card(
              color: AppColors.primary,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: Icon(
                  Icons.bookmark,
                  color: AppColors.accent,
                  size: 34,
                ),
                title: Text(
                  context.tr(
                    s.hasStopMark ? 'last_opened' : 'continue_reading',
                  ),
                  key: const Key('quran_last_opened'),
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  s.lastQuranSurah > 0
                      ? '${_surahLabel(context, s.lastQuranSurah)} • ${context.tr('ayah_n', {'n': context.num(s.lastQuranAyah)})} • ${context.tr('page_n', {'n': context.num(s.lastQuranPage)})}'
                      : '${context.tr('page_n', {'n': context.num(s.lastQuranPage)})} • ${_surahLabel(context, QuranService.page(s.lastQuranPage).first.surah)}',
                  style: TextStyle(color: AppColors.onColorSoft, fontSize: 17),
                ),
                trailing: GoChevron(color: AppColors.accent),
                onTap: () => _open(s.lastQuranPage),
              ),
            ),
          if (_query.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BookmarksScreen(onOpen: _open),
                        ),
                      ),
                      icon: const Icon(Icons.bookmarks_outlined),
                      // «محفوظاتي»: الرقم يبين بس إذا اكو شي محفوظ، حتى
                      // ما ينقرى الصفر نقطة ويتلخبط ويا «علامة التوقف»
                      label: Text(
                        s.bookmarks.length + s.favAyahs.length == 0
                            ? context.tr('my_saved')
                            : context.tr('my_saved_n', {
                                'n': context.num(
                                  s.bookmarks.length + s.favAyahs.length,
                                ),
                              }),
                        key: const Key('quran_saved_btn'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => KhatmaScreen(onOpen: _open),
                        ),
                      ),
                      icon: const Icon(Icons.flag_outlined),
                      label: Text(context.tr('khatma')),
                    ),
                  ),
                ],
              ),
            ),
          // قسم الترتيل: عالم الحفظ والمراجعة لحاله، والقراءة تبقى بسيطة
          if (_query.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
              child: Material(
                color: const Color(0xFF34C28A),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: const Key('tarteel_open'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TarteelHomeScreen(),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.record_voice_over_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('tarteel_section'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                context.tr('tarteel_entry_sub'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const GoChevron(color: Colors.white),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: results.isEmpty && ayat.isEmpty
                ? Center(
                    child: Text(
                      context.tr('no_surah_found'),
                      style: TextStyle(fontSize: 19, color: AppColors.textSoft),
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
