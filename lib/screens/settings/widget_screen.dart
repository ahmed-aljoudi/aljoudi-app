import 'package:material_ui/material_ui.dart';

import '../../data/widget_themes.dart';
import '../../config/app_config.dart';
import '../../l10n/strings.dart';
import '../../lock/lock_screen.dart';
import '../../services/lock_screen_service.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../services/widget_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';
import 'reliability_screen.dart';

/// «مربع الشاشة الرئيسية» (أندرويد): مربع واحد يبيّن أوقات الصلاة أو الساعة
/// حسب اختيار المستخدم، وشكل الساعة وحجم الكتابة والألوان.
/// قفل الشاشة صار بصفحة لوحده (LockSettingsScreen) (أحمد ٢٦ ك١: «وعزل قفل
/// الشاشة مع الشاشة الداخلية»).
class WidgetScreen extends StatelessWidget {
  const WidgetScreen({super.key});

  static const String titleKey = 'home_box_title';

  Future<void> _pin(BuildContext context) async {
    final s = AppScope.read(context);
    final manual = context.tr('widget_manual');
    final ok = await WidgetService.pinBox(s);
    if (!ok && context.mounted) showSnack(context, manual);
  }

  Future<void> _kind(BuildContext context, String kind) async {
    final s = AppScope.read(context);
    await s.setHomeBoxKind(kind);
    await WidgetService.update(s);
  }

  Future<void> _theme(BuildContext context, String key) async {
    final s = AppScope.read(context);
    await s.setWidgetTheme(key);
    await WidgetService.update(s);
  }

  Future<void> _clock(
    BuildContext context, {
    String? style,
    String? marker,
  }) async {
    final s = AppScope.read(context);
    await s.setClock(style: style, marker: marker);
    await WidgetService.update(s);
  }

  Future<void> _size(BuildContext context, String key) async {
    final s = AppScope.read(context);
    await s.setWidgetSize(key);
    await WidgetService.update(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final android = SystemService.android;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr(titleKey))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          if (android) ...[
            Card(
              key: const ValueKey('home_box_card'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('home_box_shows'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (k, icon) in const [
                          ('times', Icons.view_week_rounded),
                          ('clock', Icons.access_time_rounded),
                        ])
                          ChoiceChip(
                            key: ValueKey('home_box_$k'),
                            avatar: Icon(icon, size: 20),
                            label: Text(
                              context.tr('home_box_$k'),
                              style: const TextStyle(fontSize: 16),
                            ),
                            selected: s.homeBoxKind == k,
                            onSelected: (_) => _kind(context, k),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ListTile(
                      key: const ValueKey('home_box_add'),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.add_circle_outline),
                      title: Text(context.tr('home_box_add')),
                      onTap: () => _pin(context),
                    ),
                  ],
                ),
              ),
            ),
            Card(
              key: const ValueKey('clock_style_card'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('clock_style'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('clock_style_hint'),
                      style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (k, icon) in const [
                          ('ring', Icons.donut_large_rounded),
                          ('classic', Icons.schedule_rounded),
                          ('digital', Icons.pin_rounded),
                          ('hourglass', Icons.hourglass_bottom_rounded),
                        ])
                          ChoiceChip(
                            key: ValueKey('clock_$k'),
                            avatar: Icon(icon, size: 20),
                            label: Text(
                              context.tr('clock_$k'),
                              style: const TextStyle(fontSize: 16),
                            ),
                            selected: s.clockStyle == k,
                            onSelected: (_) => _clock(context, style: k),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('clock_marker'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final (k, icon) in const [
                          ('dot', Icons.circle),
                          ('star', Icons.star_rounded),
                          ('bar', Icons.horizontal_rule_rounded),
                        ])
                          ChoiceChip(
                            key: ValueKey('marker_$k'),
                            avatar: Icon(icon, size: 18),
                            label: Text(
                              context.tr('marker_$k'),
                              style: const TextStyle(fontSize: 16),
                            ),
                            selected: s.clockMarker == k,
                            onSelected: (_) => _clock(context, marker: k),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Card(
              key: const ValueKey('widget_size_card'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('widget_size'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('widget_size_hint'),
                      style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final k in SettingsService.widgetSizes)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: _SizeTile(
                                sizeKey: k,
                                selected: s.widgetSize == k,
                                onTap: () => _size(context, k),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('widget_colors'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('widget_colors_hint'),
                      style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final t in kWidgetThemes)
                          _ThemeTile(
                            option: t,
                            selected: s.widgetTheme == t.key,
                            onTap: () => _theme(context, t.key),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «قفل الشاشة»: «شاشة الجودي» فوق القفل، وإشعار أوقات الصلاة على القفل.
/// صفحة لوحدها، منفصلة عن مربع الشاشة الرئيسية.
class LockSettingsScreen extends StatelessWidget {
  const LockSettingsScreen({super.key});

  static String titleKey() =>
      SystemService.android ? 'lock_section' : 'lock_times';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final android = SystemService.android;
    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr(titleKey()))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          if (SystemService.android && AppConfig.lockScreenFeature)
            const LockScreenCard(),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  key: const ValueKey('lock_times_switch'),
                  secondary: const Icon(Icons.screen_lock_portrait_outlined),
                  title: Text(context.tr('lock_times')),
                  subtitle: Text(context.tr('lock_times_hint')),
                  value: s.lockTimesOn,
                  onChanged: (v) => s.setExtras(lockTimes: v),
                ),
                if (s.lockTimesOn) ...[
                  SwitchListTile(
                    secondary: const Icon(Icons.timer_outlined),
                    title: Text(context.tr('lock_countdown')),
                    subtitle: Text(context.tr('lock_countdown_hint')),
                    value: s.lockCountdown,
                    onChanged: (v) => s.setExtras(lockCount: v),
                  ),
                  if (android)
                    ListTile(
                      key: const ValueKey('lock_clock_switch'),
                      leading: const Icon(Icons.watch_later_outlined),
                      title: Text(context.tr('lock_face')),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              children: [
                                ChoiceChip(
                                  key: const ValueKey('lock_face_digits'),
                                  avatar: const Icon(
                                    Icons.format_list_numbered_rtl,
                                  ),
                                  label: Text(context.tr('lock_face_digits')),
                                  selected: !s.lockClock,
                                  onSelected: (_) =>
                                      s.setExtras(lockClockOn: false),
                                ),
                                ChoiceChip(
                                  key: const ValueKey('lock_face_clock'),
                                  avatar: const Icon(Icons.schedule_rounded),
                                  label: Text(context.tr('lock_face_clock')),
                                  selected: s.lockClock,
                                  onSelected: (_) =>
                                      s.setExtras(lockClockOn: true),
                                ),
                              ],
                            ),
                            Text(context.tr('lock_face_hint')),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (android)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
              child: Text(
                context.tr('widget_lock_note'),
                style: TextStyle(fontSize: 13.5, color: AppColors.textSoft),
              ),
            ),
        ],
      ),
    );
  }
}

/// زر حجم: حرف «أ» بحجمه الحقيقي تقريباً، واسم الحجم تحته
class _SizeTile extends StatelessWidget {
  const _SizeTile({
    required this.sizeKey,
    required this.selected,
    required this.onTap,
  });
  final String sizeKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = context.tr('wsize_$sizeKey');
    final glyph = switch (sizeKey) {
      'normal' => 20.0,
      'large' => 26.0,
      _ => 32.0,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        key: ValueKey('wsize_$sizeKey'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 86,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected
                ? AppColors.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.textSoft,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                Directionality.of(context) == TextDirection.rtl ? 'أ' : 'A',
                style: TextStyle(
                  fontSize: glyph,
                  fontWeight: FontWeight.bold,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مربع صغير يبين شكل الويدجت باللون، واسم اللون تحته
class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });
  final WidgetThemeOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = context.tr('wtheme_${option.key}');
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        key: ValueKey('wtheme_${option.key}'),
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 92,
          child: Column(
            children: [
              Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [option.from, option.to],
                  ),
                  border: Border.all(
                    color: selected ? AppColors.primary : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: Text(
                  '٤:٥٢',
                  style: TextStyle(
                    color: option.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «شاشة الجودي» فوق قفل الموبايل: تشغيل، شكل الساعة، ولونها
class LockScreenCard extends StatefulWidget {
  const LockScreenCard({super.key});

  @override
  State<LockScreenCard> createState() => _LockScreenCardState();
}

class _LockScreenCardState extends State<LockScreenCard>
    with WidgetsBindingObserver {
  bool _allowed = true;
  bool _wantOn = false;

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

  // رجع من صفحة الإذن: إذا وافق نكمّل التشغيل
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final ok = await LockScreenService.canShow();
    if (!mounted) return;
    setState(() => _allowed = ok);
    final s = AppScope.read(context);
    if (ok && _wantOn) {
      _wantOn = false;
      await s.setLockScreen(on: true);
    }
    await LockScreenService.apply(s);
  }

  Future<void> _toggle(bool v) async {
    final s = AppScope.read(context);
    if (v && !await LockScreenService.canShow()) {
      _wantOn = true;
      await LockScreenService.askPermission();
      return;
    }
    await s.setLockScreen(on: v);
    await LockScreenService.apply(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final on = s.lockScreenOn;
    return Card(
      key: const ValueKey('lock_screen_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            key: const ValueKey('lock_screen_switch'),
            secondary: const Icon(Icons.phonelink_lock_outlined),
            title: Text(context.tr('lockscreen_title')),
            subtitle: Text(context.tr('lockscreen_hint')),
            value: on,
            onChanged: _toggle,
          ),
          if (on && !_allowed)
            ListTile(
              leading: const Icon(Icons.warning_amber_rounded),
              title: Text(context.tr('lockscreen_need_perm')),
              trailing: TextButton(
                onPressed: LockScreenService.askPermission,
                child: Text(context.tr('lockscreen_allow')),
              ),
            ),
          if (on && _allowed)
            ListTile(
              key: const ValueKey('lock_screen_bg_hint'),
              leading: const Icon(Icons.battery_saver_rounded),
              title: Text(context.tr('lockscreen_bg_hint')),
              trailing: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ReliabilityScreen()),
                ),
                child: Text(context.tr('lockscreen_bg_open')),
              ),
            ),
          if (on)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('lockscreen_style')),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final st in LockStyle.all)
                        ChoiceChip(
                          key: ValueKey('lockscreen_style_${st.id}'),
                          avatar: CircleAvatar(
                            radius: 8,
                            backgroundColor:
                                st.accent ??
                                LockScreenPage.colors[s.lockScreenColor] ??
                                Colors.red,
                          ),
                          label: Text(context.tr('lockscreen_style_${st.id}')),
                          selected: s.lockScreenStyle == st.id,
                          onSelected: (_) => s.setLockScreen(style: st.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(context.tr('lockscreen_face')),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final f in LockScreenPage.faces)
                        ChoiceChip(
                          key: ValueKey('lockscreen_face_$f'),
                          label: Text(context.tr('lockscreen_face_$f')),
                          selected: s.lockScreenFace == f,
                          onSelected: (_) => s.setLockScreen(face: f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.lockScreenStyle == 'classic'
                        ? context.tr('lockscreen_color')
                        : context.tr('lockscreen_style_color_hint'),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      for (final e in LockScreenPage.colors.entries)
                        Semantics(
                          button: true,
                          selected: s.lockScreenColor == e.key,
                          label: e.key,
                          child: InkWell(
                            key: ValueKey('lockscreen_color_${e.key}'),
                            customBorder: const CircleBorder(),
                            onTap: () => s.setLockScreen(color: e.key),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: e.value,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: s.lockScreenColor == e.key
                                      ? AppColors.text
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('lockscreen_preview'),
                    icon: const Icon(Icons.visibility_outlined),
                    label: Text(context.tr('lockscreen_preview')),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (ctx) => LockScreenPage(
                          onClose: () => Navigator.of(ctx).pop(),
                          onOpenApp: () => Navigator.of(ctx).pop(),
                        ),
                      ),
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
