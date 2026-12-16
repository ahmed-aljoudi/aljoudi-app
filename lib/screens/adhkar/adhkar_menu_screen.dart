import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'adhkar_list_screen.dart';

/// قائمة أقسام الأذكار، مقسّمة مجموعات: اليوم والليلة، الصلاة، المناسبات، الأدعية.
class AdhkarMenuScreen extends StatelessWidget {
  const AdhkarMenuScreen({super.key});

  static const _icons = {
    'morning': Icons.wb_sunny_rounded,
    'evening': Icons.nights_stay_rounded,
    'waking': Icons.alarm_on_rounded,
    'sleep': Icons.bedtime_rounded,
    'fajr': Icons.wb_twilight_rounded,
    'adhan': Icons.campaign_rounded,
    'wudu': Icons.water_drop_rounded,
    'mosque': Icons.mosque_rounded,
    'in_prayer': Icons.self_improvement_rounded,
    'after_prayer': Icons.mosque_rounded,
    'after_fajr_maghrib': Icons.brightness_6_rounded,
    'duha': Icons.light_mode_rounded,
    'night': Icons.dark_mode_rounded,
    'travel': Icons.directions_car_rounded,
    'home': Icons.home_rounded,
    'food': Icons.restaurant_rounded,
    'weather': Icons.thunderstorm_rounded,
    'sick': Icons.healing_rounded,
    'occasions': Icons.people_alt_rounded,
    'distress': Icons.favorite_rounded,
    'istighfar': Icons.spa_rounded,
    'tasbih': Icons.auto_awesome_rounded,
    'salawat': Icons.brightness_7_rounded,
    'istikhara': Icons.alt_route_rounded,
  };

  static const _groupKeys = {
    AdhkarGroup.day: 'adhkar_g_day',
    AdhkarGroup.prayer: 'adhkar_g_prayer',
    AdhkarGroup.life: 'adhkar_g_life',
    AdhkarGroup.duas: 'adhkar_g_duas',
  };

  static void open(BuildContext context, String id) {
    final c = kAdhkar.where((c) => c.id == id);
    if (c.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdhkarListScreen(category: c.first)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('adhkar_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          for (final g in AdhkarGroup.values) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 6),
              child: Text(
                context.tr(_groupKeys[g]!),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSoft,
                ),
              ),
            ),
            for (final c in kAdhkar.where((c) => c.group == g))
              _CategoryCard(category: c, icon: _icons[c.id]),
          ],
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.icon});
  final AdhkarCategory category;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final n = c.items.length + c.more.length;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AdhkarListScreen(category: c)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary,
                child: Icon(
                  icon ?? Icons.menu_book_rounded,
                  color: AppColors.accent,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.titleFor(context.isAr),
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      c.subtitleFor(context.isAr),
                      style: TextStyle(fontSize: 16, color: AppColors.textSoft),
                    ),
                    Text(
                      context.tr('adhkar_count', {'n': context.num(n)}),
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              GoChevron(color: AppColors.accent),
            ],
          ),
        ),
      ),
    );
  }
}
