import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/quran_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';

/// يختار سورة: مربع بحث فوق (يكتب «الكهف» أو «كهف» أو رقمها) والقائمة تحتها
Future<int?> showSurahSearchPicker(BuildContext context) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => const _SurahSearch(),
  );
}

class _SurahSearch extends StatefulWidget {
  const _SurahSearch();
  @override
  State<_SurahSearch> createState() => _SurahSearchState();
}

class _SurahSearchState extends State<_SurahSearch> {
  String _q = '';

  bool _match(BuildContext context, int n) {
    if (_q.isEmpty) return true;
    final western = _q.split('').map((c) {
      final u = c.codeUnitAt(0);
      if (u >= 0x0660 && u <= 0x0669) return '${u - 0x0660}';
      if (u >= 0x06F0 && u <= 0x06F9) return '${u - 0x06F0}';
      return c;
    }).join();
    final num = int.tryParse(western.replaceAll(RegExp('[^0-9]'), ''));
    if (num != null && num == n) return true;
    final s = QuranService.surah(n);
    final q = Arabic.normalize(_q);
    if (q.isEmpty) return false;
    return Arabic.normalize(s.name).contains(q) ||
        Arabic.normalize(context.surahName(n, s.name)).contains(q) ||
        context.surahName(n, s.name).toLowerCase().contains(_q.toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final list = [
      for (var n = 1; n <= 114; n++)
        if (_match(context, n)) n,
    ];
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                key: const ValueKey('surah_search_field'),
                autofocus: false,
                style: const TextStyle(fontSize: 19),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: context.tr('surah_search_hint'),
                  // أصغر تلفون (320): التلميح الطويل ينزل لسطر ثاني بدل ما ينقص
                  hintMaxLines: 2,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _q = v.trim()),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (ctx, i) {
                  final n = list[i];
                  final s = QuranService.surah(n);
                  return ListTile(
                    key: ValueKey('surah_pick_$n'),
                    minVerticalPadding: 12,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.accent.withValues(alpha: 0.2),
                      child: Text(
                        ctx.num(n),
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    title: Text(
                      ctx.surahName(n, s.name),
                      style: const TextStyle(fontSize: 19),
                    ),
                    subtitle: Text(
                      ctx.tr('ayat_count', {'n': ctx.num(s.ayahCount)}),
                    ),
                    onTap: () => Navigator.of(ctx).pop(n),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
