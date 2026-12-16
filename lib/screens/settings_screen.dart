import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../config/media_config.dart';
import '../l10n/lang_names.dart';
import '../data/ayah_reciters.dart';
import '../l10n/strings.dart';
import 'quran/verse_sheet.dart' show pickAyahReciter;
import '../services/audio_downloads.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/quran_text_api.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'audio/listen_screen.dart';
import 'settings/alert_sounds_screen.dart';
import '../services/app_icon_service.dart';
import '../services/widget_service.dart';
import 'settings/appearance_screen.dart';
import 'settings/iqama_screen.dart';
import 'settings/silent_screen.dart';
import 'settings/location_screen.dart';
import 'settings/reliability_screen.dart';
import 'settings/reminders_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final today = PrayerService.today(s);
    final lang = kLanguages.firstWhere(
      (l) => l.code == s.language,
      orElse: () => kLanguages.first,
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          // ---------------- شكل التطبيق ----------------
          SectionTitle(context.tr('st_appearance'), icon: Icons.contrast),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'system',
                    icon: const Icon(Icons.phone_android),
                    label: _oneLine(context.tr('theme_system')),
                  ),
                  ButtonSegment(
                    value: 'light',
                    icon: const Icon(Icons.light_mode),
                    label: _oneLine(context.tr('theme_light')),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    icon: const Icon(Icons.dark_mode),
                    label: _oneLine(context.tr('theme_dark')),
                  ),
                ],
                selected: {s.appTheme},
                onSelectionChanged: (v) => s.setAppTheme(v.first),
              ),
            ),
          ),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
                  child: Text(
                    context.tr('st_colors'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const PaletteChooser(),
                const Divider(height: 1),
                _subTitle(context, 'ui_style_title'),
                const UiStyleChooser(),
                const Divider(height: 1),
                _subTitle(context, 'scene_title'),
                const SceneChooser(),
                if (AppIconService.supported) ...[
                  const Divider(height: 1),
                  _NavTile(
                    icon: Icons.apps_rounded,
                    title: context.tr('icon_title'),
                    subtitle: context.tr('icon_hint'),
                    page: const AppIconScreen(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.widgets_rounded,
                      color: AppColors.primary,
                      size: 28,
                    ),
                    title: Text(
                      context.tr('widget_title'),
                      style: const TextStyle(fontSize: 19),
                    ),
                    subtitle: Text(
                      context.tr('widget_hint'),
                      style: const TextStyle(fontSize: 15),
                    ),
                    trailing: Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.primary,
                    ),
                    onTap: () async {
                      final manual = context.tr('widget_manual');
                      await WidgetService.update(s);
                      final ok = await WidgetService.pin();
                      if (!ok && context.mounted) showSnack(context, manual);
                    },
                  ),
                ],
              ],
            ),
          ),
          // ---------------- اللغة ----------------
          SectionTitle(context.tr('st_language'), icon: Icons.translate),
          Card(
            child: _PickerTile(
              icon: Icons.language,
              title: context.tr('st_language'),
              value: lang.nativeName,
              onTap: () async {
                final i = await pickOption(context, context.tr('st_language'), [
                  for (final l in kLanguages) l.nativeName,
                ], kLanguages.indexOf(lang));
                if (i != null) {
                  await s.setLanguage(kLanguages[i].code);
                  await NotificationService.reschedule(s);
                }
              },
            ),
          ),
          if (defaultTargetPlatform == TargetPlatform.android)
            Card(
              child: SwitchListTile(
                secondary: Icon(
                  Icons.system_update_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
                title: Text(
                  context.tr('update_switch'),
                  style: const TextStyle(fontSize: 19),
                ),
                subtitle: Text(
                  context.tr('update_switch_hint'),
                  style: const TextStyle(fontSize: 15),
                ),
                value: s.updatePromptOn,
                onChanged: s.setUpdatePromptOn,
              ),
            ),

          // ---------------- المكان وطريقة الحساب ----------------
          SectionTitle(
            context.tr('st_place_method'),
            icon: Icons.location_city,
          ),
          Card(
            child: Column(
              children: [
                _PickerTile(
                  icon: Icons.location_on,
                  title: context.tr('st_place'),
                  value: s.city.localName(s.language),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LocationScreen()),
                  ),
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.calculate,
                  title: context.tr('st_method'),
                  value: context.tr('prayers_method_${s.methodKey}'),
                  onTap: () async {
                    final i = await pickOption(
                      context,
                      context.tr('st_method'),
                      [
                        for (final m in kCalcMethods)
                          context.tr('prayers_method_${m.key}'),
                      ],
                      kCalcMethods.indexWhere((m) => m.key == s.methodKey),
                    );
                    if (i != null) s.setMethod(kCalcMethods[i].key);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.wb_sunny_outlined,
                    color: AppColors.primary,
                    size: 28,
                  ),
                  title: Text(
                    context.tr('st_asr_later'),
                    style: const TextStyle(fontSize: 19),
                  ),
                  subtitle: Text(
                    context.tr('st_asr_later_hint'),
                    style: const TextStyle(fontSize: 15),
                  ),
                  value: s.hanafiAsr,
                  onChanged: s.setHanafiAsr,
                ),
              ],
            ),
          ),

          // ---------------- تعديل الدقائق ----------------
          SectionTitle(context.tr('st_offsets'), icon: Icons.tune),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              context.tr('st_offsets_hint'),
              style: TextStyle(fontSize: 16, color: AppColors.textSoft),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (final p in PrayerName.values)
                  _OffsetRow(
                    label: context.prayer(p),
                    time: context.time(today.times[p]!),
                    value: s.offsets[p.key] ?? 0,
                    unit: context.tr('st_min_short'),
                    format: context.num,
                    onChanged: (v) => s.setOffset(p.key, v),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await confirmDanger(
                        context,
                        titleKey: 'st_reset_offsets_title',
                        messageKey: 'st_reset_offsets_msg',
                      );
                      if (ok) {
                        await s.resetOffsets();
                        if (context.mounted) {
                          showSnack(
                            context,
                            context.tr('st_offsets_reset_done'),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.restart_alt),
                    label: Text(context.tr('st_reset_offsets')),
                  ),
                ),
              ],
            ),
          ),

          // ---------------- التنبيهات ----------------
          SectionTitle(
            context.tr('st_notifications'),
            icon: Icons.notifications_active,
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.alarm,
                    color: AppColors.primary,
                    size: 28,
                  ),
                  title: Text(
                    context.tr('st_notify_before'),
                    style: const TextStyle(fontSize: 19),
                  ),
                  subtitle: Text(
                    context.tr('st_before_n', {
                      'n': context.num(s.minutesBefore),
                    }),
                    style: const TextStyle(fontSize: 15),
                  ),
                  value: s.notifyBefore,
                  onChanged: s.setNotifyBefore,
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.timer,
                  title: context.tr('st_minutes_before'),
                  value: context.tr('minutes_n', {
                    'n': context.num(s.minutesBefore),
                  }),
                  onTap: () async {
                    const options = [5, 10, 15, 20, 30];
                    final i = await pickOption(
                      context,
                      context.tr('st_minutes_before'),
                      [
                        for (final o in options)
                          context.tr('minutes_n', {'n': context.num(o)}),
                      ],
                      options.indexOf(s.minutesBefore),
                    );
                    if (i != null) s.setMinutesBefore(options[i]);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: Icon(
                    Icons.campaign,
                    color: AppColors.primary,
                    size: 28,
                  ),
                  title: Text(
                    context.tr('st_notify_at_adhan'),
                    style: const TextStyle(fontSize: 19),
                  ),
                  value: s.notifyAtAdhan,
                  onChanged: s.setNotifyAtAdhan,
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.groups_rounded,
                  title: context.tr('iqama_title'),
                  subtitle: s.iqamaOn
                      ? context.tr('iqama_on_hint')
                      : context.tr('iqama_off_hint'),
                  page: const IqamaScreen(),
                ),
                if (defaultTargetPlatform == TargetPlatform.android) ...[
                  const Divider(height: 1),
                  _NavTile(
                    icon: Icons.notifications_paused_rounded,
                    title: context.tr('silent_title'),
                    subtitle: s.silentOn
                        ? context.tr('silent_on_hint')
                        : context.tr('silent_off_hint'),
                    page: const SilentScreen(),
                  ),
                ],
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.music_note_rounded,
                  title: context.tr('st_alert_sounds'),
                  subtitle: context.tr('st_alert_sounds_hint'),
                  page: const AlertSoundsScreen(),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.nightlight_round,
                  title: context.tr('st_reminders'),
                  subtitle: context.tr('st_reminders_hint'),
                  page: const RemindersScreen(),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.verified_rounded,
                  title: context.tr('reliability_title'),
                  subtitle: context.tr('reliability_hint'),
                  page: const ReliabilityScreen(),
                ),
                if (!kIsWeb)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            final ok =
                                await NotificationService.requestPermissions();
                            await NotificationService.reschedule(s);
                            if (context.mounted) {
                              showSnack(
                                context,
                                context.tr(
                                  ok ? 'st_notifs_on' : 'st_notifs_off',
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.verified_user),
                          label: Text(context.tr('st_allow_notifs')),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => NotificationService.showTest(s),
                          icon: const Icon(Icons.notifications),
                          label: Text(context.tr('st_test_notif')),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // ---------------- القرآن ----------------
          SectionTitle(context.tr('st_quran'), icon: Icons.menu_book_rounded),
          Card(
            child: Column(
              children: [
                _PickerTile(
                  icon: Icons.headphones_rounded,
                  title: context.tr('st_reciter'),
                  value: s.reciterName.isEmpty
                      ? context.tr('st_reciter_none')
                      : s.reciterName,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ListenScreen()),
                  ),
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.record_voice_over,
                  title: context.tr('ayah_reciter'),
                  value: ayahReciterById(s.ayahReciter).name(s.language),
                  onTap: () => pickAyahReciter(context),
                ),
                SwitchListTile(
                  secondary: Icon(
                    Icons.data_saver_on,
                    color: AppColors.primary,
                  ),
                  title: Text(context.tr('ayah_save_data')),
                  subtitle: Text(context.tr('ayah_save_data_hint')),
                  value: s.ayahSaveData,
                  onChanged: s.setAyahSaveData,
                ),
                SwitchListTile(
                  secondary: Icon(Icons.auto_stories, color: AppColors.primary),
                  title: Text(context.tr('follow_audio')),
                  subtitle: Text(context.tr('follow_audio_hint')),
                  value: s.followAudio,
                  onChanged: s.setFollowAudio,
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.g_translate_rounded,
                  title: context.tr('st_translation'),
                  value: _editionLabel(
                    context,
                    QuranTextApi.edition(s.translationId),
                  ),
                  onTap: () async {
                    final id = await pickEdition(
                      context,
                      'translation',
                      s.translationId,
                    );
                    if (id != null) s.setTranslationId(id);
                  },
                ),
                const Divider(height: 1),
                _PickerTile(
                  icon: Icons.auto_stories_rounded,
                  title: context.tr('st_tafsir'),
                  value: _editionLabel(
                    context,
                    QuranTextApi.edition(s.tafsirId),
                  ),
                  onTap: () async {
                    final id = await pickEdition(context, 'tafsir', s.tafsirId);
                    if (id != null) s.setTafsirId(id);
                  },
                ),
                const Divider(height: 1),
                _OfflineTile(ids: [s.translationId, s.tafsirId]),
                const Divider(height: 1),
                const _AudioDownloadsTile(),
              ],
            ),
          ),

          // ---------------- حجم الخط ----------------
          SectionTitle(context.tr('st_font'), icon: Icons.format_size),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('st_font_app'),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<double>(
                    segments: [
                      for (final (v, k) in const [
                        (1.0, 'st_font_normal'),
                        (1.15, 'st_font_large'),
                        (1.3, 'st_font_xlarge'),
                      ])
                        ButtonSegment(
                          value: v,
                          label: Text(
                            context.tr(k),
                            style: const TextStyle(fontSize: 17),
                          ),
                        ),
                    ],
                    selected: {s.textScale},
                    onSelectionChanged: (v) => s.setTextScale(v.first),
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    context.tr('st_font_quran', {
                      'n': context.num(s.quranFontSize.round()),
                    }),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Slider(
                    value: s.quranFontSize,
                    min: 20,
                    max: 48,
                    divisions: 14,
                    activeColor: AppColors.primary,
                    onChanged: s.setQuranFontSize,
                  ),
                  Text(
                    'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppTheme.quranFont,
                      fontSize: s.quranFontSize,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SourceNote(textKey: 'source_alquran_cloud'),
        ],
      ),
    );
  }

  static String _editionLabel(BuildContext context, TextEdition e) {
    final name = context.isAr ? e.nameAr : e.nameEn;
    return '${langName(e.lang)} · $name';
  }
}

/// قائمة اختيار بسيطة من الأسفل، ترجع رقم الاختيار
Future<int?> pickOption(
  BuildContext context,
  String title,
  List<String> options,
  int current,
) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(options[i], style: const TextStyle(fontSize: 20)),
                  trailing: i == current
                      ? Icon(
                          Icons.check_circle,
                          color: AppColors.accent,
                          size: 28,
                        )
                      : null,
                  onTap: () => Navigator.pop(ctx, i),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// اختيار ترجمة أو تفسير من كل اللغات اللي يوفرها المصدر، مع بحث
Future<String?> pickEdition(
  BuildContext context,
  String type,
  String currentId,
) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SizedBox(
      height: MediaQuery.of(ctx).size.height * 0.85,
      child: _EditionPicker(type: type, currentId: currentId),
    ),
  );
}

class _EditionPicker extends StatefulWidget {
  const _EditionPicker({required this.type, required this.currentId});
  final String type;
  final String currentId;
  @override
  State<_EditionPicker> createState() => _EditionPickerState();
}

class _EditionPickerState extends State<_EditionPicker> {
  late final Future<List<TextEdition>> _future = QuranTextApi.allEditions(
    widget.type,
  );
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Text(
            context.tr(
              widget.type == 'tafsir' ? 'st_tafsir' : 'st_translation',
            ),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.tr('st_search_lang'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<TextEdition>>(
              future: _future,
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = [...snap.data!]
                  ..sort((a, b) {
                    // لغة التطبيق أولاً، بعدين حسب اسم اللغة
                    final la = a.lang == context.lang ? 0 : 1;
                    final lb = b.lang == context.lang ? 0 : 1;
                    if (la != lb) return la - lb;
                    return langName(a.lang).compareTo(langName(b.lang));
                  });
                final list = _q.isEmpty
                    ? all
                    : all.where((e) {
                        final t =
                            '${langName(e.lang)} ${e.lang} ${e.nameAr} ${e.nameEn} ${e.author}'
                                .toLowerCase();
                        return t.contains(_q);
                      }).toList();
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final e = list[i];
                    final selected = e.id == widget.currentId;
                    return ListTile(
                      title: Text(
                        context.isAr ? e.nameAr : e.nameEn,
                        style: const TextStyle(fontSize: 18),
                      ),
                      subtitle: Text(
                        langName(e.lang),
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.primaryMid,
                        ),
                      ),
                      trailing: selected
                          ? Icon(
                              Icons.check_circle,
                              color: AppColors.accent,
                              size: 28,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, e.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// تنزيل الترجمة والتفسير المختارين حتى يشتغلن بدون نت، ومسح المحفوظ
class _OfflineTile extends StatefulWidget {
  const _OfflineTile({required this.ids});
  final List<String> ids;
  @override
  State<_OfflineTile> createState() => _OfflineTileState();
}

class _OfflineTileState extends State<_OfflineTile> {
  bool _busy = false;
  double? _mb;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final mb = await QuranTextApi.cacheSizeMb().catchError((_) => 0.0);
    if (mounted) setState(() => _mb = mb);
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    var ok = true;
    for (final id in widget.ids) {
      try {
        if (!await QuranTextApi.isDownloaded(id)) {
          await QuranTextApi.downloadAll(id);
        }
      } catch (_) {
        ok = false;
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, context.tr(ok ? 'st_downloaded' : 'st_download_failed'));
    _refresh();
  }

  Future<void> _clear() async {
    final ok = await confirmDanger(
      context,
      titleKey: 'st_clear_cache_title',
      messageKey: 'st_clear_cache_msg',
    );
    if (!ok) return;
    await QuranTextApi.clearCache();
    if (!mounted) return;
    showSnack(context, context.tr('st_cache_cleared'));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('st_download_hint'),
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _busy ? null : _download,
            icon: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Icon(Icons.download_rounded),
            label: Text(
              context.tr(_busy ? 'st_downloading' : 'st_download_offline'),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _clear,
            icon: const Icon(Icons.delete_outline),
            label: Text(
              _mb == null
                  ? context.tr('st_clear_cache')
                  : '${context.tr('st_clear_cache')} (${context.tr('st_cache_size', {'mb': context.num(_mb!.toStringAsFixed(1))})})',
            ),
          ),
        ],
      ),
    );
  }
}

/// التلاوات المنزّلة: حجمها ومسحها
class _AudioDownloadsTile extends StatelessWidget {
  const _AudioDownloadsTile();
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AudioDownloads.changed,
      builder: (context, _, _) => FutureBuilder<double>(
        future: AudioDownloads.sizeMb().catchError((_) => 0.0),
        builder: (context, snap) {
          final mb = snap.data ?? 0;
          return ListTile(
            leading: Icon(Icons.library_music, color: AppColors.primary),
            title: Text(context.tr('audio_downloads')),
            subtitle: Text(
              context.tr('st_cache_size', {
                'mb': context.num(mb.toStringAsFixed(1)),
              }),
            ),
            trailing: mb <= 0
                ? null
                : IconButton(
                    tooltip: context.tr('audio_downloads_clear'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await confirmDanger(
                        context,
                        titleKey: 'audio_downloads_clear',
                        messageKey: 'audio_downloads_clear_msg',
                      );
                      if (ok) await AudioDownloads.deleteAll();
                    },
                  ),
          );
        },
      ),
    );
  }
}

Widget _subTitle(BuildContext context, String key) => Padding(
  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
  child: Text(
    context.tr(key),
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
  ),
);

/// كلمة وحدة بسطر واحد: تصغر شوي إذا الشاشة ضيّقة بدل ما تنكسر الكلمة
Widget _oneLine(String text) => FittedBox(
  fit: BoxFit.scaleDown,
  child: Text(text, maxLines: 1, softWrap: false),
);

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.page,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget page;
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 28),
      title: Text(title, style: const TextStyle(fontSize: 19)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 15)),
      trailing: const GoChevron(),
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 28),
      title: Text(title, style: const TextStyle(fontSize: 19)),
      subtitle: Text(
        value,
        style: TextStyle(
          fontSize: 17,
          color: AppColors.primaryMid,
          fontWeight: FontWeight.w700,
        ),
      ),
      trailing: const GoChevron(),
      onTap: onTap,
    );
  }
}

class _OffsetRow extends StatelessWidget {
  const _OffsetRow({
    required this.label,
    required this.time,
    required this.value,
    required this.unit,
    required this.format,
    required this.onChanged,
  });
  final String label;
  final String time;
  final int value;
  final String unit;
  final String Function(Object) format;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final sign = value > 0 ? '+' : '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  time,
                  style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          const Spacer(),
          IconButton.filledTonal(
            onPressed: () => onChanged(value - 1),
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '${format('$sign$value')} $unit',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton.filledTonal(
            onPressed: () => onChanged(value + 1),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
