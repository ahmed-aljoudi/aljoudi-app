import 'package:material_ui/material_ui.dart';

import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';
import 'settings_screen.dart';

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
      appBar: AppBar(title: const Text('مواقيت الصلاة')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.location_on,
                color: AppColors.gold,
                size: 30,
              ),
              title: Text(
                '${s.city.name} — ${s.methodName}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'العصر: ${s.hanafiAsr ? 'حنفي' : 'الجمهور'}  •  التنبيه قبل الأذان بـ ${Arabic.digits(s.minutesBefore)} دقائق',
                style: const TextStyle(fontSize: 15),
              ),
              trailing: const Icon(Icons.edit, color: AppColors.green),
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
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
    return Card(
      color: isToday ? AppColors.goldLight : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${isToday ? 'اليوم - ' : ''}${Arabic.weekday(day.date)} ${Arabic.gregorian(day.date)}',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.green,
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
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.goldLight),
                    ),
                    child: Column(
                      children: [
                        Text(
                          p.ar,
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColors.textSoft,
                          ),
                        ),
                        Text(
                          Arabic.time12(day.times[p]!),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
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
