import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// العلامات المحفوظة بالمصحف
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key, required this.onOpen});
  final Future<void> Function(int page) onOpen;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = [...s.bookmarks]..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('bookmarks')),
        actions: [
          if (list.isNotEmpty)
            IconButton(
              tooltip: context.tr('bookmarks_clear'),
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final ok = await confirmDanger(
                  context,
                  titleKey: 'bookmarks_clear',
                  messageKey: 'bookmarks_clear_msg',
                );
                if (ok) await s.clearBookmarks();
              },
            ),
        ],
      ),
      body: list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  context.tr('bookmarks_empty'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    color: AppColors.textSoft,
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final b in list)
                  Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.bookmark,
                        color: AppColors.primaryMid,
                        size: 32,
                      ),
                      title: Text(
                        context.surahName(
                          b.surah,
                          QuranService.surah(b.surah).name,
                        ),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        context.tr('page_n', {'n': context.num(b.page)}),
                      ),
                      trailing: IconButton(
                        tooltip: context.tr('bookmark_remove'),
                        icon: const Icon(Icons.close),
                        onPressed: () async {
                          final ok = await confirmDanger(
                            context,
                            titleKey: 'bookmark_remove',
                            messageKey: 'bookmark_remove_msg',
                          );
                          if (ok) await s.removeBookmark(b.page);
                        },
                      ),
                      onTap: () => onOpen(b.page),
                    ),
                  ),
              ],
            ),
    );
  }
}
