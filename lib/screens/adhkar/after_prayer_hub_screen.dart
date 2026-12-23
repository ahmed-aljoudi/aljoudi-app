import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/scene_art.dart';
import '../prayer_tasbeeh_screen.dart';
import 'adhkar_list_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «أذكار بعد الصلاة»: صفحة وحدة بيها التسبيح وأذكار كل صلاة من الخمس،
/// ويم كل صلاة شكد خلصت اليوم وعلامة ✓ إذا كملتها. العداد يرجع صفر كل يوم.
class AfterPrayerHubScreen extends StatefulWidget {
  const AfterPrayerHubScreen({super.key});

  static const prayerNames = {
    'after_fajr': 'prayer_fajr',
    'after_dhuhr': 'prayer_dhuhr',
    'after_asr': 'prayer_asr',
    'after_maghrib': 'prayer_maghrib',
    'after_isha': 'prayer_isha',
  };

  /// كم ذكر خلص اليوم من أذكار هالصلاة، ومن كم
  static (int, int) progressOf(SettingsService s, AdhkarCategory c) {
    final p = s.adhkarProgress(c.id);
    var done = 0;
    for (var i = 0; i < c.items.length; i++) {
      if ((p[i] ?? 0) >= c.items[i].count) done++;
    }
    return (done, c.items.length);
  }

  @override
  State<AfterPrayerHubScreen> createState() => _AfterPrayerHubScreenState();
}

class _AfterPrayerHubScreenState extends State<AfterPrayerHubScreen> {
  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    // نرجع نحسب الإنجاز بعد ما يرجع من القسم
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('adhkar_hub_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 20),
        children: [
          _Tile(
            key: const Key('hub_tasbeeh'),
            scene: sceneFor('after_dhuhr'),
            title: context.tr('adhkar_quick_after_prayer'),
            subtitle: context.tr('adhkar_hub_tasbeeh_sub'),
            onTap: () => _push(const PrayerTasbeehScreen()),
          ),
          for (final id in kAfterPrayerIds)
            if (adhkarById(id) case final c?)
              Builder(
                builder: (context) {
                  final (done, total) = AfterPrayerHubScreen.progressOf(s, c);
                  final all = total > 0 && done >= total;
                  return _Tile(
                    key: Key('hub_$id'),
                    scene: sceneFor(id),
                    title: c.titleFor(context.isAr),
                    subtitle: all
                        ? context.tr('adhkar_hub_done_today')
                        : context.tr('adhkar_progress', {
                            'done': context.num(done),
                            'total': context.num(total),
                          }),
                    progress: total == 0 ? null : done / total,
                    done: all,
                    onTap: () {
                      s.setLastAdhkarId(id);
                      _push(AdhkarListScreen(category: c));
                    },
                  );
                },
              ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.scene,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.progress,
    this.done = false,
  });
  final Scene scene;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final double? progress;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: done ? AppColors.primarySoft : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 56,
                child: SceneArt(scene, radius: 12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 15, color: AppColors.textSoft),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          color: AppColors.accent,
                          backgroundColor: AppColors.accentSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              done
                  ? Icon(
                      Icons.check_circle_rounded,
                      key: const Key('hub_done_mark'),
                      color: AppColors.accent,
                      size: 30,
                    )
                  : GoChevron(color: AppColors.accent),
            ],
          ),
        ),
      ),
    );
  }
}
