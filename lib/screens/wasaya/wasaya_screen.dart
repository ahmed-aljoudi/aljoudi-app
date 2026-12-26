import 'package:material_ui/material_ui.dart';

import '../../data/wasaya.dart';
import '../../l10n/strings.dart';
import '../../services/share_service.dart';
import '../../theme/app_theme.dart';
import '../prayers/prayer_types_screen.dart' show PrayerProofView;
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «وصايا نبوية»: بطاقات تنفتح، وكل نص بمصدره
class WasayaScreen extends StatelessWidget {
  const WasayaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('home_wasaya'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        children: [
          for (final w in kWasaya)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                key: ValueKey('was_${w.id}'),
                leading: Icon(w.icon, color: AppColors.accent, size: 28),
                title: Text(
                  context.tr(w.titleKey),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  context.tr(w.descKey),
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
                childrenPadding: const EdgeInsets.only(bottom: 10),
                children: [
                  if (w.items.isNotEmpty)
                    _Items(
                      title: context.tr('was_commanded'),
                      items: w.items,
                      color: AppColors.primary,
                    ),
                  if (w.items2.isNotEmpty)
                    _Items(
                      title: context.tr('was_forbidden'),
                      items: w.items2,
                      color: AppColors.accent,
                    ),
                  for (final p in w.proofs)
                    GestureDetector(
                      onLongPress: () => ShareService.shareText(
                        context,
                        p.text,
                        reference: p.source,
                      ),
                      child: Stack(
                        children: [
                          PrayerProofView(p),
                          PositionedDirectional(
                            end: 6,
                            top: 0,
                            child: IconButton(
                              tooltip: context.tr('share'),
                              icon: Icon(
                                Icons.share_rounded,
                                size: 20,
                                color: AppColors.textSoft,
                              ),
                              onPressed: () => ShareService.shareText(
                                context,
                                p.text,
                                reference: p.source,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              context.tr('was_share_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _Items extends StatelessWidget {
  const _Items({required this.title, required this.items, required this.color});
  final String title;
  final List<(IconData, String)> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (icon, label) in items)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: .35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20, color: color),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
