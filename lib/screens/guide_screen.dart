import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

/// سؤال من دليل الاستخدام: أيقونته، ومفتاح السؤال وخطواته
class GuideItem {
  final String id;
  final IconData icon;
  const GuideItem(this.id, this.icon);
}

const List<GuideItem> kGuideItems = [
  GuideItem('adhan', Icons.notifications_active_rounded),
  GuideItem('voice', Icons.record_voice_over_rounded),
  GuideItem('qibla', Icons.explore_rounded),
  GuideItem('stop', Icons.bookmark_added_rounded),
  GuideItem('listen', Icons.headphones_rounded),
  GuideItem('auto', Icons.auto_stories_rounded),
  GuideItem('tasbeeh', Icons.radio_button_checked),
  GuideItem('goals', Icons.task_alt_rounded),
  GuideItem('look', Icons.palette_rounded),
];

/// دليل الاستخدام: كل سؤال ينفتح على خطوات مرقّمة، كل خطوة بدائرة رقمها
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key, this.openFirst = false});

  /// للمعاينة بس: يفتح أول سؤال
  final bool openFirst;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('guide_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              context.tr('guide_intro'),
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          for (final (i, g) in kGuideItems.indexed)
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                initiallyExpanded: openFirst && i == 0,
                shape: const Border(),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Icon(g.icon, color: AppColors.primary),
                ),
                title: Text(
                  context.tr('guide_${g.id}_q'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [
                  for (final (n, step)
                      in context.tr('guide_${g.id}_s').split('\n').indexed)
                    _Step(n: n + 1, text: step),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          child: Text(
            context.num(n),
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 16, height: 1.6)),
        ),
      ],
    ),
  );
}
