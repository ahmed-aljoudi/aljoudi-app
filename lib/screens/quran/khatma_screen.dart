import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/quran_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// متابعة ختمة القرآن: يختار عدد الأيام، ويشوف وين وصل وورد اليوم
class KhatmaScreen extends StatelessWidget {
  const KhatmaScreen({super.key, required this.onOpen});
  final Future<void> Function(int page) onOpen;

  static const _plans = [7, 10, 15, 30, 60];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('khatma'))),
      body: s.hasKhatma ? _progress(context, s) : _start(context, s),
    );
  }

  Widget _start(BuildContext context, SettingsService s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr('khatma_intro'),
          style: const TextStyle(fontSize: 19, height: 1.6),
        ),
        const SizedBox(height: 16),
        for (final d in _plans)
          Card(
            child: ListTile(
              leading: Icon(Icons.flag, color: AppColors.primaryMid),
              title: Text(
                context.tr('khatma_in_days', {'n': context.num(d)}),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                context.tr('khatma_pages_day', {
                  'n': context.num((QuranService.totalPages / d).ceil()),
                }),
              ),
              trailing: const GoChevron(),
              onTap: () => s.startKhatma(d),
            ),
          ),
      ],
    );
  }

  Widget _progress(BuildContext context, SettingsService s) {
    const total = QuranService.totalPages;
    final done = s.khatmaPage;
    final day = DateTime.now().difference(s.khatmaStart!).inDays + 1;
    final perDay = (total / s.khatmaDays).ceil();
    final target = (perDay * day).clamp(0, total);
    final todayLeft = (target - done).clamp(0, total);
    final finished = done >= total;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  finished
                      ? context.tr('khatma_done')
                      : context.tr('khatma_day', {
                          'day': context.num(day),
                          'days': context.num(s.khatmaDays),
                        }),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: done / total,
                    minHeight: 14,
                    backgroundColor: AppColors.accentSoft,
                    color: AppColors.primaryMid,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('khatma_progress', {
                    'done': context.num(done),
                    'total': context.num(total),
                  }),
                  style: const TextStyle(fontSize: 18),
                ),
                if (!finished) ...[
                  const SizedBox(height: 6),
                  Text(
                    todayLeft == 0
                        ? context.tr('khatma_today_done')
                        : context.tr('khatma_today_left', {
                            'n': context.num(todayLeft),
                          }),
                    style: TextStyle(fontSize: 17, color: AppColors.textSoft),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (!finished)
          FilledButton.icon(
            onPressed: () => onOpen(done + 1),
            icon: const Icon(Icons.menu_book),
            label: Text(
              context.tr('khatma_continue', {'n': context.num(done + 1)}),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _setPage(context, s),
          icon: const Icon(Icons.edit),
          label: Text(context.tr('khatma_set_page')),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.primary,
                ),
                title: Text(context.tr('khatma_remind')),
                subtitle: Text(context.tr('khatma_remind_hint')),
                value: s.khatmaRemindOn,
                onChanged: (v) => s.setExtras(khatmaRemind: v),
              ),
              if (s.khatmaRemindOn)
                ListTile(
                  leading: Icon(Icons.schedule, color: AppColors.primary),
                  title: Text(context.tr('remind_time')),
                  trailing: Text(
                    context.time(
                      DateTime(
                        2000,
                        1,
                        1,
                        s.khatmaRemindMinute ~/ 60,
                        s.khatmaRemindMinute % 60,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    final m = s.khatmaRemindMinute;
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
                    );
                    if (t != null) {
                      await s.setExtras(khatmaRemindAt: t.hour * 60 + t.minute);
                    }
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('khatma_hint'),
          style: TextStyle(fontSize: 14, color: AppColors.textSoft),
        ),
        const SizedBox(height: 24),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () async {
            final ok = await confirmDanger(
              context,
              titleKey: 'khatma_reset',
              messageKey: 'khatma_reset_msg',
            );
            if (ok) await s.resetKhatma();
          },
          icon: const Icon(Icons.restart_alt),
          label: Text(context.tr('khatma_reset')),
        ),
      ],
    );
  }

  Future<void> _setPage(BuildContext context, SettingsService s) async {
    final c = TextEditingController(text: '${s.khatmaPage}');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('khatma_set_page')),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(hintText: context.tr('page_number_hint')),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, int.tryParse(_latin(c.text.trim()))),
            child: Text(context.tr('save')),
          ),
        ],
      ),
    );
    if (v == null || v < 0 || v > QuranService.totalPages) return;
    await s.setKhatmaPage(v);
  }

  static String _latin(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    return s.split('').map((ch) {
      final i = ar.indexOf(ch);
      return i >= 0 ? '$i' : ch;
    }).join();
  }
}
