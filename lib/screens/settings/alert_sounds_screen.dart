import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import '../../services/alert_sounds.dart';
import '../../services/notification_service.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// صوت التنبيه لكل صلاة (أذان، نغمة، صوت الجهاز، أو بدون صوت)
class AlertSoundsScreen extends StatelessWidget {
  const AlertSoundsScreen({super.key});

  static String soundName(BuildContext context, String id) {
    final snd = AlertSounds.byId(id);
    return context.isAr ? snd.nameAr : snd.nameEn;
  }

  static const _importKey = '__import__';

  /// يختار صوت. إذا اختار "أذان من ملف بموبايلك" نضيفه ونرجّع رقمه الجديد.
  static Future<String?> pickSound(
    BuildContext context,
    String current, {
    bool allowSilent = true,
  }) async {
    final id = await _sheet(context, current, allowSilent: allowSilent);
    if (id != _importKey) return id;
    if (!context.mounted) return null;
    return importAdhan(context);
  }

  /// يسأل عن البداية الهادئة، بعدين يفتح ملفات الموبايل ويحفظ الصوت
  static Future<String?> importAdhan(BuildContext context) async {
    final s = AppScope.read(context);
    final fade = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('custom_adhan_fade_title')),
        content: Text(ctx.tr('custom_adhan_fade_msg')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('custom_adhan_fade_no')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('custom_adhan_fade_yes')),
          ),
        ],
      ),
    );
    if (fade == null || !context.mounted) return null;
    final nav = Navigator.of(context);
    var loading = false;
    try {
      // نفتح ملفات الموبايل، وبعد ما يختار نبيّن "جاري التجهيز"
      final future = SystemService.importAdhan(fade: fade);
      final picked = await Future.any([
        future.then((_) => true),
        Future.delayed(const Duration(milliseconds: 400), () => false),
      ]);
      if (!picked && context.mounted) {
        loading = true;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              content: Row(
                children: [
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: Text(ctx.tr('custom_adhan_working'))),
                ],
              ),
            ),
          ),
        );
      }
      final r = await future;
      if (loading) {
        nav.pop();
        loading = false;
      }
      if (r == null) return null;
      final id = 'custom_${DateTime.now().millisecondsSinceEpoch}';
      await s.addCustomSound(id, r.name, r.uri);
      if (context.mounted) showSnack(context, context.tr('custom_adhan_added'));
      return id;
    } catch (e) {
      if (loading) nav.pop();
      if (context.mounted) {
        showSnack(
          context,
          context.tr(
            e is PlatformException && e.code == 'old_android'
                ? 'custom_adhan_old_android'
                : 'custom_adhan_failed',
          ),
        );
      }
      return null;
    }
  }

  static Future<void> deleteCustom(BuildContext context, AlertSound x) async {
    final s = AppScope.read(context);
    final ok = await confirmDanger(
      context,
      titleKey: 'custom_adhan_delete_title',
      messageKey: 'custom_adhan_delete_msg',
    );
    if (!ok) return;
    await s.removeCustomSound(x.id);
    await SystemService.deleteSound(x.uri!);
  }

  static Future<String?> _sheet(
    BuildContext context,
    String current, {
    bool allowSilent = true,
  }) {
    final s = AppScope.read(context);
    final canImport = SystemService.android;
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
                      : x.id.startsWith('adhan_') || x.isCustom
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
            if (canImport)
              ListTile(
                leading: Icon(Icons.audio_file, color: AppColors.accent),
                title: Text(context.tr('custom_adhan_add')),
                subtitle: Text(context.tr('custom_adhan_add_hint')),
                onTap: () => Navigator.pop(ctx, _importKey),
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
          if (SystemService.android)
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    leading: Icon(Icons.mosque, color: AppColors.primary),
                    title: Text(
                      context.tr('custom_adhan_title'),
                      style: const TextStyle(fontSize: 19),
                    ),
                    subtitle: Text(context.tr('custom_adhan_intro')),
                  ),
                  for (final x in AlertSounds.custom)
                    ListTile(
                      leading: const Icon(Icons.music_note),
                      title: Text(context.isAr ? x.nameAr : x.nameEn),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: context.tr('preview_sound'),
                            icon: const Icon(Icons.play_circle_outline),
                            onPressed: () =>
                                NotificationService.showTest(s, soundId: x.id),
                          ),
                          IconButton(
                            tooltip: context.tr('custom_adhan_delete_title'),
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => deleteCustom(context, x),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: OutlinedButton.icon(
                      onPressed: () => importAdhan(context),
                      icon: const Icon(Icons.audio_file),
                      label: Text(context.tr('custom_adhan_add')),
                    ),
                  ),
                ],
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
