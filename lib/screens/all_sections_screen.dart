import 'package:material_ui/material_ui.dart';

import '../data/home_tiles.dart';
import '../l10n/strings.dart';
import '../services/settings_service.dart';
import '../widgets/app_bar.dart';
import '../widgets/common.dart';
import '../widgets/mini_player.dart';

/// «كل الأقسام»: باقي أقسام الرئيسية اللي مو من الـ٩ (ما ننحذف شي).
/// يقدر يحط أي قسم بالرئيسية من زر القلم.
class AllSectionsScreen extends StatelessWidget {
  const AllSectionsScreen({
    super.key,
    required this.tiles,
    required this.onOpen,
  });

  final List<HomeTileDef> tiles;
  final void Function(String id) onOpen;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final bigText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final cols = s.homeColsSet ? s.homeCols : (bigText ? 2 : s.homeCols);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('home_all_sections'))),
      body: GridView.count(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        crossAxisCount: cols,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: cols == 4 ? 0.82 : 0.95,
        children: [
          for (final t in tiles)
            BigTile(
              key: ValueKey('all_tile_${t.id}'),
              icon: t.icon,
              label: context.tr(t.labelKey),
              onTap: () => onOpen(t.id),
            ),
        ],
      ),
    );
  }
}
