import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../theme/app_theme.dart';
import '../../utils/arabic.dart';
import 'adhkar_list_screen.dart';

class AdhkarMenuScreen extends StatelessWidget {
  const AdhkarMenuScreen({super.key});

  static const _icons = {
    'morning': Icons.wb_sunny_rounded,
    'evening': Icons.nights_stay_rounded,
    'after_prayer': Icons.mosque_rounded,
    'sleep': Icons.bedtime_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأذكار')),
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
                        backgroundColor: AppColors.green,
                        child: Icon(
                          _icons[c.id],
                          color: AppColors.gold,
                          size: 34,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.title,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.green,
                              ),
                            ),
                            Text(
                              c.subtitle,
                              style: const TextStyle(
                                fontSize: 17,
                                color: AppColors.textSoft,
                              ),
                            ),
                            Text(
                              '${Arabic.digits(c.items.length)} ذكر',
                              style: const TextStyle(
                                fontSize: 16,
                                color: AppColors.gold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_back_ios_new,
                        color: AppColors.gold,
                      ),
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
