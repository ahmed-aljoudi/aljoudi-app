import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/media_config.dart';
import '../../l10n/strings.dart';
import '../../services/adhan_downloads.dart';
import '../../services/alert_sounds.dart';
import '../../services/feel_service.dart';
import '../../services/notification_service.dart';
import '../../services/player_service.dart';
import '../../services/prayer_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// صوت التنبيه لكل صلاة (أذان، نغمة، صوت الجهاز، أو بدون صوت)
class AlertSoundsScreen extends StatelessWidget {
  const AlertSoundsScreen({super.key, this.prayer});

  /// الصلاة اللي انضغط اسمها بالرئيسية: سطرها يطلع مميّز (أحمد ٢٧ ك١)
  final String? prayer;

  static String soundName(BuildContext context, String id) {
    final snd = AlertSounds.byId(id);
    return context.isAr ? snd.nameAr : snd.nameEn;
  }

  static const _importKey = '__import__';

  /// يختار صوت. إذا اختار "أذان من ملف بموبايلك" نضيفه ونرجّع رقمه الجديد.
  /// [forPrayer]: 'fajr' يبيّن أذانات الفجر، وغيره (أو null) يخفيها.
  static Future<String?> pickSound(
    BuildContext context,
    String current, {
    bool allowSilent = true,
    String? forPrayer,
  }) async {
    final id = await _sheet(
      context,
      current,
      allowSilent: allowSilent,
      fajr: forPrayer == 'fajr',
    );
    if (id != _importKey) return id;
    if (!context.mounted) return null;
    final added = await importAdhan(context);
    // أذان فجر انضاف من مكان مو للفجر: ينحفظ للفجر بس
    if (added != null &&
        forPrayer != 'fajr' &&
        AlertSounds.byId(added).fajrOnly) {
      if (context.mounted) {
        showSnack(context, context.tr('custom_adhan_fajr_saved'));
      }
      return null;
    }
    return added;
  }

  /// يسأل عن البداية الهادئة، بعدين يفتح ملفات الموبايل ويحفظ الصوت
  /// يسأل: تريد بداية الأذان هادئة تعلى تدريجي؟ (null = لغى)
  static Future<bool?> askFade(BuildContext context) => showDialog<bool>(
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

  static const takbeerId = 'custom_takbeer';

  /// صوت قصير «الله أكبر الله أكبر» من الأذان الهادئ، ينضاف للأصوات مثل أي صوت
  static Future<void> addTakbeer(BuildContext context) async {
    final s = AppScope.read(context);
    final nav = Navigator.of(context);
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
    final uri = await SystemService.makeTakbeer();
    nav.pop();
    if (!context.mounted) return;
    if (uri == null) {
      showSnack(context, context.tr('takbeer_failed'));
      return;
    }
    await s.addCustomSound(takbeerId, context.tr('takbeer_name'), uri);
    if (context.mounted) showSnack(context, context.tr('takbeer_added'));
  }

  static Future<String?> importAdhan(BuildContext context) async {
    final s = AppScope.read(context);
    final fade = await askFade(context);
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
      if (r == null || r.items.isEmpty) return null;
      final stamp = DateTime.now().millisecondsSinceEpoch;
      String? first;
      String? firstAny;
      var low = false;
      for (var i = 0; i < r.items.length; i++) {
        final x = r.items[i];
        final id = 'custom_${stamp + i}';
        // الاسم من المكتوب داخل الملف (اسم المؤذن)، وأذان الفجر يتعلّم للفجر بس
        final tag = AlertSounds.nameFromTags(
          title: x.title,
          artist: x.artist,
          fileName: x.name,
        );
        await s.addCustomSound(id, tag.name, x.uri, fajrOnly: tag.fajr);
        firstAny ??= id;
        if (!tag.fajr) first ??= id;
        low = low || x.low;
      }
      if (context.mounted) {
        final n = r.items.length;
        showSnack(
          context,
          (n > 1
                  ? context
                        .tr('custom_adhan_added_many')
                        .replaceAll('{n}', '$n')
                  : context.tr(
                      low ? 'custom_adhan_added_low' : 'custom_adhan_added',
                    )) +
              (r.failed > 0
                  ? context
                        .tr('custom_adhan_some_failed')
                        .replaceAll('{f}', '${r.failed}')
                  : ''),
        );
      }
      return first ?? firstAny;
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

  /// يغيّر اسم الصوت (إذا الاسم المكتوب بالملف مو صحيح)
  static Future<void> _rename(BuildContext context, AlertSound x) async {
    final s = AppScope.read(context);
    final c = s.customSounds.firstWhere(
      (m) => m['id'] == x.id,
      orElse: () => const {},
    );
    final ctl = TextEditingController(text: c['name'] ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('custom_adhan_rename')),
        content: TextField(controller: ctl, autofocus: true, maxLength: 40),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctl.text),
            child: Text(ctx.tr('save')),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (name != null && name.trim().isNotEmpty) {
      await s.renameCustomSound(x.id, name);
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
    bool fajr = false,
  }) {
    final canImport = SystemService.android;
    final options = [
      for (final x in AlertSounds.all)
        if ((allowSilent || !x.isSilent) && (fajr || !x.fajrOnly)) x,
    ];
    // أذانات الفجر (بيها «الصلاة خير من النوم») تبيّن بآخر القائمة لباقي
    // الصلوات، بس ما تنختار: تطلع رسالة «للفجر فقط» (أحمد ١ ك٢ ٢٠٢٧)
    final fajrOnlyShown = [
      if (!fajr)
        for (final x in AlertSounds.all)
          if (x.fajrOnly) x,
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
                      SoundPreviewButton(soundId: x.id),
                    if (x.id == current)
                      Icon(Icons.check_circle, color: AppColors.accent),
                  ],
                ),
                onTap: () => Navigator.pop(ctx, x.id),
              ),
            for (final x in fajrOnlyShown)
              ListTile(
                key: ValueKey('sound_fajr_only_${x.id}'),
                leading: Icon(Icons.wb_twilight, color: AppColors.textSoft),
                title: Text(
                  context.isAr ? x.nameAr : x.nameEn,
                  style: TextStyle(color: AppColors.textSoft),
                ),
                subtitle: Text(context.tr('custom_adhan_fajr_only')),
                trailing: kIsWeb ? null : SoundPreviewButton(soundId: x.id),
                onTap: () => showDialog<void>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    content: Text(d.tr('fajr_only_refuse')),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(d),
                        child: Text(d.tr('dl_adhan_close')),
                      ),
                    ],
                  ),
                ),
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
    ).whenComplete(SystemService.stopPreview);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return _StopPreviewOnExit(
      child: Scaffold(
        bottomNavigationBar: const PlayerBar(),
        appBar: JAppBar(title: Text(context.tr('alert_sounds_title'))),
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
            const _VolumeCard(),
            Card(
              child: Column(
                children: [
                  for (final p in PrayerName.values)
                    if (p.isPrayer)
                      ListTile(
                        key: Key('sound_row_${p.key}'),
                        selected: p.key == prayer,
                        selectedTileColor: AppColors.accentSoft,
                        // ٢٨ ك١ (أحمد «إي شيله»): الكتم بجرس الرئيسية بس،
                        // وهنا يبقى «صامت» و«هزاز» بالاختيار.
                        title: Text(
                          context.prayer(p),
                          style: const TextStyle(fontSize: 19),
                        ),
                        subtitle: Text(
                          s.isPrayerMuted(p.key)
                              ? soundName(context, 'vibrate')
                              : soundName(context, s.prayerSound(p.key)),
                        ),
                        trailing: const GoChevron(),
                        onTap: () async {
                          final id = await pickSound(
                            context,
                            s.prayerSound(p.key),
                            forPrayer: p.key,
                          );
                          if (id == null) return;
                          await s.setPrayerSound(p.key, id);
                          // الجرس انشال من هنا: اختيار صوت يرجّع الصلاة المكتومة
                          // بجرس الرئيسية حتى ينسمع الصوت اللي اختاره
                          if (!AlertSounds.byId(id).noSound &&
                              s.isPrayerMuted(p.key)) {
                            await s.setPrayerMuted(p.key, false);
                          }
                        },
                      ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final id = await pickSound(
                          context,
                          s.prayerSound('dhuhr'),
                          forPrayer: 'all',
                        );
                        if (id == null) return;
                        await s.setAllPrayerSounds(id);
                        final snd = AlertSounds.byId(id);
                        if (!snd.noSound) {
                          for (final k in kPrayerKeys) {
                            if (snd.fajrOnly && k != 'fajr') continue;
                            if (s.isPrayerMuted(k)) {
                              await s.setPrayerMuted(k, false);
                            }
                          }
                        }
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
                    // أصوات المستخدم، وأي أذان منزّل قديم انشال من القائمة (حتى يكدر يمسحه)
                    for (final x in AlertSounds.custom)
                      if (!x.id.startsWith('dl_') ||
                          MediaConfig.downloadableAdhan(x.id.substring(3)) ==
                              null)
                        ListTile(
                          leading: const Icon(Icons.music_note),
                          title: Text(context.isAr ? x.nameAr : x.nameEn),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SoundPreviewButton(soundId: x.id),
                              IconButton(
                                key: ValueKey('sound_delete_${x.id}'),
                                tooltip: context.tr(
                                  'custom_adhan_delete_title',
                                ),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.danger,
                                ),
                                onPressed: () => deleteCustom(context, x),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (v) async {
                                  if (v == 'fajr') {
                                    await s.setCustomFajrOnly(
                                      x.id,
                                      !x.fajrOnly,
                                    );
                                  } else if (v == 'rename') {
                                    await _rename(context, x);
                                  }
                                },
                                itemBuilder: (ctx) => [
                                  CheckedPopupMenuItem(
                                    value: 'fajr',
                                    checked: x.fajrOnly,
                                    child: Text(
                                      ctx.tr('custom_adhan_fajr_only'),
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text(ctx.tr('custom_adhan_rename')),
                                  ),
                                ],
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
                    if (!s.customSounds.any((c) => c['id'] == takbeerId) &&
                        !AlertSounds.missingBuiltIn.contains('adhan_builtin'))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: OutlinedButton.icon(
                          key: const ValueKey('takbeer_add'),
                          onPressed: () => addTakbeer(context),
                          icon: const Icon(Icons.campaign_outlined),
                          label: Text(context.tr('takbeer_add')),
                        ),
                      ),
                  ],
                ),
              ),
            if (!kIsWeb) const _BuiltInSoundsCard(),
            if (SystemService.android &&
                MediaConfig.downloadableAdhans.isNotEmpty)
              const _DownloadableAdhans(),
            if (AlertSounds.adhanVoices.isEmpty &&
                MediaConfig.downloadableAdhans.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Text(
                  context.tr('adhan_voices_soon'),
                  style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// أذانات تنزل بضغطة: اسمعها، نزّل اللي يعجبك، وبعدها تشتغل بدون نت
class _DownloadableAdhans extends StatelessWidget {
  const _DownloadableAdhans();

  /// ضغطة وحدة: ينزل الأذان (بدايته هادئة وتعلى بالتدريج) ويتخزّن
  /// بالموبايل، وبعدها نسأله إذا يريده لكل الصلوات.
  Future<void> _download(BuildContext context, DownloadableAdhan a) async {
    final s = AppScope.read(context);
    await PlayerService.stop();
    final ok = await AdhanDownloads.download(s, a, fade: true);
    if (!context.mounted) return;
    if (!ok) {
      showSnack(context, context.tr('dl_adhan_failed'));
      return;
    }
    // أذان الفجر يصلح للفجر بس (أحمد ٢٧ ك١: «اذان الفجر خلي خاص... للفجر»)
    final fajr = AlertSounds.isFajrText(a.id);
    final all = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(a.title(ctx.isAr)),
        content: Text(ctx.tr(fajr ? 'dl_adhan_use_fajr' : 'dl_adhan_use_all')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('dl_adhan_use_later')),
          ),
          FilledButton(
            key: const ValueKey('dl_adhan_use_all'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              ctx.tr(fajr ? 'dl_adhan_use_fajr_yes' : 'dl_adhan_use_all_yes'),
            ),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (all == true) {
      if (fajr) {
        await s.setPrayerSound('fajr', a.soundId);
      } else {
        await s.setAllPrayerSounds(a.soundId);
      }
      if (context.mounted) {
        showSnack(
          context,
          context.tr(fajr ? 'dl_adhan_set_fajr' : 'dl_adhan_set_all'),
        );
      }
    } else {
      showSnack(context, context.tr('dl_adhan_done'));
    }
  }

  void _info(BuildContext context, DownloadableAdhan a) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(a.title(ctx.isAr)),
        content: SelectableText(
          '${ctx.tr('dl_adhan_credit')}: ${a.credit}\n'
          '${ctx.tr('dl_adhan_license')}: ${a.license}\n'
          '${ctx.tr('dl_adhan_source')}: ${a.sourcePage}\n\n'
          '${ctx.tr('dl_adhan_changes')}',
          style: const TextStyle(fontSize: 15, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('dl_adhan_close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Card(
      child: ValueListenableBuilder<Map<String, double>>(
        valueListenable: AdhanDownloads.progress,
        builder: (context, prog, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(
                Icons.download_for_offline,
                color: AppColors.primary,
              ),
              title: Text(
                context.tr('dl_adhan_title'),
                style: const TextStyle(fontSize: 19),
              ),
              subtitle: Text(context.tr('dl_adhan_intro')),
            ),
            for (final a in MediaConfig.downloadableAdhans)
              _row(context, s, a, prog[a.id]),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    SettingsService s,
    DownloadableAdhan a,
    double? p,
  ) {
    final done = AdhanDownloads.isDownloaded(s, a);
    final size = context.tr('dl_adhan_size', {
      'n': context.num(a.sizeMb.toStringAsFixed(1)),
    });
    Widget trailing;
    if (p != null) {
      trailing = SizedBox(
        width: 30,
        height: 30,
        child: CircularProgressIndicator(
          strokeWidth: 3,
          value: p < 0 ? null : p,
        ),
      );
    } else if (done) {
      final snd = AlertSounds.byId(a.soundId);
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SoundPreviewButton(soundId: a.soundId),
          IconButton(
            key: ValueKey('dl_adhan_delete_${a.id}'),
            tooltip: context.tr('custom_adhan_delete_title'),
            icon: Icon(Icons.delete_outline_rounded, color: AppColors.danger),
            onPressed: () => AlertSoundsScreen.deleteCustom(context, snd),
          ),
        ],
      );
    } else {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // اسمعه قبل ما تنزله (يحتاج نت)
          IconButton(
            tooltip: context.tr('preview_sound'),
            icon: const Icon(Icons.play_circle_outline),
            onPressed: () =>
                PlayerService.playUrl(a.url, a.title(context.isAr)),
          ),
          IconButton.filledTonal(
            key: ValueKey('dl_adhan_get_${a.id}'),
            tooltip: context.tr('dl_adhan_get'),
            onPressed: () => _download(context, a),
            icon: const Icon(Icons.download),
          ),
        ],
      );
    }
    return ListTile(
      leading: Icon(
        done ? Icons.check_circle : Icons.mosque,
        color: done ? AppColors.accent : AppColors.primaryMid,
      ),
      title: Text(a.title(context.isAr)),
      subtitle: Text(
        p == null
            ? '${context.num(a.minutes)} • $size'
                  '${AlertSounds.isFajrText(a.id) ? ' • ${context.tr('custom_adhan_fajr_only')}' : ''}'
                  '${done ? ' • ${context.tr('dl_adhan_ready')}' : ''}'
            : context.tr(p < 0 ? 'custom_adhan_working' : 'dl_adhan_loading', {
                'n': context.num((p * 100).round()),
              }),
      ),
      trailing: trailing,
      onLongPress: () => _info(context, a),
      onTap: () => _info(context, a),
    );
  }
}

/// الصوت داخل التطبيق: الأذان والقرآن، كل واحد لحاله وبعيد عن صوت الموبايل
class _VolumeCard extends StatelessWidget {
  const _VolumeCard();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    String pct(double v) => '${context.num((v * 100).round())}%';
    Widget row(
      Key key,
      IconData icon,
      String title,
      double value,
      ValueChanged<double> onEnd,
    ) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          SizedBox(width: 92, child: Text(title)),
          Expanded(
            child: _VolumeSlider(key: key, value: value, onEnd: onEnd),
          ),
          SizedBox(
            width: 44,
            child: Text(pct(value), textAlign: TextAlign.end),
          ),
        ],
      ),
    );
    return Card(
      key: const Key('volume_card'),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12, top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                context.tr('volume_title'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            row(
              const Key('volume_adhan'),
              Icons.campaign_rounded,
              context.tr('volume_adhan'),
              s.adhanVolume,
              (v) => s.setVolumes(adhan: v),
            ),
            row(
              const Key('volume_quran'),
              Icons.menu_book_rounded,
              context.tr('volume_quran'),
              s.quranVolume,
              (v) {
                PlayerService.player.setVolume(v);
                s.setVolumes(quran: v);
              },
            ),
            row(
              const Key('volume_sounds'),
              Icons.blur_circular_rounded,
              context.tr('volume_sounds'),
              s.soundsVolume,
              (v) {
                s.setVolumes(sounds: v);
                FeelService.click(
                  s.beadSound == 'off' ? 'wood' : s.beadSound,
                  v,
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                context.tr('volume_hint'),
                style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// شريط صوت يتحرك بسلاسة، وينحفظ لما يشيل إصبعه
class _VolumeSlider extends StatefulWidget {
  const _VolumeSlider({super.key, required this.value, required this.onEnd});
  final double value;
  final ValueChanged<double> onEnd;

  @override
  State<_VolumeSlider> createState() => _VolumeSliderState();
}

class _VolumeSliderState extends State<_VolumeSlider> {
  double? _drag;

  @override
  Widget build(BuildContext context) => Slider(
    value: _drag ?? widget.value,
    min: 0.05,
    divisions: 19,
    onChanged: (v) => setState(() => _drag = v),
    onChangeEnd: (v) {
      widget.onEnd(v);
      setState(() => _drag = null);
    },
  );
}

/// أذانات ونغمات التطبيق: كل واحد بيه سماع ومسح (ضغطتين وتأكيد).
/// المسح يشيله من كل مكان، ويكدر يرجّعهن
class _BuiltInSoundsCard extends StatelessWidget {
  const _BuiltInSoundsCard();

  Future<void> _delete(BuildContext context, AlertSound x) async {
    final ok = await confirmDanger(
      context,
      titleKey: 'sound_delete_title',
      messageKey: 'sound_delete_msg',
    );
    if (!ok || !context.mounted) return;
    await AppScope.read(context).hideSound(x.id);
    if (context.mounted) showSnack(context, context.tr('sound_deleted'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final shown = [
      for (final x in AlertSounds.builtInDeletable)
        if (!AlertSounds.hidden.contains(x.id)) x,
    ];
    return Card(
      key: const ValueKey('builtin_sounds_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(Icons.library_music, color: AppColors.primary),
            title: Text(
              context.tr('builtin_sounds_title'),
              style: const TextStyle(fontSize: 19),
            ),
          ),
          for (final x in shown)
            ListTile(
              leading: Icon(
                x.id.startsWith('adhan_') ? Icons.mosque : Icons.music_note,
                color: AppColors.primaryMid,
              ),
              title: Text(context.isAr ? x.nameAr : x.nameEn),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SoundPreviewButton(soundId: x.id),
                  IconButton(
                    key: ValueKey('sound_delete_${x.id}'),
                    tooltip: context.tr('sound_delete_title'),
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.danger,
                    ),
                    onPressed: () => _delete(context, x),
                  ),
                ],
              ),
            ),
          if (AlertSounds.hidden.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: OutlinedButton.icon(
                key: const ValueKey('sounds_restore'),
                onPressed: s.restoreHiddenSounds,
                icon: const Icon(Icons.restore_rounded),
                label: Text(
                  context.tr('sounds_restore', {
                    'n': context.num(AlertSounds.hidden.length),
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// يوقف «اسمع الصوت» لما يطلع من صفحة الأصوات
class _StopPreviewOnExit extends StatefulWidget {
  const _StopPreviewOnExit({required this.child});
  final Widget child;

  @override
  State<_StopPreviewOnExit> createState() => _StopPreviewOnExitState();
}

class _StopPreviewOnExitState extends State<_StopPreviewOnExit> {
  @override
  void dispose() {
    SystemService.stopPreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// زر «اسمع الصوت» بجنب كل أذان ونغمة: يشغّل الصوت نفسه داخل التطبيق
/// (مو إشعار تجربة)، وضغطة ثانية توقفه. زر «تجربة التنبيه» يبقى مثل ما هو.
class SoundPreviewButton extends StatelessWidget {
  const SoundPreviewButton({super.key, required this.soundId});
  final String soundId;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: SystemService.previewing,
    builder: (context, playing, _) {
      final on = playing == soundId;
      return IconButton(
        key: ValueKey('sound_preview_$soundId'),
        tooltip: context.tr(on ? 'player_stop' : 'preview_sound'),
        icon: Icon(
          on ? Icons.stop_circle_outlined : Icons.play_circle_outline,
          color: on ? AppColors.accent : null,
        ),
        onPressed: () =>
            NotificationService.preview(AppScope.read(context), soundId),
      );
    },
  );
}
