import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'bookmarks_screen.dart';
import 'khatma_screen.dart';
import 'quran_reader_screen.dart';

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

  Future<void> _open(int page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuranReaderScreen(initialPage: page)),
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
        if (kSurahNamesEn[i].toLowerCase().replaceAll(RegExp(r"[-' ]"), '').contains(q))
          QuranService.surah(i + 1),
    ];
    return {...found, ...extra}.toList()
      ..sort((a, b) => a.number.compareTo(b.number));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final results = _search(context);
    return Scaffold(
      appBar: AppBar(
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
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.primary,
                  size: 28,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: AppColors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AppColors.accent),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.accentSoft,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          if (s.lastQuranPage > 0 && _query.isEmpty)
            Card(
              color: AppColors.primary,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: const Icon(
                  Icons.bookmark,
                  color: AppColors.accent,
                  size: 34,
                ),
                title: Text(
                  context.tr('continue_reading'),
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  s.lastQuranSurah > 0
                      ? '${_surahLabel(context, s.lastQuranSurah)} • ${context.tr('ayah_n', {'n': context.num(s.lastQuranAyah)})} • ${context.tr('page_n', {'n': context.num(s.lastQuranPage)})}'
                      : '${context.tr('page_n', {'n': context.num(s.lastQuranPage)})} • ${_surahLabel(context, QuranService.page(s.lastQuranPage).first.surah)}',
                  style: const TextStyle(
                    color: AppColors.accentSoft,
                    fontSize: 17,
                  ),
                ),
                trailing: const GoChevron(color: AppColors.accent),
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
                      label: Text(
                        context.tr('bookmarks_n', {
                          'n': context.num(s.bookmarks.length),
                        }),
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
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Text(
                      context.tr('no_surah_found'),
                      style: const TextStyle(
                        fontSize: 19,
                        color: AppColors.textSoft,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 20),
                    itemCount: results.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, indent: 20, endIndent: 20),
                    itemBuilder: (context, i) {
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
                          style: const TextStyle(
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
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColors.textSoft,
                          ),
                        ),
                        onTap: () => _open(page),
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
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
