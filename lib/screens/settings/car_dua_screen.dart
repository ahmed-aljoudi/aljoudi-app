import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../adhkar/adhkar_menu_screen.dart';
import 'reminders_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// صفحة دعاء الركوب بالسيارة: شرح بسيط، الزر، الأجهزة، والدعاء نفسه
class CarDuaScreen extends StatelessWidget {
  const CarDuaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final dua = kAdhkar.firstWhere((c) => c.id == 'travel').items.first;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('car_dua_notif'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.directions_car_rounded,
                    color: AppColors.primary,
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr('car_dua_how'),
                      style: const TextStyle(fontSize: 16, height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (SystemService.android)
            const CarDuaCard()
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(context.tr('car_dua_android_only')),
              ),
            ),
          if (SystemService.android)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: OutlinedButton.icon(
                key: const ValueKey('car_dua_test'),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(context.tr('car_dua_test')),
                onPressed: () async {
                  final msg = context.tr('car_dua_test_done');
                  await s.saveCarText();
                  await SystemService.carTest();
                  if (context.mounted) showSnack(context, msg);
                },
              ),
            ),
          SectionTitle(context.tr('car_dua_title'), icon: Icons.menu_book),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    dua.text ?? '',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.9,
                      color: AppColors.text,
                    ),
                  ),
                  if ((dua.source ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      dua.source!,
                      style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextButton.icon(
              icon: const Icon(Icons.luggage_outlined),
              label: Text(context.tr('car_dua_more')),
              onPressed: () => AdhkarMenuScreen.open(context, 'travel'),
            ),
          ),
        ],
      ),
    );
  }
}
