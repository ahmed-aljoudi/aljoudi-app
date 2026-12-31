import 'package:material_ui/material_ui.dart';

import '../../data/home_tiles.dart';
import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// تخصيص الرئيسية: يخفي أو يرجّع أي قسم أو بطاقة، يرتّبها، ويختار كم مربع بالسطر
class HomeCustomizeScreen extends StatelessWidget {
  const HomeCustomizeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final tiles = orderedHomeTiles(s.homeOrder);
    final main = (s.homeMain ?? kHomeMainDefault).toSet();
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('home_custom_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: Text(
              context.tr('home_custom_hint2'),
              style: TextStyle(fontSize: 15, color: AppColors.textSoft),
            ),
          ),
          SectionTitle(context.tr('home_custom_cols')),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final c in const [2, 3, 4])
                ChoiceChip(
                  label: Text(context.num(c)),
                  selected: s.homeCols == c,
                  onSelected: (_) => s.setHomeCols(c),
                ),
            ],
          ),
          SectionTitle(context.tr('home_custom_cards')),
          for (final c in kHomeCards)
            SwitchListTile(
              key: ValueKey('home_card_$c'),
              title: Text(context.tr('home_$c')),
              value: !s.homeHidden.contains(c),
              onChanged: (_) => s.toggleHomeHidden(c),
            ),
          SwitchListTile(
            key: const ValueKey('home_card_heart'),
            title: Text(context.tr('heart_title')),
            subtitle: Text(context.tr('heart_switch_hint')),
            value: s.heartOn,
            onChanged: s.setHeartOn,
          ),
          SectionTitle(context.tr('home_custom_tiles')),
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) {
              final ids = [for (final t in tiles) t.id];
              final id = ids.removeAt(from);
              ids.insert(to, id);
              s.setHomeOrder(ids);
            },
            children: [
              for (var i = 0; i < tiles.length; i++)
                ListTile(
                  key: ValueKey('home_tile_${tiles[i].id}'),
                  leading: Icon(tiles[i].icon, color: AppColors.primaryMid),
                  title: Text(context.tr(tiles[i].labelKey)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: main.contains(tiles[i].id),
                        onChanged: (_) =>
                            s.toggleHomeMain(tiles[i].id, kHomeMainDefault),
                      ),
                      ReorderableDragStartListener(
                        index: i,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt_rounded),
              label: Text(context.tr('home_custom_reset')),
              onPressed: () async {
                final ok = await confirmAction(
                  context,
                  title: context.tr('home_custom_reset'),
                  message: context.tr('home_custom_reset_q'),
                );
                if (ok) await s.resetHome();
              },
            ),
          ),
        ],
      ),
    );
  }
}
