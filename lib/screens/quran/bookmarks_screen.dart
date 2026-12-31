import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// العلامات المحفوظة بالمصحف
class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key, required this.onOpen});
  final Future<void> Function(int page) onOpen;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = [...s.bookmarks]..sort((a, b) => b.date.compareTo(a.date));
    final favs = [...s.favAyahs]..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('my_saved')),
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
      body: list.isEmpty && favs.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  context.tr('bookmarks_empty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 19, color: AppColors.textSoft),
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
                      leading: Icon(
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
                if (favs.isNotEmpty)
                  SectionTitle(
                    context.tr('fav_ayahs'),
                    icon: Icons.favorite_rounded,
                  ),
                for (final f in favs)
                  Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.favorite,
                            color: Color(0xFFC0546A),
                            size: 30,
                          ),
                          title: Text(
                            AppTheme.qt(
                              QuranService.verse(
                                f.surah,
                                f.ayah,
                                stripBasmala: true,
                              ),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              fontFamily: AppTheme.quranFont,
                              fontSize: 19,
                              height: 1.7,
                            ),
                          ),
                          subtitle: Text(
                            '${context.surahName(f.surah, QuranService.surah(f.surah).name)} · ${context.tr('ayah_n', {'n': context.num(f.ayah)})}',
                          ),
                          trailing: IconButton(
                            tooltip: context.tr('fav_ayah_remove'),
                            icon: const Icon(Icons.close),
                            onPressed: () async {
                              final ok = await confirmDanger(
                                context,
                                titleKey: 'fav_ayah_remove',
                                messageKey: 'fav_ayah_remove_msg',
                              );
                              if (ok) await s.removeFavAyah(f.surah, f.ayah);
                            },
                          ),
                          onTap: () {
                            s.setLastAyah(f.surah, f.ayah);
                            onOpen(f.page);
                          },
                        ),
                        AyahNoteRow(surah: f.surah, ayah: f.ayah),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// «ملاحظتي» تحت الآية المحفوظة (أحمد ٣١ ك١: «اعتمدها»): يكتب ليش حفظها
/// أو شنو تذكّره. تبقى على الجهاز وتدخل بالنسخة الاحتياطية.
class AyahNoteRow extends StatelessWidget {
  const AyahNoteRow({super.key, required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  Future<void> _edit(BuildContext context, SettingsService s) async {
    final old = s.ayahNote(surah, ayah) ?? '';
    final c = TextEditingController(text: old);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('anote_title')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('anote_field'),
              controller: c,
              autofocus: true,
              minLines: 3,
              maxLines: 8,
              maxLength: 2000,
              decoration: InputDecoration(
                hintText: ctx.tr('anote_hint'),
                border: const OutlineInputBorder(),
              ),
            ),
            Text(
              ctx.tr('anote_private'),
              style: TextStyle(fontSize: 13, color: AppColors.textSoft),
            ),
          ],
        ),
        actions: [
          if (old.isNotEmpty)
            TextButton(
              key: const ValueKey('anote_delete'),
              onPressed: () async {
                final ok = await confirmDanger(
                  ctx,
                  titleKey: 'anote_delete',
                  messageKey: 'anote_delete_msg',
                );
                if (ok && ctx.mounted) Navigator.pop(ctx, '');
              },
              child: Text(ctx.tr('anote_delete')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('common_cancel')),
          ),
          FilledButton(
            key: const ValueKey('anote_save'),
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(ctx.tr('common_save')),
          ),
        ],
      ),
    );
    if (res != null) await s.setAyahNote(surah, ayah, res);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final note = s.ayahNote(surah, ayah);
    if (note == null) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 6),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: ValueKey('anote_add_$surah:$ayah'),
            icon: const Icon(Icons.note_add_rounded),
            label: Text(context.tr('anote_write')),
            onPressed: () => _edit(context, s),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: InkWell(
        key: ValueKey('anote_$surah:$ayah'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => _edit(context, s),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.accentSoft.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.sticky_note_2_rounded, color: AppColors.primaryMid),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  note,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
