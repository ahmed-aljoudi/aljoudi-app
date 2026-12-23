import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../settings_screen.dart' show pickOption;
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// الصامت التلقائي وقت الصلاة: اختياري، الموبايل يصير اهتزاز أو صامت
/// بعد الأذان بشوية، ويرجع طبيعي وحده.
class SilentScreen extends StatefulWidget {
  const SilentScreen({super.key});

  @override
  State<SilentScreen> createState() => _SilentScreenState();
}

class _SilentScreenState extends State<SilentScreen>
    with WidgetsBindingObserver {
  static const List<int> _extraChoices = [5, 10, 15, 20, 30, 45, 60];
  bool _dnd = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final v = await SystemService.dndAccess();
    if (mounted) setState(() => _dnd = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    String mins(int n) => context.tr('minutes_n', {'n': context.num(n)});
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('silent_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: Text(
              context.tr('silent_intro'),
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: Icon(
                Icons.notifications_paused_rounded,
                color: AppColors.primary,
              ),
              title: Text(
                context.tr('silent_switch'),
                style: const TextStyle(fontSize: 19),
              ),
              value: s.silentOn,
              onChanged: s.setSilentOn,
            ),
          ),
          if (s.silentOn) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('silent_which'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final p in PrayerName.values)
                          if (p.isPrayer)
                            FilterChip(
                              label: Text(context.prayer(p)),
                              selected: s.silentPrayers.contains(p.key),
                              onSelected: (_) => s.toggleSilentPrayer(p.key),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // كل صلاة: هزاز من الأذان لحد ما تمر هاي الدقايق بعد الإقامة
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.timelapse_rounded,
                      color: AppColors.primaryMid,
                    ),
                    title: Text(
                      context.tr('silent_after_iqama'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (final p in PrayerName.values)
                    if (p.isPrayer && s.silentPrayers.contains(p.key)) ...[
                      const Divider(height: 1),
                      ListTile(
                        key: Key('silent_extra_${p.key}'),
                        title: Text(
                          context.prayer(p),
                          style: const TextStyle(fontSize: 19),
                        ),
                        subtitle: Text(
                          context.tr('silent_window', {
                            'n': context.num(s.silentExtra(p.key)),
                            'iq': context.num(s.iqamaAfter(p.key)),
                            'total': context.num(s.silentTotal(p.key)),
                          }),
                        ),
                        trailing: const GoChevron(),
                        onTap: () async {
                          final cur = s.silentExtra(p.key);
                          final opts = {..._extraChoices, cur}.toList()..sort();
                          final i = await pickOption(
                            context,
                            '${context.tr('silent_after_iqama')}: ${context.prayer(p)}',
                            [for (final o in opts) mins(o)],
                            opts.indexOf(cur),
                          );
                          if (i != null) {
                            await s.setSilentAfterIqama(p.key, opts[i]);
                          }
                        },
                      ),
                    ],
                ],
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr('silent_mode'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'vibrate',
                          icon: const Icon(Icons.vibration_rounded),
                          label: Text(context.tr('silent_vibrate')),
                        ),
                        ButtonSegment(
                          value: 'silent',
                          icon: const Icon(Icons.volume_off_rounded),
                          label: Text(context.tr('silent_full')),
                        ),
                      ],
                      selected: {s.silentMode},
                      onSelectionChanged: (v) => s.setSilentMode(v.first),
                    ),
                    if (s.silentMode == 'silent' && !_dnd) ...[
                      const SizedBox(height: 10),
                      Text(
                        context.tr('silent_dnd_needed'),
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSoft,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: SystemService.openDndSettings,
                        icon: const Icon(Icons.do_not_disturb_on_outlined),
                        label: Text(context.tr('silent_dnd_open')),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
              child: Text(
                context.tr('silent_note'),
                style: TextStyle(fontSize: 15, color: AppColors.textSoft),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
