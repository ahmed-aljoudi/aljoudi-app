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
            _ShowHideTile(
              key: ValueKey('home_card_$c'),
              id: 'card_$c',
              title: context.tr('home_$c'),
              shown: !s.homeHidden.contains(c),
              onChanged: (_) => s.toggleHomeHidden(c),
            ),
          _ShowHideTile(
            key: const ValueKey('home_card_heart'),
            id: 'card_heart',
            title: context.tr('heart_title'),
            hint: context.tr('heart_switch_hint'),
            shown: s.heartOn,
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
                _ShowHideTile(
                  key: ValueKey('home_tile_${tiles[i].id}'),
                  id: 'tile_${tiles[i].id}',
                  icon: tiles[i].icon,
                  title: context.tr(tiles[i].labelKey),
                  shown: main.contains(tiles[i].id),
                  onChanged: (_) =>
                      s.toggleHomeMain(tiles[i].id, kHomeMainDefault),
                  trailing: ReorderableDragStartListener(
                    index: i,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle_rounded),
                    ),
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

/// سطر قسم أو بطاقة بزرّين واضحين «إظهار» و«إخفاء» (أحمد ٣١ ك١:
/// «خلي تعديل بيها اظهار او إخفاء»). الضغط على السطر نفسه يقلب الحالة.
class _ShowHideTile extends StatelessWidget {
  const _ShowHideTile({
    super.key,
    required this.id,
    required this.title,
    required this.shown,
    required this.onChanged,
    this.icon,
    this.hint,
    this.trailing,
  });

  final String id;
  final String title;
  final String? hint;
  final IconData? icon;
  final bool shown;
  final ValueChanged<bool> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final soft = shown ? null : AppColors.textSoft;
    return ListTile(
      onTap: () => onChanged(!shown),
      leading: icon == null
          ? null
          : Icon(
              icon,
              color: shown ? AppColors.primaryMid : AppColors.textSoft,
            ),
      title: Text(title, style: TextStyle(color: soft)),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hint != null) ...[Text(hint!), const SizedBox(height: 6)],
            // بأصغر تلفون الزر يصغر شوية بدل ما تنكسر الكلمة لسطرين
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: SegmentedButton<bool>(
                key: ValueKey('home_vis_$id'),
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                segments: [
                  ButtonSegment(
                    value: true,
                    icon: const Icon(Icons.visibility_rounded, size: 18),
                    label: Text(
                      context.tr('home_show'),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                  ButtonSegment(
                    value: false,
                    icon: const Icon(Icons.visibility_off_rounded, size: 18),
                    label: Text(
                      context.tr('home_hide'),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ],
                selected: {shown},
                onSelectionChanged: (v) {
                  if (v.first != shown) onChanged(v.first);
                },
              ),
            ),
          ],
        ),
      ),
      trailing: trailing,
    );
  }
}
