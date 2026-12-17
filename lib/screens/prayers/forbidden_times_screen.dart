import 'package:material_ui/material_ui.dart';

import '../../data/prayer_types.dart';
import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import 'prayer_types_screen.dart';

/// أوقات النهي عن صلاة النافلة لليوم: بعد صلاة الفجر لحد ارتفاع الشمس،
/// ووقت الاستواء قبل الظهر، وبعد صلاة العصر لحد المغرب.
class ForbiddenWindows {
  final DateTime sunrise;
  final DateTime riseEnd; // الشروق + ربع ساعة تقريباً
  final DateTime zenithStart; // قبل الظهر بعشر دقائق تقريباً
  final DateTime dhuhr;
  final DateTime maghrib;
  const ForbiddenWindows({
    required this.sunrise,
    required this.riseEnd,
    required this.zenithStart,
    required this.dhuhr,
    required this.maghrib,
  });

  static ForbiddenWindows today(SettingsService s) {
    final n = PrayerService.now();
    final day = DateTime(n.year, n.month, n.day);
    final t = PrayerService.forDate(day, s).times;
    final w = PrayerService.sunnahFor(day, s);
    return ForbiddenWindows(
      sunrise: t[PrayerName.sunrise]!,
      riseEnd: w.duhaStart,
      zenithStart: w.duhaEnd,
      dhuhr: t[PrayerName.dhuhr]!,
      maghrib: t[PrayerName.maghrib]!,
    );
  }
}

/// السطور الثلاثة (تنستعمل هنا وبصفحة المواقيت)
List<Widget> forbiddenRows(BuildContext context, ForbiddenWindows w) {
  Widget row(IconData icon, String title, String value) => ListTile(
    leading: Icon(icon, color: AppColors.accent, size: 26),
    title: Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      value,
      style: TextStyle(fontSize: 15, color: AppColors.primaryMid),
    ),
  );
  return [
    row(
      Icons.wb_twilight_rounded,
      context.tr('fb_after_fajr'),
      context.tr('fb_until', {'t': context.time(w.riseEnd)}),
    ),
    row(
      Icons.wb_sunny_rounded,
      context.tr('fb_zenith'),
      context.tr('fb_from_to', {
        'a': context.time(w.zenithStart),
        'b': context.time(w.dhuhr),
      }),
    ),
    row(
      Icons.wb_twilight,
      context.tr('fb_after_asr'),
      context.tr('fb_until', {'t': context.time(w.maghrib)}),
    ),
  ];
}

class ForbiddenTimesScreen extends StatelessWidget {
  const ForbiddenTimesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final w = ForbiddenWindows.today(s);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('fb_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Text(
              context.tr('fb_intro'),
              style: const TextStyle(fontSize: 16, height: 1.6),
            ),
          ),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Text(
                    context.tr('fb_today'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                ...forbiddenRows(context, w),
                SwitchListTile(
                  key: const ValueKey('fb_show'),
                  title: Text(context.tr('fb_show')),
                  value: s.forbiddenOn,
                  onChanged: s.setForbidden,
                ),
              ],
            ),
          ),
          for (final p in kForbiddenProofs) PrayerProofView(p),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 2),
            child: Text(
              context.tr('fb_fard'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          const PrayerProofView(kForbiddenFardProof),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Text(
              context.tr('fb_approx'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}
