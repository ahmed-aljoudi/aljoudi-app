import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/alert_sounds.dart';
import '../../services/notification_service.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// صوت التنبيه لكل صلاة (أذان، نغمة، صوت الجهاز، أو بدون صوت)
class AlertSoundsScreen extends StatelessWidget {
  const AlertSoundsScreen({super.key});

  static String soundName(BuildContext context, String id) {
    final snd = AlertSounds.byId(id);
    return context.isAr ? snd.nameAr : snd.nameEn;
  }

  static Future<String?> pickSound(
    BuildContext context,
    String current, {
    bool allowSilent = true,
  }) {
    final s = AppScope.read(context);
    final options = [
      for (final x in AlertSounds.all)
        if (allowSilent || !x.isSilent) x,
    ];
    return showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final x in options)
              ListTile(
                leading: Icon(
                  x.isSilent
                      ? Icons.notifications_off
                      : x.id == 'vibrate'
                      ? Icons.vibration
                      : x.id.startsWith('adhan_')
                      ? Icons.mosque
                      : Icons.music_note,
                  color: AppColors.primaryMid,
                ),
                title: Text(context.isAr ? x.nameAr : x.nameEn),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!x.isSilent && !kIsWeb)
                      IconButton(
                        tooltip: context.tr('preview_sound'),
                        icon: const Icon(Icons.play_circle_outline),
                        onPressed: () =>
                            NotificationService.showTest(s, soundId: x.id),
                      ),
                    if (x.id == current)
                      Icon(Icons.check_circle, color: AppColors.accent),
                  ],
                ),
                onTap: () => Navigator.pop(ctx, x.id),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('alert_sounds_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
            child: Text(
              context.tr('alert_sounds_intro'),
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (final p in PrayerName.values)
                  if (p.isPrayer)
                    ListTile(
                      leading: Icon(
                        Icons.notifications_active,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        context.prayer(p),
                        style: const TextStyle(fontSize: 19),
                      ),
                      subtitle: Text(soundName(context, s.prayerSound(p.key))),
                      trailing: const GoChevron(),
                      onTap: () async {
                        final id = await pickSound(
                          context,
                          s.prayerSound(p.key),
                        );
                        if (id != null) await s.setPrayerSound(p.key, id);
                      },
                    ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final id = await pickSound(
                        context,
                        s.prayerSound('fajr'),
                      );
                      if (id != null) await s.setAllPrayerSounds(id);
                    },
                    icon: const Icon(Icons.done_all),
                    label: Text(context.tr('same_sound_all')),
                  ),
                ),
              ],
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: Icon(Icons.volume_up, color: AppColors.primary),
              title: Text(context.tr('loud_alerts')),
              subtitle: Text(context.tr('loud_alerts_hint')),
              value: s.loudAlerts,
              onChanged: s.setLoudAlerts,
            ),
          ),
          if (!kIsWeb)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: FilledButton.icon(
                onPressed: () => NotificationService.showTest(s),
                icon: const Icon(Icons.notifications),
                label: Text(context.tr('test_alert')),
              ),
            ),
          if (AlertSounds.adhanVoices.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Text(
                context.tr('adhan_voices_soon'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ),
        ],
      ),
    );
  }
}
