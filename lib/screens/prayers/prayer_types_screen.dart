import 'package:material_ui/material_ui.dart';

import '../../data/prayer_types.dart';
import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../adhkar/adhkar_menu_screen.dart';
import '../friday/friday_screen.dart';
import 'forbidden_times_screen.dart';

/// «أنواع الصلوات»: بطاقة لكل صلاة (متى، كم ركعة)، وتنفتح على دليلها ومصدره.
class PrayerTypesScreen extends StatelessWidget {
  const PrayerTypesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('pt_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Card(
            child: ListTile(
              key: const ValueKey('pt_forbidden'),
              leading: Icon(
                Icons.do_not_disturb_on_outlined,
                color: AppColors.accent,
                size: 30,
              ),
              title: Text(
                context.tr('fb_title'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(context.tr('fb_sub')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ForbiddenTimesScreen()),
              ),
            ),
          ),
          for (final g in kPrayerGroups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
              child: Text(
                context.tr(g.titleKey),
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  for (final p in g.items) _PrayerTile(type: p),
                  if (g.proof != null)
                    ExpansionTile(
                      leading: const Icon(Icons.menu_book_rounded),
                      title: Text(context.tr('pt_proof')),
                      children: [PrayerProofView(g.proof!)],
                    ),
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: Text(
              context.tr('pt_note'),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({required this.type});
  final PrayerType type;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final actions = <Widget>[];
    switch (type.action) {
      case PrayerAction.friday:
        actions.add(
          TextButton.icon(
            key: const ValueKey('pt_act_friday'),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const FridayScreen())),
            icon: const Icon(Icons.event_note_rounded),
            label: Text(context.tr('pt_act_friday')),
          ),
        );
      case PrayerAction.duha:
        actions
          ..add(
            SwitchListTile(
              key: const ValueKey('pt_duha_remind'),
              title: Text(context.tr('pt_duha_remind')),
              value: s.duhaOn,
              onChanged: (v) => s.setExtras(duha: v),
            ),
          )
          ..add(
            TextButton.icon(
              onPressed: () => AdhkarMenuScreen.open(context, 'duha'),
              icon: const Icon(Icons.menu_book_rounded),
              label: Text(context.tr('pt_act_duha')),
            ),
          );
      case PrayerAction.night:
        actions.add(
          TextButton.icon(
            onPressed: () => AdhkarMenuScreen.open(context, 'night'),
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(context.tr('pt_act_night')),
          ),
        );
      case PrayerAction.istikhara:
        actions.add(
          TextButton.icon(
            onPressed: () => AdhkarMenuScreen.open(context, 'istikhara'),
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(context.tr('pt_act_istikhara')),
          ),
        );
      case PrayerAction.fajr:
        actions.add(
          TextButton.icon(
            key: const ValueKey('pt_act_fajr'),
            onPressed: () => AdhkarMenuScreen.open(context, 'fajr'),
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(context.tr('pt_act_fajr')),
          ),
        );
      case null:
        break;
    }
    final tile = ListTile(
      leading: Icon(type.icon, color: AppColors.accent, size: 28),
      title: Text(
        context.tr(type.titleKey),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        context.tr(type.descKey),
        style: const TextStyle(fontSize: 15, height: 1.5),
      ),
    );
    if (type.proofs.isEmpty && actions.isEmpty) {
      return KeyedSubtree(key: ValueKey('pt_${type.id}'), child: tile);
    }
    return ExpansionTile(
      key: ValueKey('pt_${type.id}'),
      leading: Icon(type.icon, color: AppColors.accent, size: 28),
      title: Text(
        context.tr(type.titleKey),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        context.tr(type.descKey),
        style: const TextStyle(fontSize: 15, height: 1.5),
      ),
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [for (final p in type.proofs) PrayerProofView(p), ...actions],
    );
  }
}

/// الدليل: نص الحديث بين «» أو وصف مختصر، وتحته المصدر
class PrayerProofView extends StatelessWidget {
  const PrayerProofView(this.proof, {super.key});
  final PrayerProof proof;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: .05),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              proof.quote ? '«${proof.text}»' : proof.text,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 17,
                height: 1.8,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              proof.source,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 13, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}
