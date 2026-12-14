import 'package:material_ui/material_ui.dart';

import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/common.dart';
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
        title: const Text('اذهب إلى صفحة'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(fontSize: 22),
          decoration: const InputDecoration(hintText: 'رقم الصفحة (١ - ٦٠٤)'),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(_toLatin(c.text.trim()));
              Navigator.pop(ctx, v);
            },
            child: const Text('اذهب'),
          ),
        ],
      ),
    );
    if (page == null) return;
    if (page < 1 || page > QuranService.totalPages) {
      if (mounted) showSnack(context, 'رقم الصفحة لازم يكون بين ١ و ٦٠٤');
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

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final results = QuranService.search(_query);
    return Scaffold(
      appBar: AppBar(
        title: const Text('القرآن الكريم'),
        actions: [
          IconButton(
            tooltip: 'اذهب إلى صفحة',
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
                hintText: 'ابحث باسم السورة أو رقمها',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.green,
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
                  borderSide: const BorderSide(color: AppColors.gold),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: AppColors.goldLight,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          if (s.lastQuranPage > 0 && _query.isEmpty)
            Card(
              color: AppColors.green,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: const Icon(
                  Icons.bookmark,
                  color: AppColors.gold,
                  size: 34,
                ),
                title: const Text(
                  'أكمل القراءة',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'الصفحة ${Arabic.digits(s.lastQuranPage)} — سورة ${QuranService.surah(QuranService.page(s.lastQuranPage).first.surah).name}',
                  style: const TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 17,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_back_ios_new,
                  color: AppColors.gold,
                ),
                onTap: () => _open(s.lastQuranPage),
              ),
            ),
          Expanded(
            child: results.isEmpty
                ? const Center(
                    child: Text(
                      'ما لگينا سورة بهذا الاسم',
                      style: TextStyle(fontSize: 19, color: AppColors.textSoft),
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
                          'سورة ${surah.name}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppColors.green,
                          ),
                        ),
                        subtitle: Text(
                          '${surah.place} • ${Arabic.digits(surah.ayahCount)} آية • صفحة ${Arabic.digits(page)}',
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
        color: AppColors.greenLight,
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: Text(
        Arabic.digits(n),
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.green,
        ),
      ),
    );
  }
}
