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

  /// شكل الأسطر: ١ زر واحد «ظاهر/مخفي»، ٢ مفتاح، ٣ مفتاح حديث متدرّج. (للمعاينة لحد ما يختار)
  static int look = 1;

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
          _Group(
            children: [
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
            ],
          ),
          SectionTitle(context.tr('home_custom_tiles')),
          _Group(
            children: [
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
    final look = HomeCustomizeScreen.look;
    final soft = shown ? null : AppColors.textSoft;
    final badge = icon == null
        ? null
        : look == 0
        ? Icon(icon, color: shown ? AppColors.primaryMid : AppColors.textSoft)
        : Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: shown
                  ? AppColors.primarySoft
                  : AppColors.textSoft.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              size: 22,
              color: shown ? AppColors.primaryMid : AppColors.textSoft,
            ),
          );
    final titleText = Text(
      title,
      style: TextStyle(
        color: soft,
        fontSize: 17,
        fontWeight: shown ? FontWeight.w600 : FontWeight.w400,
      ),
    );
    final hintText = hint == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              hint!,
              style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
            ),
          );

    // ١: زر واحد يبين الحالة، الضغط يقلبها
    Widget pill() {
      final c = shown ? AppColors.primary : AppColors.textSoft;
      return Material(
        key: ValueKey('home_vis_$id'),
        color: shown ? AppColors.primary : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: c, width: 1.4)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => onChanged(!shown),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  shown
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  size: 18,
                  color: shown ? AppColors.white : c,
                ),
                const SizedBox(width: 6),
                Text(
                  context.tr(shown ? 'home_shown' : 'home_hidden'),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: shown ? AppColors.white : c,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ٢: مفتاح وتحته كلمة الحالة
    Widget sw() => Column(
      key: ValueKey('home_vis_$id'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: shown,
          onChanged: onChanged,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        Text(
          context.tr(shown ? 'home_shown' : 'home_hidden'),
          style: TextStyle(
            fontSize: 12,
            height: 1.0,
            color: shown ? AppColors.primaryMid : AppColors.textSoft,
          ),
        ),
      ],
    );

    // ٣ (و٠): زرّين «إظهار» و«إخفاء»
    Widget twoButtons() => FittedBox(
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
            label: Text(context.tr('home_show'), maxLines: 1, softWrap: false),
          ),
          ButtonSegment(
            value: false,
            icon: const Icon(Icons.visibility_off_rounded, size: 18),
            label: Text(context.tr('home_hide'), maxLines: 1, softWrap: false),
          ),
        ],
        selected: {shown},
        onSelectionChanged: (v) {
          if (v.first != shown) onChanged(v.first);
        },
      ),
    );

    final inline = look != 0;
    return ListTile(
      onTap: () => onChanged(!shown),
      contentPadding: const EdgeInsetsDirectional.only(start: 14, end: 4),
      leading: badge,
      title: titleText,
      subtitle: inline
          ? hintText
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hintText != null) ...[
                    hintText,
                    const SizedBox(height: 6),
                  ],
                  twoButtons(),
                ],
              ),
            ),
      trailing: !inline
          ? trailing
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                look == 1
                    ? pill()
                    : look == 2
                    ? sw()
                    : _TechToggle(
                        key: ValueKey('home_vis_$id'),
                        on: shown,
                        onChanged: onChanged,
                      ),
                if (trailing != null) trailing! else const SizedBox(width: 10),
              ],
            ),
    );
  }
}

/// مجموعة أسطر داخل بطاقة بنفس لون بطاقات التطبيق
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (HomeCustomizeScreen.look == 0) {
      return Column(children: children);
    }
    final deco = AppDeco.surface();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DecoratedBox(
        decoration: deco,
        child: ClipRRect(
          borderRadius: deco.borderRadius as BorderRadius,
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: children),
            ),
          ),
        ),
      ),
    );
  }
}

/// مفتاح حديث: مسار متدرّج بألوان التطبيق، ودائرة بيها عين تتحرك بنعومة،
/// وكلمة الحالة داخل المسار.
class _TechToggle extends StatelessWidget {
  const _TechToggle({super.key, required this.on, required this.onChanged});
  final bool on;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    const d = Duration(milliseconds: 260);
    const w = 104.0, h = 38.0, knob = 30.0;
    return Semantics(
      toggled: on,
      button: true,
      label: context.tr(on ? 'home_shown' : 'home_hidden'),
      child: GestureDetector(
        onTap: () => onChanged(!on),
        child: AnimatedContainer(
          duration: d,
          curve: Curves.easeOutCubic,
          width: w,
          height: h,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(h / 2),
            gradient: on
                ? LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                  )
                : null,
            color: on ? null : AppColors.textSoft.withValues(alpha: 0.16),
            boxShadow: on
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: d,
                curve: Curves.easeOutCubic,
                alignment: on
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    context.tr(on ? 'home_shown' : 'home_hidden'),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: on ? AppColors.white : AppColors.textSoft,
                    ),
                  ),
                ),
              ),
              AnimatedAlign(
                duration: d,
                curve: Curves.easeOutBack,
                alignment: on
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: Container(
                  width: knob,
                  height: knob,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.white,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(
                    on
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                    size: 17,
                    color: on ? AppColors.primary : AppColors.textSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
