import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/fasting_data.dart';
import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';

/// التقويم الهجري بقسم الصيام: شهر كامل، وعليه الأيام البيض وعرفة وعاشوراء
/// ورمضان والعيدين، واليوم اللي الشخص صامه (تطوع أو قضاء). كله اختياري
/// ومحفوظ على الموبايل بس.
class HijriMonthCard extends StatefulWidget {
  const HijriMonthCard({super.key});

  @override
  State<HijriMonthCard> createState() => _HijriMonthCardState();
}

/// ألوان المناسبات بالتقويم
class HcalColors {
  HcalColors._();
  static const white = Color(0xFFE2B45C);
  static const big = Color(0xFF6FB7A8); // عرفة وعاشوراء
  static const ramadan = Color(0xFF8E7CC3);
  static const eid = Color(0xFFD98C9A);
  static const fasted = Color(0xFF1E9E63);
}

class _HijriMonthCardState extends State<HijriMonthCard> {
  int? _y, _m;

  /// أول يوم ميلادي للشهر الهجري (y, m) حسب تعديل المستخدم
  static DateTime? monthStart(int y, int m, int offset) {
    DateTime base;
    try {
      base = HijriCalendar()
          .hijriToGregorian(y, m, 1)
          .subtract(Duration(days: offset));
    } catch (_) {
      return null;
    }
    for (var d = -3; d <= 3; d++) {
      final day = DateTime(base.year, base.month, base.day + d);
      final h = Fasting.hijri(day, offset);
      if (h != null && h.hYear == y && h.hMonth == m && h.hDay == 1) return day;
    }
    return null;
  }

  static List<DateTime> monthDays(DateTime start, int offset) {
    final h0 = Fasting.hijri(start, offset);
    final out = <DateTime>[];
    for (var i = 0; i < 31; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      final h = Fasting.hijri(d, offset);
      if (h == null || h.hMonth != h0?.hMonth) break;
      out.add(d);
    }
    return out;
  }

  void _move(int by) {
    var m = _m! + by, y = _y!;
    if (m < 1) {
      m = 12;
      y--;
    } else if (m > 12) {
      m = 1;
      y++;
    }
    setState(() {
      _y = y;
      _m = m;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final today = PrayerService.now();
    final t0 = DateTime(today.year, today.month, today.day);
    final ht = Fasting.hijri(t0, s.hijriOffset);
    if (ht == null) return const SizedBox.shrink();
    _y ??= ht.hYear;
    _m ??= ht.hMonth;
    final start = monthStart(_y!, _m!, s.hijriOffset);
    if (start == null) return const SizedBox.shrink();
    final days = monthDays(start, s.hijriOffset);
    final h1 = Fasting.hijri(start, s.hijriOffset)!;
    final ar = context.isAr;
    final title =
        '${ar ? h1.longMonthName : Arabic.hijriMonthEn(h1.hMonth)} ${context.num(h1.hYear)}';
    // الأسبوع يبدي من السبت
    final lead = (start.weekday + 1) % 7; // السبت = ٠
    final names = context.tr('hcal_days').split(',');
    final fasted = days
        .where((d) => s.fastLog.containsKey(SettingsService.dayKey(d)))
        .length;
    return Card(
      key: const Key('hijri_calendar'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('hcal_prev'),
                  tooltip: context.tr('hcal_prev'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => _move(-1),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        context.tr('hcal_title'),
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSoft,
                        ),
                      ),
                      Text(
                        title,
                        key: const Key('hcal_month'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const Key('hcal_next'),
                  tooltip: context.tr('hcal_next'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => _move(1),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Directionality(
              textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
              child: GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 0.82,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                children: [
                  for (final n in names)
                    Center(
                      child: Text(
                        n,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ),
                  for (var i = 0; i < lead; i++) const SizedBox.shrink(),
                  for (final d in days) _DayCell(day: d, today: t0),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                _Legend(HcalColors.white, 'hcal_white'),
                _Legend(HcalColors.big, 'hcal_big'),
                _Legend(HcalColors.ramadan, 'hcal_ramadan'),
                _Legend(HcalColors.eid, 'hcal_eid'),
                _Legend(HcalColors.fasted, 'hcal_fasted'),
              ],
            ),
            if (fasted > 0) ...[
              const SizedBox(height: 6),
              Text(
                context.tr('hcal_fasted_n', {'n': context.num(fasted)}),
                key: const Key('hcal_fasted_n'),
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSoft),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              context.tr('hcal_tap_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// نوع اليوم بالتقويم (لون الخلفية)
Color? hcalColor(HijriCalendar h) {
  if (Fasting.forbidden(h)) return HcalColors.eid;
  if (h.hMonth == 9) return HcalColors.ramadan;
  if (h.hMonth == 12 && h.hDay == 9) return HcalColors.big;
  if (h.hMonth == 1 && (h.hDay == 9 || h.hDay == 10)) return HcalColors.big;
  if (h.hDay >= 13 && h.hDay <= 15) return HcalColors.white;
  return null;
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.today});
  final DateTime day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = Fasting.hijri(day, s.hijriOffset)!;
    final c = hcalColor(h);
    final mark = s.fastLog[SettingsService.dayKey(day)];
    final isToday = day == today;
    return InkWell(
      key: Key('hcal_day_${h.hDay}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => _openDay(context, day, h),
      child: Container(
        decoration: BoxDecoration(
          color: c?.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
          border: isToday
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.num(h.hDay),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      context.num(day.day),
                      style: TextStyle(fontSize: 11, color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
            ),
            if (mark != null)
              PositionedDirectional(
                top: 2,
                end: 2,
                child: Icon(
                  mark == 'q'
                      ? Icons.replay_circle_filled_rounded
                      : Icons.check_circle_rounded,
                  size: 14,
                  color: HcalColors.fasted,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openDay(BuildContext context, DateTime day, HijriCalendar h) {
    final s = AppScope.of(context);
    final lang = context.lang;
    final occ = [
      if (h.hMonth == 9) context.tr('hcal_ramadan'),
      if (Fasting.forbidden(h)) context.tr('hcal_eid'),
      for (final o in Fasting.occasionsOn(day, s.hijriOffset)) o.name(lang),
    ];
    final mark = s.fastLog[SettingsService.dayKey(day)];
    final can = !Fasting.forbidden(h);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          key: const Key('hcal_day_sheet'),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${Arabic.weekdayFor(day, lang)} ${Arabic.gregorianFor(day, lang)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${context.num(h.hDay)} ${context.isAr ? h.longMonthName : Arabic.hijriMonthEn(h.hMonth)} ${context.num(h.hYear)}',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSoft),
              ),
              const SizedBox(height: 8),
              for (final o in occ)
                Text('• $o', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 10),
              if (can) ...[
                _MarkButton(
                  keyName: 'fast_mark_v',
                  icon: Icons.check_circle_rounded,
                  on: mark == 'v',
                  onTap: () {
                    s.setFastDay(day, mark == 'v' ? null : 'v');
                    Navigator.pop(ctx);
                  },
                ),
                _MarkButton(
                  keyName: 'fast_mark_q',
                  icon: Icons.replay_circle_filled_rounded,
                  on: mark == 'q',
                  onTap: () {
                    s.setFastDay(day, mark == 'q' ? null : 'q');
                    Navigator.pop(ctx);
                  },
                ),
              ] else
                Text(
                  context.tr('hcal_no_fast'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSoft),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarkButton extends StatelessWidget {
  const _MarkButton({
    required this.keyName,
    required this.icon,
    required this.on,
    required this.onTap,
  });
  final String keyName;
  final IconData icon;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: on
        ? FilledButton.icon(
            key: Key(keyName),
            icon: Icon(icon),
            label: Text(
              context.tr('fast_mark_clear_of', {'x': context.tr(keyName)}),
            ),
            onPressed: onTap,
          )
        : OutlinedButton.icon(
            key: Key(keyName),
            icon: Icon(icon),
            label: Text(context.tr(keyName)),
            onPressed: onTap,
          ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend(this.c, this.k);
  final Color c;
  final String k;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: c.withValues(alpha: k == 'hcal_fasted' ? 1 : 0.5),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 4),
      Flexible(
        child: Text(context.tr(k), style: const TextStyle(fontSize: 13)),
      ),
    ],
  );
}

/// أيام القضاء: الشخص يكتب كم يوم عليه، وكل يوم يعلّمه قضاء ينقص
class QadaCard extends StatelessWidget {
  const QadaCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Card(
      key: const Key('qada_card'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('qada_title'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    context.tr('qada_hint'),
                    style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('qada_minus'),
              tooltip: context.tr('a11y_less'),
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: s.qadaOwed > 0
                  ? () => s.setQadaOwed(s.qadaOwed - 1)
                  : null,
            ),
            Text(
              context.num(s.qadaOwed),
              key: const Key('qada_n'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            IconButton(
              key: const Key('qada_plus'),
              tooltip: context.tr('a11y_more'),
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => s.setQadaOwed(s.qadaOwed + 1),
            ),
          ],
        ),
      ),
    );
  }
}
