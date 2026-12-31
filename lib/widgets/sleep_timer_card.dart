import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/player_service.dart';
import '../services/sleep_timer.dart';
import '../theme/app_theme.dart';

/// بطاقة مؤقت النوم بقسم «صوت فقط»: تطلع بس والصوت شغّال، والأصل
/// «بلا مؤقت» فما يتغيّر شي إلا إذا اختار.
class SleepTimerCard extends StatelessWidget {
  const SleepTimerCard({super.key});

  static String _clock(BuildContext context, Duration d) {
    final m = d.inMinutes;
    final sec = d.inSeconds % 60;
    return '${context.num(m)}:${context.num(sec).padLeft(2, context.num(0))}';
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<NowPlaying?>(
      valueListenable: PlayerService.now,
      builder: (context, np, _) {
        if (np == null || np.isLive) return const SizedBox.shrink();
        return ValueListenableBuilder<int?>(
          valueListenable: SleepTimer.choice,
          builder: (context, choice, _) => Card(
            key: const ValueKey('sleep_card'),
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.bedtime_rounded, color: AppColors.primaryMid),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr('sleep_title'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in SleepTimer.kMinutes)
                        ChoiceChip(
                          key: ValueKey('sleep_$m'),
                          label: Text(
                            context.tr('minutes_n', {'n': context.num(m)}),
                          ),
                          selected: choice == m,
                          onSelected: (_) => SleepTimer.start(m),
                        ),
                      if (SleepTimer.canEndOfSurah || choice == -1)
                        ChoiceChip(
                          key: const ValueKey('sleep_end'),
                          label: Text(context.tr('sleep_end_surah')),
                          selected: choice == -1,
                          onSelected: (_) => SleepTimer.startEndOfSurah(),
                        ),
                      ChoiceChip(
                        key: const ValueKey('sleep_off'),
                        label: Text(context.tr('sleep_off')),
                        selected: choice == null,
                        onSelected: (_) => SleepTimer.cancel(),
                      ),
                    ],
                  ),
                  if (choice != null) ...[
                    const SizedBox(height: 8),
                    ValueListenableBuilder<Duration?>(
                      valueListenable: SleepTimer.left,
                      builder: (context, left, _) => Text(
                        choice == -1
                            ? context.tr('sleep_end_hint')
                            : context.tr('sleep_left', {
                                't': _clock(context, left ?? Duration.zero),
                              }),
                        key: const ValueKey('sleep_left'),
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
