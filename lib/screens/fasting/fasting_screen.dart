import 'package:material_ui/material_ui.dart';

import '../../data/fasting_data.dart';
import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/common.dart';
import 'hijri_calendar.dart';
import 'ramadan_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// الصيام المستحب: كل مناسبة ويا حديثها ومصدرها وتذكير اختياري
class FastingScreen extends StatelessWidget {
  const FastingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = PrayerService.now();
    final remind = DateTime(
      2000,
      1,
      1,
      s.fastRemindMinute ~/ 60,
      s.fastRemindMinute % 60,
    );
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('fasting_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              context.tr('fasting_intro'),
              style: const TextStyle(fontSize: 17, height: 1.6),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.nights_stay, color: AppColors.primary),
                  title: Text(context.tr('ramadan_title')),
                  subtitle: Text(context.tr('ramadan_tile_hint')),
                  trailing: const GoChevron(),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RamadanScreen()),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.alarm, color: AppColors.primary),
                  title: Text(context.tr('fast_remind_time')),
                  subtitle: Text(context.tr('fast_remind_time_hint')),
                  trailing: Text(
                    context.time(remind),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryMid,
                    ),
                  ),
                  onTap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: s.fastRemindMinute ~/ 60,
                        minute: s.fastRemindMinute % 60,
                      ),
                    );
                    if (t != null) {
                      s.setRamadan(remindAt: t.hour * 60 + t.minute);
                    }
                  },
                ),
              ],
            ),
          ),
          const HijriMonthCard(),
          const QadaCard(),
          for (final o in kFastOccasions) _OccasionCard(o: o, now: now),
          const SourceNote(textKey: 'hijri_calc_note'),
        ],
      ),
    );
  }
}

class _OccasionCard extends StatelessWidget {
  const _OccasionCard({required this.o, required this.now});
  final FastOccasion o;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final next = o.infoOnly ? null : Fasting.nextDate(o, now, s.hijriOffset);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.name(context.lang),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                if (!o.infoOnly)
                  Switch(
                    value: s.fastReminders.contains(o.key),
                    onChanged: (v) => s.setFastReminder(o.key, v),
                  ),
              ],
            ),
            Text(
              o.when(context.lang),
              style: TextStyle(fontSize: 16, color: AppColors.primaryMid),
            ),
            if (next != null)
              Text(
                context.tr('next_on', {
                  'date':
                      '${Arabic.weekdayFor(next, context.lang)} ${Arabic.gregorianFor(next, context.lang)}',
                }),
                style: TextStyle(fontSize: 15, color: AppColors.textSoft),
              ),
            const SizedBox(height: 8),
            for (final h in o.hadiths) HadithCard(h, inner: true),
          ],
        ),
      ),
    );
  }
}

/// بطاقة حديث: النص العربي دائماً، والمعنى بالإنكليزي للواجهة الإنكليزية، ويا المصدر
class HadithCard extends StatelessWidget {
  const HadithCard(this.h, {super.key, this.inner = false});
  final FastHadith h;
  final bool inner;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '«${h.ar}»',
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTheme.duaFont,
            fontSize: 20,
            height: 1.8,
          ),
        ),
        if (!context.isAr) ...[
          const SizedBox(height: 6),
          Text(
            h.en,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          context.isAr ? h.sourceAr : h.sourceEn,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.textSoft),
        ),
      ],
    );
    if (inner) {
      return Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(14),
        ),
        child: body,
      );
    }
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: body),
    );
  }
}

/// تعديل التاريخ الهجري يوم أو يومين حسب إعلان بلدك
class HijriOffsetTile extends StatelessWidget {
  const HijriOffsetTile({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = Fasting.hijri(PrayerService.now(), s.hijriOffset);
    final sign = s.hijriOffset > 0 ? '+' : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('hijri_adjust'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              context.tr('hijri_adjust_hint'),
              style: TextStyle(fontSize: 15, color: AppColors.textSoft),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: context.tr('a11y_less'),
                  onPressed: s.hijriOffset > -2
                      ? () => s.setHijriOffset(s.hijriOffset - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        context.num('$sign${s.hijriOffset}'),
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (h != null)
                        Text(
                          context.tr('home_hijri_date', {
                            'd': context.num(h.hDay),
                            'm': context.isAr
                                ? h.longMonthName
                                : Arabic.hijriMonthEn(h.hMonth),
                            'y': context.num(h.hYear),
                          }),
                          style: TextStyle(color: AppColors.primaryMid),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: context.tr('a11y_more'),
                  onPressed: s.hijriOffset < 2
                      ? () => s.setHijriOffset(s.hijriOffset + 1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
