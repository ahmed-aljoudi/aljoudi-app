import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';
import 'adhkar/adhkar_menu_screen.dart';
import 'prayers/forbidden_times_screen.dart';
import 'settings/reminders_screen.dart';
import 'settings_screen.dart';
import 'share_reminder_screen.dart';
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

/// مواقيت الصلاة لسبعة أيام
class PrayerTimesScreen extends StatelessWidget {
  const PrayerTimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = PrayerService.now();
    final days = List.generate(
      7,
      (i) =>
          PrayerService.forDate(DateTime(now.year, now.month, now.day + i), s),
    );
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(
        title: Text(context.tr('prayers_title')),
        actions: [SectionSettingsScreen.button(context, 'prayer')],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                Icons.location_on,
                color: AppColors.accent,
                size: 30,
              ),
              title: Text(
                '${s.city.localName(context.lang)} — ${context.isAr ? s.methodName : context.tr('prayers_method_${s.methodKey}')}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                context.tr('prayers_settings_line', {
                  'asr': context.tr(
                    s.hanafiAsr ? 'prayers_asr_later' : 'prayers_asr_standard',
                  ),
                  'n': context.num(s.minutesBefore),
                }),
                style: const TextStyle(fontSize: 15),
              ),
              trailing: Icon(Icons.edit, color: AppColors.primary),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SectionSettingsScreen(kind: 'prayer'),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ShareReminderScreen()),
              ),
              icon: const Icon(Icons.campaign_rounded),
              label: Text(context.tr('remind_open')),
            ),
          ),
          _SunnahCard(window: PrayerService.sunnahFor(now, s)),
          if (s.forbiddenOn)
            Card(
              key: const ValueKey('forbidden_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    title: Text(
                      context.tr('fb_title'),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    trailing: const Icon(Icons.info_outline_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ForbiddenTimesScreen(),
                      ),
                    ),
                  ),
                  ...forbiddenRows(context, ForbiddenWindows.today(s)),
                ],
              ),
            ),
          for (var i = 0; i < days.length; i++)
            _DayCard(day: days[i], isToday: i == 0),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.isToday});
  final DayTimes day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Card(
      color: isToday ? AppColors.accentSoft : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${isToday ? context.tr('prayers_today_prefix') : ''}${Arabic.weekdayFor(day.date, context.lang)} ${Arabic.gregorianFor(day.date, context.lang)}',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in PrayerName.values)
                  Container(
                    width: 100,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.accentSoft),
                    ),
                    child: Column(
                      children: [
                        Text(
                          context.prayer(p),
                          style: TextStyle(
                            fontSize: 16,
                            color: AppColors.textSoft,
                          ),
                        ),
                        Text(
                          context.time(day.times[p]!),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (s.iqamaOn && p.isPrayer)
                          Text(
                            context.tr('iqama_at', {
                              't': context.time(
                                day.times[p]!.add(
                                  Duration(minutes: s.iqamaAfter(p.key)),
                                ),
                              ),
                            }),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSoft,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// أوقات السنن لليوم: الضحى، ومنتصف الليل، والثلث الأخير.
/// كل سطر يفتح أذكاره، وزر التذكير يفتح صفحة التذكيرات (كلها اختيارية).
class _SunnahCard extends StatelessWidget {
  const _SunnahCard({required this.window});
  final SunnahWindow window;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget row(
      IconData icon,
      String title,
      String value, {
      String? open,
      bool? on,
    }) => ListTile(
      leading: Icon(icon, color: AppColors.accent, size: 28),
      title: Text(
        title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        value,
        style: TextStyle(fontSize: 16, color: AppColors.primaryMid),
      ),
      trailing: on == null
          ? null
          : Icon(
              on ? Icons.notifications_active : Icons.notifications_off,
              color: on ? AppColors.accent : AppColors.textSoft,
            ),
      onTap: open == null ? null : () => AdhkarMenuScreen.open(context, open),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                context.tr('sunnah_times_title'),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            row(
              Icons.light_mode_rounded,
              context.tr('duha'),
              context.tr('sunnah_from_to', {
                'a': context.time(window.duhaStart),
                'b': context.time(window.duhaEnd),
              }),
              open: 'duha',
              on: s.duhaOn,
            ),
            row(
              Icons.nightlight_round,
              context.tr('sunnah_midnight'),
              context.time(window.middleOfNight),
            ),
            row(
              Icons.dark_mode_rounded,
              context.tr('sunnah_last_third'),
              context.tr('sunnah_from_to', {
                'a': context.time(window.lastThird),
                'b': context.time(window.nextFajr),
              }),
              open: 'night',
              on: s.tahajjudOn,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RemindersScreen()),
                ),
                icon: const Icon(Icons.notifications_rounded),
                label: Text(context.tr('sunnah_reminders')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
