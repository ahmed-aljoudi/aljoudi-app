import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../settings_screen.dart' show pickOption;

/// الصامت التلقائي وقت الصلاة: اختياري، الموبايل يصير اهتزاز أو صامت
/// بعد الأذان بشوية، ويرجع طبيعي وحده.
class SilentScreen extends StatefulWidget {
  const SilentScreen({super.key});

  @override
  State<SilentScreen> createState() => _SilentScreenState();
}

class _SilentScreenState extends State<SilentScreen>
    with WidgetsBindingObserver {
  static const List<int> _afterChoices = [2, 5, 10, 15];
  static const List<int> _forChoices = [15, 20, 30, 45, 60];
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
      appBar: AppBar(title: Text(context.tr('silent_title'))),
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
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.schedule_rounded,
                      color: AppColors.primaryMid,
                    ),
                    title: Text(
                      context.tr('silent_after'),
                      style: const TextStyle(fontSize: 19),
                    ),
                    subtitle: Text(mins(s.silentAfter)),
                    trailing: const GoChevron(),
                    onTap: () async {
                      final i = await pickOption(
                        context,
                        context.tr('silent_after'),
                        [for (final o in _afterChoices) mins(o)],
                        _afterChoices.indexOf(s.silentAfter),
                      );
                      if (i != null) await s.setSilentAfter(_afterChoices[i]);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.timelapse_rounded,
                      color: AppColors.primaryMid,
                    ),
                    title: Text(
                      context.tr('silent_for'),
                      style: const TextStyle(fontSize: 19),
                    ),
                    subtitle: Text(mins(s.silentFor)),
                    trailing: const GoChevron(),
                    onTap: () async {
                      final i = await pickOption(
                        context,
                        context.tr('silent_for'),
                        [for (final o in _forChoices) mins(o)],
                        _forChoices.indexOf(s.silentFor),
                      );
                      if (i != null) await s.setSilentFor(_forChoices[i]);
                    },
                  ),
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
