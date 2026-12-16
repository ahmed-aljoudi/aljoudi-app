import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'adhkar_list_screen.dart';

class AdhkarMenuScreen extends StatelessWidget {
  const AdhkarMenuScreen({super.key});

  static const _icons = {
    'morning': Icons.wb_sunny_rounded,
    'evening': Icons.nights_stay_rounded,
    'after_prayer': Icons.mosque_rounded,
    'sleep': Icons.bedtime_rounded,
    'travel': Icons.directions_car_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('adhkar_title'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
          for (final c in kAdhkar)
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AdhkarListScreen(category: c),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          _icons[c.id],
                          color: AppColors.accent,
                          size: 34,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.titleFor(context.isAr),
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              c.subtitleFor(context.isAr),
                              style: TextStyle(
                                fontSize: 17,
                                color: AppColors.textSoft,
                              ),
                            ),
                            Text(
                              context.tr('adhkar_count', {
                                'n': context.num(c.items.length),
                              }),
                              style: TextStyle(
                                fontSize: 16,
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
            ),
        ],
      ),
    );
  }
}
