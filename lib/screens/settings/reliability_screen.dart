import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// تأكد إن الأذان يوصل بوقته حتى لو الجهاز مقفول
class ReliabilityScreen extends StatefulWidget {
  const ReliabilityScreen({super.key});
  @override
  State<ReliabilityScreen> createState() => _ReliabilityScreenState();
}

class _ReliabilityScreenState extends State<ReliabilityScreen>
    with WidgetsBindingObserver {
  (bool, bool)? _st;
  String _brand = 'other';
  bool? _battery; // بدون قيود؟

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
    // لما يرجع من إعدادات الجهاز نحدّث الحالة
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    (bool, bool) st;
    try {
      st = await NotificationService.status();
    } catch (_) {
      st = (false, false);
    }
    final maker = await SystemService.manufacturer();
    final battery = await SystemService.batteryUnrestricted();
    if (mounted) {
      setState(() {
        _st = st;
        _brand = SystemService.brandKey(maker);
        _battery = battery;
      });
    }
  }

  Widget _row(bool ok, String titleKey, String hintKey, VoidCallback? fix) {
    return ListTile(
      leading: Icon(
        ok ? Icons.check_circle : Icons.error_outline,
        color: ok
            ? (AppColors.dark
                  ? const Color(0xFF7CC47F)
                  : const Color(0xFF2E7D32))
            : AppColors.danger,
        size: 30,
      ),
      title: Text(context.tr(titleKey), style: const TextStyle(fontSize: 18)),
      subtitle: Text(context.tr(hintKey)),
      trailing: ok || fix == null
          ? null
          : FilledButton(onPressed: fix, child: Text(context.tr('allow'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final st = _st;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('reliability_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              context.tr('reliability_intro'),
              style: const TextStyle(fontSize: 17, height: 1.6),
            ),
          ),
          if (st == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Card(
              child: Column(
                children: [
                  _row(st.$1, 'rel_notifs', 'rel_notifs_hint', () async {
                    await NotificationService.requestPermissions();
                    await NotificationService.reschedule(s);
                    _check();
                  }),
                  if (android) ...[
                    const Divider(height: 1),
                    _row(st.$2, 'rel_exact', 'rel_exact_hint', () async {
                      await NotificationService.requestExact();
                      await NotificationService.reschedule(s);
                      _check();
                    }),
                  ],
                ],
              ),
            ),
          if (android) ...[
            SectionTitle(context.tr('rel_battery'), icon: Icons.battery_alert),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_battery != null)
                      _row(
                        _battery!,
                        _battery! ? 'rel_battery_ok' : 'rel_battery_limited',
                        'rel_battery_hint',
                        SystemService.openBatterySettings,
                      ),
                    if (_brand != 'other') ...[
                      Text(
                        context.tr('rel_your_phone'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('rel_brand_$_brand'),
                        style: const TextStyle(fontSize: 16, height: 1.7),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Text(
                      context.tr('rel_battery_body'),
                      style: const TextStyle(fontSize: 16, height: 1.7),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: SystemService.openBatterySettings,
                      icon: const Icon(Icons.battery_charging_full),
                      label: Text(context.tr('rel_open_battery')),
                    ),
                    if (SystemService.hasAutostart(_brand)) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: SystemService.openAutostart,
                        icon: const Icon(Icons.play_circle_outline),
                        label: Text(context.tr('rel_open_autostart')),
                      ),
                    ],
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => Geolocator.openAppSettings(),
                      icon: const Icon(Icons.settings_applications),
                      label: Text(context.tr('rel_open_app_settings')),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SectionTitle(context.tr('rel_test_title'), icon: Icons.alarm_on),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('rel_test_body'),
                    style: const TextStyle(fontSize: 16, height: 1.7),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      final at = await NotificationService.scheduleTest(s);
                      if (!context.mounted || at == null) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 8),
                          content: Text(context.tr('rel_test_later_done')),
                        ),
                      );
                    },
                    icon: const Icon(Icons.timer),
                    label: Text(context.tr('rel_test_later')),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => NotificationService.showTest(s),
                    icon: const Icon(Icons.notifications),
                    label: Text(context.tr('st_test_notif')),
                  ),
                  if (android) ...[
                    const SizedBox(height: 10),
                    Text(
                      context.tr('rel_auto_refresh'),
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textSoft,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة صغيرة بالرئيسية تطلع بس إذا شي ناقص (إذن، توقيت دقيق، بطارية)
/// حتى الأذان يرن دائماً والموبايل مسكّر. اختيارية: "لاحقاً" أو "لا تذكّرني".
class ReliabilityNudge extends StatefulWidget {
  const ReliabilityNudge({super.key});
  @override
  State<ReliabilityNudge> createState() => _ReliabilityNudgeState();
}

class _ReliabilityNudgeState extends State<ReliabilityNudge>
    with WidgetsBindingObserver {
  bool _needed = false;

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
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    bool needed;
    try {
      final st = await NotificationService.status();
      final battery = await SystemService.batteryUnrestricted();
      needed = !st.$1 || !st.$2 || battery == false;
    } catch (_) {
      return; // ما نگدر نعرف: ما نطلّع البطاقة
    }
    if (mounted && needed != _needed) setState(() => _needed = needed);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final after = s.reliabilityNudgeAfter;
    final hidden =
        after < 0 ||
        (after > 0 && DateTime.now().millisecondsSinceEpoch < after);
    if (!_needed || hidden) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 2),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr('nudge_title'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('nudge_body'),
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                TextButton(
                  onPressed: () => s.hideReliabilityNudge(),
                  child: Text(context.tr('nudge_never')),
                ),
                TextButton(
                  onPressed: () => s.hideReliabilityNudge(days: 7),
                  child: Text(context.tr('nudge_later')),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ReliabilityScreen(),
                    ),
                  ),
                  child: Text(context.tr('nudge_fix')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
