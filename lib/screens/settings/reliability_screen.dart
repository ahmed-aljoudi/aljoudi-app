import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/notification_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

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
    final st = await NotificationService.status();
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
      appBar: AppBar(title: Text(context.tr('reliability_title'))),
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
          Padding(
            padding: const EdgeInsets.all(14),
            child: OutlinedButton.icon(
              onPressed: () => NotificationService.showTest(s),
              icon: const Icon(Icons.notifications),
              label: Text(context.tr('st_test_notif')),
            ),
          ),
        ],
      ),
    );
  }
}
