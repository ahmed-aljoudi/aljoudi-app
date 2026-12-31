import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/common.dart';
import '../../widgets/mini_player.dart';

/// «مذكراتي» (أحمد ٣١ ك١: «اعتمده»): يكتب لنفسه شنو بقلبه، يفتحها من
/// «محفوظاتي». على الجهاز فقط، وما تدخل بالنسخة الاحتياطية إلا إذا اختار.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  static Future<void> edit(BuildContext context, {JournalEntry? entry}) async {
    final s = AppScope.read(context);
    final c = TextEditingController(text: entry?.text ?? '');
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('journal_title')),
        content: TextField(
          key: const ValueKey('journal_field'),
          controller: c,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          maxLength: 5000,
          decoration: InputDecoration(
            hintText: ctx.tr('journal_hint'),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          if (entry != null)
            TextButton(
              key: const ValueKey('journal_delete'),
              onPressed: () async {
                final ok = await confirmDanger(
                  ctx,
                  titleKey: 'journal_delete',
                  messageKey: 'journal_delete_msg',
                );
                if (ok && ctx.mounted) Navigator.pop(ctx, '\u0000');
              },
              child: Text(ctx.tr('journal_delete')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('common_cancel')),
          ),
          FilledButton(
            key: const ValueKey('journal_save'),
            onPressed: () => Navigator.pop(ctx, c.text),
            child: Text(ctx.tr('common_save')),
          ),
        ],
      ),
    );
    if (res == null) return;
    if (res == '\u0000') {
      if (entry != null) await s.removeJournalEntry(entry.id);
      return;
    }
    final now = DateTime.now();
    await s.saveJournalEntry(
      JournalEntry(
        entry?.id ?? '${now.microsecondsSinceEpoch}',
        entry?.date ?? now,
        res,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = [...s.journal]..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('journal_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.lock_rounded,
                    color: AppColors.primaryMid,
                    size: 30,
                  ),
                  title: Text(
                    context.tr('journal_private'),
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ),
                SwitchListTile(
                  key: const ValueKey('journal_backup'),
                  value: s.journalInBackup,
                  title: Text(context.tr('journal_backup')),
                  subtitle: Text(context.tr('journal_backup_hint')),
                  onChanged: s.setJournalInBackup,
                ),
              ],
            ),
          ),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.tr('journal_empty'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: AppColors.textSoft),
              ),
            ),
          for (final e in list)
            Card(
              key: ValueKey('journal_${e.id}'),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => edit(context, entry: e),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            color: AppColors.primaryMid,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${Arabic.weekdayFor(e.date, context.lang)} '
                              '${Arabic.gregorianFor(e.date, context.lang)}',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        e.text,
                        style: const TextStyle(fontSize: 17, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          FilledButton.icon(
            key: const ValueKey('journal_new'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              context.tr('journal_new'),
              style: const TextStyle(fontSize: 18),
            ),
            onPressed: () => edit(context),
          ),
        ],
      ),
    );
  }
}
