import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../config/media_config.dart';
import '../l10n/lang_names.dart';
import '../l10n/strings.dart';
import '../services/audio_downloads.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/quran_text_api.dart';
import '../services/rate_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/quran_font_picker.dart';
import 'settings/alert_sounds_screen.dart';
import '../services/app_icon_service.dart';
import 'settings/appearance_screen.dart';
import 'settings/iqama_screen.dart';
import 'settings/silent_screen.dart';
import 'settings/location_screen.dart';
import 'settings/reliability_screen.dart';
import 'settings/reminders_screen.dart';
import 'settings/widget_screen.dart';
import '../config/app_config.dart';
import '../services/share_service.dart';
import '../services/system_service.dart';
import 'about_screen.dart';
import 'fasting/fasting_screen.dart' show HijriOffsetTile;
import '../widgets/app_bar.dart';
import '../widgets/mini_player.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final lang = kLanguages.firstWhere(
      (l) => l.code == s.language,
      orElse: () => kLanguages.first,
    );
    final android = defaultTargetPlatform == TargetPlatform.android;
    final palette = paletteById(s.colorTheme);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('settings_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          // ---------------- نهاري / ليلي ----------------
          const _ThemeCard(),

          // ---------------- اللغة والخط ----------------
          // أحمد ٣١ ك١: «ضروري تكون واضحه»: المجموعة صعدت لفوق، والصف بأيقونة
          // الكرة الأرضية، وعنوانه بلغة التطبيق وبالإنكليزي حتى اللي غيّر
          // اللغة بالغلط يلكاه
          _Group(
            title: context.tr('st_g_lang'),
            children: [
              _HubRow(
                key: const ValueKey('st_language_row'),
                icon: Icons.language_rounded,
                tint: const Color(0xFF4E8FBF),
                title: lang.code == 'en'
                    ? context.tr('st_language')
                    : '${context.tr('st_language')} · Language',
                value: lang.nativeName,
                onTap: () async {
                  final i = await pickLanguage(context, lang);
                  if (i != null) {
                    await s.setLanguage(kLanguages[i].code);
                    await NotificationService.reschedule(s);
                  }
                },
              ),
              _HubRow(
                icon: Icons.format_size_rounded,
                tint: const Color(0xFFC2668A),
                title: context.tr('st_font'),
                page: const _FontPage(),
              ),
              // يفتح تطبيق البريد عنده لرسالة إلنا (أحمد فكرة ١٨: «موافق»)
              _HubRow(
                key: const ValueKey('suggest_translation'),
                icon: Icons.rate_review_rounded,
                tint: const Color(0xFF6F8A9E),
                title: context.tr('suggest_tr_title'),
                subtitle: context.tr('suggest_tr_hint'),
                onTap: () async {
                  final subject = Uri.encodeComponent(
                    '${context.tr('suggest_tr_title')} (${lang.nativeName})',
                  );
                  final ok = await ShareService.openUrl(
                    'mailto:${AppConfig.contactEmail}?subject=$subject',
                  );
                  if (!ok && context.mounted) {
                    showSnack(context, context.tr('contact_link_failed'));
                  }
                },
              ),
              // قارئ الشاشة يقرأ العدد والقبلة: اختياري ومطفأ بالأصل (فكرة ١٢)
              _HubSwitch(
                key: const ValueKey('speak_a11y'),
                icon: Icons.record_voice_over_rounded,
                tint: const Color(0xFF3F8F7A),
                title: context.tr('a11y_speak_title'),
                subtitle: context.tr('a11y_speak_hint'),
                value: s.speakA11y,
                onChanged: s.setSpeakA11y,
              ),
            ],
          ),

          // ---------------- الألوان والشكل ----------------
          _Group(
            title: context.tr('st_g_look'),
            children: [
              _HubRow(
                icon: Icons.palette_rounded,
                tint: const Color(0xFF7E6BC4),
                title: context.tr('st_g_look_row'),
                value: context.isAr ? palette.nameAr : palette.nameEn,
                page: const _LookPage(),
              ),
              if (AppIconService.supported) ...[
                _HubRow(
                  icon: Icons.apps_rounded,
                  tint: const Color(0xFF4E8FBF),
                  title: context.tr('icon_title'),
                  page: const AppIconScreen(),
                ),
              ],
              if (SystemService.android)
                _HubRow(
                  key: const ValueKey('widget_hub'),
                  icon: Icons.widgets_rounded,
                  tint: const Color(0xFF5A9E8C),
                  title: context.tr(WidgetScreen.titleKey),
                  page: const WidgetScreen(),
                ),
              _HubRow(
                key: const ValueKey('lock_hub'),
                icon: Icons.screen_lock_portrait_outlined,
                tint: const Color(0xFF6B7FBF),
                title: context.tr(LockSettingsScreen.titleKey()),
                page: const LockSettingsScreen(),
              ),
            ],
          ),

          // ---------------- الموقع (للمواقيت والقبلة) ----------------
          _Group(
            title: context.tr('st_place'),
            children: [
              _HubRow(
                icon: Icons.location_on_rounded,
                tint: const Color(0xFFD9785F),
                title: context.tr('st_place'),
                value: s.city.localName(s.language),
                page: const LocationScreen(),
              ),
            ],
          ),

          // ---------------- الأذان والتنبيهات ----------------
          _Group(
            title: context.tr('st_notifications'),
            children: [
              if (!kIsWeb) ...[
                _HubRow(
                  icon: Icons.verified_user_rounded,
                  tint: const Color(0xFF5A9E8C),
                  title: context.tr('st_allow_notifs'),
                  onTap: () async {
                    final ok = await NotificationService.requestPermissions();
                    await NotificationService.reschedule(s);
                    if (context.mounted) {
                      showSnack(
                        context,
                        context.tr(ok ? 'st_notifs_on' : 'st_notifs_off'),
                      );
                    }
                  },
                ),
                _HubRow(
                  icon: Icons.notifications_rounded,
                  tint: const Color(0xFF7E6BC4),
                  title: context.tr('st_test_notif'),
                  onTap: () => NotificationService.showTest(s),
                ),
                _HubSwitch(
                  icon: Icons.campaign_rounded,
                  tint: const Color(0xFF3F8F7A),
                  title: context.tr('st_notify_at_adhan'),
                  value: s.notifyAtAdhan,
                  onChanged: s.setNotifyAtAdhan,
                ),
                _HubRow(
                  icon: Icons.music_note_rounded,
                  tint: const Color(0xFFC2668A),
                  title: context.tr('st_alert_sounds'),
                  page: const AlertSoundsScreen(),
                ),
                if (android)
                  _HubSwitch(
                    icon: Icons.touch_app_rounded,
                    tint: const Color(0xFF4E8FBF),
                    title: context.tr('adhan_buttons_title'),
                    subtitle: context.tr('adhan_buttons_hint'),
                    value: s.adhanButtonsStop,
                    onChanged: (v) async {
                      await s.setAdhanButtonsStop(v);
                      if (v && !await SystemService.exactAlarms()) {
                        if (context.mounted) {
                          showSnack(context, context.tr('adhan_buttons_exact'));
                        }
                      }
                    },
                  ),
                _HubRow(
                  icon: Icons.verified_rounded,
                  tint: const Color(0xFF3F8F7A),
                  title: context.tr('reliability_title'),
                  page: const ReliabilityScreen(),
                ),
              ],
            ],
          ),

          // ---------------- بياناتي (نسخة احتياطية) ----------------
          _Group(
            title: context.tr('backup_title'),
            children: [
              _HubRow(
                key: const ValueKey('backup_save'),
                icon: Icons.save_alt_rounded,
                tint: const Color(0xFF5E9C8F),
                title: context.tr('backup_save'),
                subtitle: context.tr('backup_save_hint'),
                onTap: () => _saveBackup(context),
              ),
              _HubRow(
                key: const ValueKey('backup_restore'),
                icon: Icons.settings_backup_restore_rounded,
                tint: const Color(0xFFB0846A),
                title: context.tr('backup_restore'),
                subtitle: context.tr('backup_restore_hint'),
                onTap: () => _restoreBackup(context),
              ),
            ],
          ),

          // ---------------- عن التطبيق ----------------
          _Group(
            title: context.tr('about_title'),
            children: [
              _HubRow(
                icon: Icons.info_rounded,
                tint: const Color(0xFF6F8A9E),
                title: context.tr('about_title'),
                page: const AboutScreen(),
              ),
              _HubRow(
                key: const ValueKey('rate_app'),
                icon: Icons.star_rounded,
                tint: const Color(0xFFD9A441),
                title: context.tr('rate_app'),
                subtitle: context.tr('rate_app_hint'),
                onTap: RateService.open,
              ),
            ],
          ),
          const SourceNote(textKey: 'source_alquran_cloud'),
        ],
      ),
    );
  }

  static Future<void> _saveBackup(BuildContext context) async {
    final s = AppScope.of(context);
    try {
      await BackupService.share(s.prefs, subject: context.tr('backup_title'));
    } catch (_) {
      if (context.mounted) showSnack(context, context.tr('backup_failed'));
    }
  }

  static Future<void> _restoreBackup(BuildContext context) async {
    final s = AppScope.of(context);
    String? text;
    try {
      text = await BackupService.pick();
    } catch (_) {
      text = '';
    }
    if (text == null || !context.mounted) return;
    if (BackupService.parse(text) == null) {
      showSnack(context, context.tr('backup_bad_file'));
      return;
    }
    final ok = await confirmDanger(
      context,
      titleKey: 'backup_restore_title',
      messageKey: 'backup_restore_msg',
    );
    if (!ok) return;
    final n = await BackupService.restore(s.prefs, text, check: s.reloadAll);
    if (n < 0) {
      if (context.mounted) showSnack(context, context.tr('backup_bad_file'));
      return;
    }
    if (context.mounted) showSnack(context, context.tr('backup_restored'));
  }
}

/// مجموعة إعدادات: عنوان صغير رمادي، وتحته بطاقة بيها الأسطر (مثل إعدادات الموبايل)
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(const Divider(height: 1, indent: 64, endIndent: 16));
      }
      rows.add(children[i]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(26, 20, 26, 6),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textSoft,
            ),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: rows),
        ),
      ],
    );
  }
}

/// أيقونة صغيرة بمربع ملوّن ناعم
class _HubIcon extends StatelessWidget {
  const _HubIcon(this.icon, this.tint);
  final IconData icon;
  final Color tint;
  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: tint.withValues(alpha: AppColors.dark ? .30 : .16),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: tint, size: 23),
  );
}

/// سطر بالإعدادات: أيقونة، اسم، القيمة الحالية، وسهم يفتح صفحته
class _HubRow extends StatelessWidget {
  const _HubRow({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    this.subtitle,
    this.value,
    this.page,
    this.onTap,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? page;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 4, 8, 4),
      leading: _HubIcon(icon, tint),
      title: Text(title, style: const TextStyle(fontSize: 18)),
      subtitle: subtitle == null && value == null
          ? null
          : Text(
              value ?? subtitle!,
              // فحص ٣١ ك١: الشرح الطويل (بالإنكليزي خصوصًا) چان ينقص بسطرين
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                color: value != null
                    ? AppColors.primaryMid
                    : AppColors.textSoft,
                fontWeight: value != null ? FontWeight.w700 : null,
              ),
            ),
      trailing: GoChevron(color: AppColors.textSoft),
      onTap:
          onTap ??
          () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => page!)),
    );
  }
}

/// سطر بيه مفتاح تشغيل/إطفاء
class _HubSwitch extends StatelessWidget {
  const _HubSwitch({
    super.key,
    required this.icon,
    required this.tint,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 4, 12, 4),
      secondary: _HubIcon(icon, tint),
      title: Text(title, style: const TextStyle(fontSize: 18)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(fontSize: 15, color: AppColors.textSoft),
            ),
      value: value,
      onChanged: onChanged,
    );
  }
}

/// بالأعلى: صورتين صغيرة نهاري وليلي تختار منها، وتحتها "تلقائي مثل الموبايل"
class _ThemeCard extends StatelessWidget {
  const _ThemeCard();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final auto = s.appTheme == 'system';
    final shownDark = auto
        ? MediaQuery.platformBrightnessOf(context) == Brightness.dark
        : s.appTheme == 'dark';
    Widget preview(bool dark) {
      final selected = shownDark == dark;
      final bg = dark ? const Color(0xFF1E2430) : const Color(0xFFF3F5F7);
      final card = dark ? const Color(0xFF2C3442) : Colors.white;
      final line = dark ? const Color(0xFF465062) : const Color(0xFFDDE3E8);
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: context.tr(dark ? 'theme_dark' : 'theme_light'),
          excludeSemantics: true,
          child: GestureDetector(
            onTap: () => s.setAppTheme(dark ? 'dark' : 'light'),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 150,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? AppColors.primary : line,
                      width: selected ? 3 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryMid],
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var i = 0; i < 3; i++)
                        Container(
                          height: 14,
                          margin: const EdgeInsets.only(bottom: 7),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(dark ? 'theme_dark' : 'theme_light'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    color: selected ? AppColors.primary : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Column(
          children: [
            Row(
              children: [
                preview(false),
                const SizedBox(width: 18),
                preview(true),
              ],
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr('st_auto_theme'),
                style: const TextStyle(fontSize: 18),
              ),
              value: auto,
              onChanged: (v) =>
                  s.setAppTheme(v ? 'system' : (shownDark ? 'dark' : 'light')),
            ),
            SwitchListTile(
              key: const Key('st_black_night'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                context.tr('st_black_night'),
                style: const TextStyle(fontSize: 18),
              ),
              subtitle: Text(context.tr('st_black_night_hint')),
              value: s.blackNight,
              onChanged: s.setBlackNight,
            ),
          ],
        ),
      ),
    );
  }
}

/// صفحة الألوان والشكل: الألوان، شكل الواجهة، وخلفية بطاقة الصلاة
class _LookPage extends StatelessWidget {
  const _LookPage();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('st_g_look_row'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          _Group(
            title: context.tr('st_colors'),
            children: const [PaletteChooser()],
          ),
          _Group(
            title: context.tr('ui_style_title'),
            children: const [UiStyleChooser()],
          ),
          _Group(
            title: context.tr('scene_title'),
            children: const [SceneChooser()],
          ),
          _Group(
            title: context.tr('art_look_title'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final k in const ['times', 'classic'])
                      ChoiceChip(
                        key: ValueKey('art_look_$k'),
                        label: Text(context.tr('art_look_$k')),
                        selected: s.prayerArt == k,
                        onSelected: (_) => s.setPrayerArt(k),
                      ),
                  ],
                ),
              ),
            ],
          ),
          _Group(
            title: context.tr('kids_look_title'),
            children: const [KidsLookChooser()],
          ),
          _Group(
            title: context.tr('cd_look_title'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final k in const ['current', 'white', 'strip'])
                      ChoiceChip(
                        key: ValueKey('cd_look_$k'),
                        label: Text(context.tr('cd_look_$k')),
                        selected: s.countdownLook == k,
                        onSelected: (_) => s.setCountdownLook(k),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// صفحة تعديل المواقيت بالدقائق
class _OffsetsPage extends StatelessWidget {
  const _OffsetsPage();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final today = PrayerService.today(s);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('st_offsets'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 4),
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
        ],
      ),
    );
  }
}

/// صفحة حجم الخط: خط التطبيق وخط المصحف
class _FontPage extends StatelessWidget {
  const _FontPage();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('st_font'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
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
                        ButtonSegment(value: v, label: _oneLine(context.tr(k))),
                    ],
                    selected: {s.textScale},
                    onSelectionChanged: (v) => s.setTextScale(v.first),
                    showSelectedIcon: false,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// قائمة اختيار بسيطة من الأسفل، ترجع رقم الاختيار
/// اختيار لغة التطبيق: كل لغة مكتوبة بحروفها هي (Türkçe، हिन्दी، اردو)،
/// وتحتها اسمها بلغة التطبيق (عربي أو إنكليزي)، والمختارة معلّمة.
/// (أحمد ٣١ ك١: «مو بلعربي تكتب تركي لا خليها بلغتهم»)
Future<int?> pickLanguage(BuildContext context, AppLanguage current) {
  final ar = context.isAr;
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.language_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  ctx.tr('st_language'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                itemCount: kLanguages.length,
                itemBuilder: (_, i) {
                  final l = kLanguages[i];
                  final on = l.code == current.code;
                  final other = (ar
                      ? kLanguageNamesAr
                      : kLanguageNamesEn)[l.code];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: on
                          ? AppColors.accent.withValues(alpha: 0.14)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: on
                              ? AppColors.accent
                              : AppColors.textSoft.withValues(alpha: 0.18),
                        ),
                      ),
                      child: ListTile(
                        key: ValueKey('lang_${l.code}'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        title: Text(
                          l.nativeName,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        subtitle: other == null || other == l.nativeName
                            ? null
                            : Text(
                                other,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSoft,
                                ),
                              ),
                        trailing: on
                            ? Icon(
                                Icons.check_circle,
                                color: AppColors.accent,
                                size: 28,
                              )
                            : null,
                        onTap: () => Navigator.pop(ctx, i),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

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
                // أصغر تلفون (320): التلميح الطويل ينزل لسطر ثاني بدل ما ينقص
                hintMaxLines: 2,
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

/// كلمة وحدة بسطر واحد: تصغر شوي إذا الشاشة ضيّقة بدل ما تنكسر الكلمة
Widget _oneLine(String text) => FittedBox(
  fit: BoxFit.scaleDown,
  child: Text(text, maxLines: 1, softWrap: false),
);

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
            tooltip: context.tr('a11y_less'),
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
            tooltip: context.tr('a11y_more'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

/// «تنزيل مصاحف»: كل المصاحف بمكان واحد. المطبوع ينزل من التطبيق، والخطوط
/// موجودة داخله. بس المصاحف المسموح بيها ومتأكدين منها.
class _MushafsPage extends StatelessWidget {
  const _MushafsPage();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('mushafs_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [QuranFontPicker()],
      ),
    );
  }
}

/// إعدادات قسم واحد، تنفتح من زر الإعدادات بداخل القسم نفسه
/// (أحمد ٢٥ ك١: «هوه واعداداته عدا اعدادات العامة تبقى وحدها»).
/// [kind]: 'prayer' أوقات الصلاة، 'adhkar' الأذكار، 'listen_mushaf' صوت
/// مع مصحف، 'listen_audio' صوت فقط، 'quran' المصاحف بقسم القرآن
class SectionSettingsScreen extends StatelessWidget {
  const SectionSettingsScreen({super.key, required this.kind});
  final String kind;

  /// زر الإعدادات بشريط القسم
  static Widget button(
    BuildContext context,
    String kind, {
    String? sectionKey,
  }) => SettingsGearButton(
    key: ValueKey('section_settings_$kind'),
    section: sectionKey == null ? null : context.tr(sectionKey),
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SectionSettingsScreen(kind: kind)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final android = defaultTargetPlatform == TargetPlatform.android;
    final List<Widget> groups = switch (kind) {
      'prayer' => [
        _Group(
          title: context.tr('st_g_calc'),
          children: [
            _HubRow(
              icon: Icons.calculate_rounded,
              tint: const Color(0xFF4E8FBF),
              title: context.tr('st_method'),
              value: context.tr('prayers_method_${s.methodKey}'),
              onTap: () async {
                final i = await pickOption(context, context.tr('st_method'), [
                  for (final m in kCalcMethods)
                    context.tr('prayers_method_${m.key}'),
                ], kCalcMethods.indexWhere((m) => m.key == s.methodKey));
                if (i != null) s.setMethod(kCalcMethods[i].key);
              },
            ),
            _HubSwitch(
              icon: Icons.wb_sunny_rounded,
              tint: const Color(0xFFD4A24C),
              title: context.tr('st_asr_later'),
              subtitle: context.tr('st_asr_later_hint'),
              value: s.hanafiAsr,
              onChanged: s.setHanafiAsr,
            ),
            _HubRow(
              icon: Icons.tune_rounded,
              tint: const Color(0xFF6F8A9E),
              title: context.tr('st_offsets'),
              value: s.offsets.values.any((v) => v != 0)
                  ? context.tr('st_offsets_changed')
                  : null,
              page: const _OffsetsPage(),
            ),
            // يوم زايد أو ناقص حسب إعلان بلده (للتاريخ الهجري ورمضان والصيام)
            const HijriOffsetTile(),
            _HubSwitch(
              key: const ValueKey('fb_show'),
              icon: Icons.do_not_disturb_on_rounded,
              tint: const Color(0xFFB5654F),
              title: context.tr('fb_show'),
              value: s.forbiddenOn,
              onChanged: s.setForbidden,
            ),
          ],
        ),
        _Group(
          title: context.tr('st_notifications'),
          children: [
            _HubSwitch(
              icon: Icons.alarm_rounded,
              tint: const Color(0xFFD4A24C),
              title: context.tr('st_notify_before'),
              subtitle: context.tr('st_before_n', {
                'n': context.num(s.minutesBefore),
              }),
              value: s.notifyBefore,
              onChanged: s.setNotifyBefore,
            ),
            if (s.notifyBefore)
              _HubRow(
                icon: Icons.timer_rounded,
                tint: const Color(0xFFD4A24C),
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
            if (s.notifyBefore && android)
              _HubSwitch(
                icon: Icons.light_mode_rounded,
                tint: const Color(0xFFD4A24C),
                title: context.tr('before_wake_title'),
                subtitle: context.tr('before_wake_hint'),
                value: s.beforeWake,
                onChanged: s.setBeforeWake,
              ),
            _HubRow(
              icon: Icons.groups_rounded,
              tint: const Color(0xFF4E8FBF),
              title: context.tr('iqama_title'),
              value: context.tr(s.iqamaOn ? 'st_on' : 'st_off'),
              page: const IqamaScreen(),
            ),
            if (android)
              _HubRow(
                icon: Icons.notifications_paused_rounded,
                tint: const Color(0xFF6F8A9E),
                title: context.tr('silent_title'),
                value: context.tr(s.silentOn ? 'st_on' : 'st_off'),
                page: const SilentScreen(),
              ),
          ],
        ),
      ],
      'adhkar' => [
        _Group(
          title: context.tr('st_g_adhkar'),
          children: [
            _HubRow(
              icon: Icons.nightlight_round,
              tint: const Color(0xFF7E6BC4),
              title: context.tr('st_reminders'),
              subtitle: context.tr('st_reminders_hint'),
              page: const RemindersScreen(),
            ),
            _HubSwitch(
              key: const ValueKey('adhkar_auto_next'),
              icon: Icons.keyboard_double_arrow_down_rounded,
              tint: const Color(0xFF7E6BC4),
              title: context.tr('adhkar_auto_next'),
              subtitle: context.tr('adhkar_auto_next_hint'),
              value: s.adhkarAutoNext,
              onChanged: s.setAdhkarAutoNext,
            ),
          ],
        ),
      ],
      'listen_mushaf' => [
        _Group(
          title: context.tr('ltile_with_mushaf'),
          children: [
            _HubSwitch(
              icon: Icons.menu_book_rounded,
              tint: const Color(0xFF6F8A9E),
              title: context.tr('follow_audio'),
              subtitle: context.tr('follow_audio_hint'),
              value: s.followAudio,
              onChanged: s.setFollowAudio,
            ),
            _HubSwitch(
              key: const ValueKey('ayah_keep_switch'),
              icon: Icons.download_for_offline_rounded,
              tint: const Color(0xFF6F8A9E),
              title: context.tr('ayah_keep'),
              subtitle: context.tr('ayah_keep_hint'),
              value: s.ayahKeep,
              onChanged: s.setAyahKeep,
            ),
            _HubSwitch(
              icon: Icons.data_saver_on_rounded,
              tint: const Color(0xFF6F8A9E),
              title: context.tr('ayah_save_data'),
              subtitle: context.tr('ayah_save_data_hint'),
              value: s.ayahSaveData,
              onChanged: s.setAyahSaveData,
            ),
          ],
        ),
      ],
      'listen_audio' => [
        _Group(
          title: context.tr('ltile_audio_only'),
          children: const [_AudioDownloadsTile()],
        ),
      ],
      'quran' => [
        _Group(
          title: context.tr('st_quran'),
          children: [
            _HubRow(
              key: const ValueKey('mushafs_hub'),
              icon: Icons.download_for_offline_rounded,
              tint: const Color(0xFF3F8F7A),
              title: context.tr('mushafs_title'),
              subtitle: context.tr('mushafs_hint'),
              page: const _MushafsPage(),
            ),
            _OfflineTile(ids: [s.translationId, s.tafsirId]),
          ],
        ),
      ],
      _ => const [],
    };
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('settings_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: groups,
      ),
    );
  }
}
