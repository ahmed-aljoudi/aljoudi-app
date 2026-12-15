import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/fasting_data.dart';
import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import '../../widgets/common.dart';
import 'fasting_screen.dart';

/// رمضان: السحور والإفطار، جدول الشهر، الأحاديث والأدعية، والتذكيرات
class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});
  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = PrayerService.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = Fasting.ramadanStart(today, s.hijriOffset);
    final days = start == null
        ? const <DateTime>[]
        : Fasting.ramadanDays(start, s.hijriOffset);
    final inRamadan = Fasting.isRamadan(today, s.hijriOffset);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('ramadan_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          _Header(inRamadan: inRamadan, start: start, now: now),
          SectionTitle(
            context.tr('ramadan_reminders'),
            icon: Icons.notifications_active,
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.free_breakfast_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('suhoor_reminder')),
                  subtitle: Text(
                    context.tr('suhoor_reminder_hint', {
                      'n': context.num(s.suhoorMinutes),
                    }),
                  ),
                  value: s.suhoorOn,
                  onChanged: (v) => s.setRamadan(suhoor: v),
                ),
                if (s.suhoorOn)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final m in const [20, 30, 45, 60, 90])
                          ChoiceChip(
                            label: Text(
                              context.tr('minutes_n', {'n': context.num(m)}),
                            ),
                            selected: s.suhoorMinutes == m,
                            onSelected: (_) => s.setRamadan(suhoorMin: m),
                          ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.restaurant_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('iftar_reminder')),
                  subtitle: Text(context.tr('iftar_reminder_hint')),
                  value: s.iftarOn,
                  onChanged: (v) => s.setRamadan(iftar: v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.nights_stay_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('qadr_reminder')),
                  subtitle: Text(context.tr('qadr_reminder_hint')),
                  value: s.qadrOn,
                  onChanged: (v) => s.setRamadan(qadr: v),
                ),
              ],
            ),
          ),
          SectionTitle(context.tr('ramadan_hadiths'), icon: Icons.auto_awesome),
          for (final h in kRamadanHadiths) HadithCard(h),
          SectionTitle(context.tr('iftar_dua'), icon: Icons.volunteer_activism),
          const HadithCard(kIftarDua),
          SectionTitle(context.tr('qadr_dua'), icon: Icons.star_rounded),
          const HadithCard(kQadrDua),
          if (days.isNotEmpty) ...[
            SectionTitle(
              context.tr('ramadan_table'),
              icon: Icons.calendar_month,
            ),
            _Table(days: days, today: today),
          ],
          const HijriOffsetTile(),
          const SourceNote(textKey: 'hijri_calc_note'),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.inRamadan,
    required this.start,
    required this.now,
  });
  final bool inRamadan;
  final DateTime? start;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final today = DateTime(now.year, now.month, now.day);
    final white = TextStyle(color: AppColors.white, fontSize: 18);
    final children = <Widget>[];
    if (inRamadan) {
      final h = Fasting.hijri(today, s.hijriOffset)!;
      final times = PrayerService.forDate(today, s).times;
      final fajr = times[PrayerName.fajr]!;
      final maghrib = times[PrayerName.maghrib]!;
      // قبل الفجر: باقي على الإمساك. بعده: باقي على الإفطار.
      final beforeFajr = now.isBefore(fajr);
      final target = beforeFajr ? fajr : maghrib;
      children.addAll([
        Text(
          context.tr('ramadan_day', {'n': context.num(h.hDay)}),
          style: TextStyle(
            color: AppColors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _TimeBox(
              label: context.tr('suhoor_ends'),
              time: context.time(fajr),
            ),
            _TimeBox(
              label: context.tr('iftar_time'),
              time: context.time(maghrib),
            ),
          ],
        ),
        if (now.isBefore(maghrib)) ...[
          const SizedBox(height: 12),
          Text(
            context.tr(beforeFajr ? 'left_to_imsak' : 'left_to_iftar'),
            style: white,
          ),
          Text(
            Arabic.countdown(
              target.difference(now),
              arabicDigits: context.isAr,
            ),
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 40,
              fontWeight: FontWeight.w700,
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(context.tr('fast_accepted'), style: white),
          ),
      ]);
    } else if (start != null) {
      final left = start!.difference(today).inDays;
      children.addAll([
        Text(
          context.tr('ramadan_in_days', {'n': context.num(left)}),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.tr('ramadan_starts_on', {
            'date': Arabic.gregorianFor(start!, context.lang),
          }),
          textAlign: TextAlign.center,
          style: white,
        ),
      ]);
    } else {
      children.add(Text(context.tr('ramadan_unknown'), style: white));
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryMid],
        ),
        border: Border.all(color: AppColors.accent, width: 1.2),
      ),
      child: Column(children: children),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({required this.label, required this.time});
  final String label;
  final String time;
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.onColorSoft, fontSize: 16),
        ),
        Text(
          time,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.days, required this.today});
  final List<DateTime> days;
  final DateTime today;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final head = TextStyle(
      fontWeight: FontWeight.w700,
      color: AppColors.primary,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(context.tr('table_day'), style: head),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(context.tr('table_date'), style: head),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(context.tr('suhoor_ends'), style: head),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(context.tr('iftar_time'), style: head),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < days.length; i++)
              Builder(
                builder: (context) {
                  final d = days[i];
                  final t = PrayerService.forDate(d, s).times;
                  final isToday = d == today;
                  return Container(
                    color: isToday ? AppColors.accentSoft : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(flex: 2, child: Text(context.num(i + 1))),
                        Expanded(
                          flex: 3,
                          child: Text(
                            context.isAr
                                ? '${Arabic.digits(d.day)}/${Arabic.digits(d.month)}'
                                : '${d.day}/${d.month}',
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(context.time(t[PrayerName.fajr]!)),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(context.time(t[PrayerName.maghrib]!)),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
