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

  Future<void> _theme(BuildContext context, String key) async {
    final s = AppScope.read(context);
    await s.setWidgetTheme(key);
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
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    key: const ValueKey('home_box_add'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.add_circle_outline),
                    label: Text(
                      context.tr('home_box_add'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    onPressed: () => _pin(context),
                  ),
                ),
              ),
            ),
            DialSizeCard(
              cardKey: const ValueKey('widget_size_card'),
              titleKey: 'widget_size',
              hintKey: 'widget_size_hint',
              value: s.widgetSize,
              onPick: (k) => _size(context, k),
            ),
            DialColorsCard(
              titleKey: 'widget_colors',
              value: s.widgetTheme,
              onPick: (k) => _theme(context, k),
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
                  title: Text(
                    context.tr('lock_times'),
                    style: _headStyle(context),
                  ),
                  value: s.lockTimesOn,
                  onChanged: (v) => s.setExtras(lockTimes: v),
                ),
                _Desc(context.tr('lock_times_hint')),
                if (s.lockTimesOn) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile(
                    secondary: const Icon(Icons.timer_outlined),
                    title: Text(context.tr('lock_countdown'), style: _subStyle),
                    value: s.lockCountdown,
                    onChanged: (v) => s.setExtras(lockCount: v),
                  ),
                  _Desc(context.tr('lock_countdown_hint')),
                  if (android) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      key: const ValueKey('lock_clock_switch'),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(context.tr('lock_face'), style: _subStyle),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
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
                          const SizedBox(height: 6),
                          Text(
                            context.tr('lock_face_hint'),
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.4,
                              color: AppColors.textSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // ساعة قفل الشاشة باختياراتها لحالها (مفصولة عن مربع
                    // الشاشة الرئيسية): بنفس البطاقة تحت «ساعة»
                    if (s.lockClock) ...[
                      DialStyleCard(
                        bare: true,
                        cardKey: const ValueKey('lock_dial_style_card'),
                        prefix: 'lockdial_',
                        style: s.lockDialStyle,
                        onStyle: (k) => s.setLockDial(style: k),
                      ),
                      DialSizeCard(
                        bare: true,
                        cardKey: const ValueKey('lock_dial_size_card'),
                        prefix: 'lockdial_size_',
                        titleKey: 'lock_dial_size',
                        value: s.lockDialSize,
                        onPick: (k) => s.setLockDial(size: k),
                      ),
                      DialColorsCard(
                        bare: true,
                        prefix: 'lockdial_theme_',
                        titleKey: 'lock_dial_colors',
                        value: s.lockDialTheme,
                        onPick: (k) => s.setLockDial(theme: k),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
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
    this.prefix = 'wsize_',
    required this.sizeKey,
    required this.selected,
    required this.onTap,
  });
  final String prefix;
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
        key: ValueKey('$prefix$sizeKey'),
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
    this.prefix = 'wtheme_',
    required this.option,
    required this.selected,
    required this.onTap,
  });
  final String prefix;
  final WidgetThemeOption option;
  final bool selected;
  final VoidCallback onTap;

  /// دائرة لون صغيرة؛ اسم اللون المختار يظهر مرة وحدة تحت الألوان
  @override
  Widget build(BuildContext context) {
    final name = context.tr('wtheme_${option.key}');
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      child: InkWell(
        key: ValueKey('$prefix${option.key}'),
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [option.from, option.to],
            ),
            border: Border.all(
              color: selected ? AppColors.text : Colors.transparent,
              width: 3,
            ),
          ),
          child: selected
              ? Icon(Icons.check_rounded, color: option.text, size: 22)
              : null,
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

  /// ٢٨ ك١ (أحمد): التلفون سكّر «شاشة الجودي» وهي مشغّلة
  bool _stopped = false;
  DateTime? _lastShown;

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
    final st = await LockScreenService.status();
    if (!mounted) return;
    final stopped = s.lockScreenOn && ok && !st.running;
    setState(() {
      _stopped = stopped;
      _lastShown = st.lastShown;
    });
    // متوقفة: ما نشغّلها بصمت، نبين التنبيه وهو يضغط «تشغيل»
    if (!stopped) await LockScreenService.apply(s);
  }

  Future<void> _restart() async {
    final s = AppScope.read(context);
    await LockScreenService.apply(s);
    await Future<void>.delayed(const Duration(seconds: 1));
    final st = await LockScreenService.status();
    if (!mounted) return;
    setState(() => _stopped = s.lockScreenOn && !st.running);
  }

  String _when(BuildContext context, DateTime t) {
    final now = DateTime.now();
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(t));
    final sameDay =
        t.year == now.year && t.month == now.month && t.day == now.day;
    if (sameDay) return time;
    return '${MaterialLocalizations.of(context).formatShortDate(t)} $time';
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
            title: Text(
              context.tr('lockscreen_title'),
              style: _headStyle(context),
            ),
            value: on,
            onChanged: _toggle,
          ),
          _Desc(context.tr('lockscreen_hint')),
          if (on && !_allowed)
            _NoteBox(
              icon: Icons.warning_amber_rounded,
              text: context.tr('lockscreen_need_perm'),
              button: context.tr('lockscreen_allow'),
              onPressed: LockScreenService.askPermission,
            ),
          if (on && _allowed && _stopped)
            _NoteBox(
              key: const ValueKey('lock_screen_stopped'),
              icon: Icons.warning_amber_rounded,
              text: context.tr('lockscreen_stopped'),
              button: context.tr('lockscreen_start'),
              onPressed: _restart,
            ),
          if (on && _allowed && _lastShown != null)
            Padding(
              key: const ValueKey('lock_screen_last_shown'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                context.tr('lockscreen_last_shown', {
                  'time': _when(context, _lastShown!),
                }),
                style: TextStyle(fontSize: 13, color: AppColors.textSoft),
              ),
            ),
          if (on && _allowed)
            _NoteBox(
              key: const ValueKey('lock_screen_bg_hint'),
              icon: Icons.battery_saver_rounded,
              text: context.tr('lockscreen_bg_hint'),
              button: context.tr('lockscreen_bg_open'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReliabilityScreen()),
              ),
            ),
          if (on) ...[
            const Divider(height: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('lockscreen_style'), style: _subStyle),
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
                  const SizedBox(height: 14),
                  Text(context.tr('lockscreen_face'), style: _subStyle),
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
                  const SizedBox(height: 14),
                  Text(
                    s.lockScreenStyle == 'classic'
                        ? context.tr('lockscreen_color')
                        : context.tr('lockscreen_style_color_hint'),
                    style: _subStyle,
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
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      key: const ValueKey('lockscreen_preview'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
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
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

TextStyle? _headStyle(BuildContext context) => Theme.of(
  context,
).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);

const _subStyle = TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700);

/// شرح المفتاح بعرض البطاقة كله (مو محشور بين الأيقونة والمفتاح)
class _Desc extends StatelessWidget {
  const _Desc(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    child: Text(
      text,
      style: TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.textSoft),
    ),
  );
}

/// تنبيه صغير ملوّن: الكلام بعرض كامل، والزر تحته
class _NoteBox extends StatelessWidget {
  const _NoteBox({
    super.key,
    required this.icon,
    required this.text,
    required this.button,
    required this.onPressed,
  });
  final IconData icon;
  final String text;
  final String button;
  final VoidCallback onPressed;

  /// سطر عادي بعرض البطاقة، وزر صغير بآخره
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSoft),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColors.textSoft,
              ),
            ),
          ),
          TextButton(onPressed: onPressed, child: Text(button)),
        ],
      ),
    );
  }
}

/// شكل ساعة المواقيت. نفس البطاقة بصفحتين، وكل صفحة
/// تحفظ اختيارها لحالها (المربع أو ساعة قفل الشاشة).
class DialStyleCard extends StatelessWidget {
  const DialStyleCard({
    super.key,
    this.bare = false,
    this.cardKey,
    this.prefix = '',
    required this.style,
    required this.onStyle,
  });
  final Key? cardKey;
  final bool bare;
  final String prefix;
  final String style;
  final ValueChanged<String> onStyle;

  @override
  Widget build(BuildContext context) {
    final inner = Padding(
      padding: bare
          ? const EdgeInsets.fromLTRB(16, 12, 16, 4)
          : const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('clock_style'),
            style: bare ? _subStyle : Theme.of(context).textTheme.titleMedium,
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
                  key: ValueKey('${prefix}clock_$k'),
                  avatar: Icon(icon, size: 20),
                  label: Text(
                    context.tr('clock_$k'),
                    style: const TextStyle(fontSize: 16),
                  ),
                  selected: style == k,
                  onSelected: (_) => onStyle(k),
                ),
            ],
          ),
        ],
      ),
    );
    return bare
        ? KeyedSubtree(key: cardKey, child: inner)
        : Card(key: cardKey, child: inner);
  }
}

/// حجم الكتابة: عادي، كبير، كبير جدًا
class DialSizeCard extends StatelessWidget {
  const DialSizeCard({
    super.key,
    this.bare = false,
    this.cardKey,
    this.prefix = 'wsize_',
    required this.titleKey,
    this.hintKey,
    required this.value,
    required this.onPick,
  });
  final Key? cardKey;
  final bool bare;
  final String prefix;
  final String titleKey;
  final String? hintKey;
  final String value;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final inner = Padding(
      padding: bare
          ? const EdgeInsets.fromLTRB(16, 12, 16, 4)
          : const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(titleKey),
            style: bare ? _subStyle : Theme.of(context).textTheme.titleMedium,
          ),
          if (hintKey != null) ...[
            const SizedBox(height: 2),
            Text(
              context.tr(hintKey!),
              style: TextStyle(fontSize: 14, color: AppColors.textSoft),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              for (final k in SettingsService.widgetSizes)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _SizeTile(
                      prefix: prefix,
                      sizeKey: k,
                      selected: value == k,
                      onTap: () => onPick(k),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    return bare
        ? KeyedSubtree(key: cardKey, child: inner)
        : Card(key: cardKey, child: inner);
  }
}

/// الألوان الـ١٢
class DialColorsCard extends StatelessWidget {
  const DialColorsCard({
    super.key,
    this.bare = false,
    this.prefix = 'wtheme_',
    required this.titleKey,
    required this.value,
    required this.onPick,
  });
  final bool bare;
  final String prefix;
  final String titleKey;
  final String value;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final inner = Padding(
      padding: bare
          ? const EdgeInsets.fromLTRB(16, 12, 16, 4)
          : const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(titleKey),
            style: bare ? _subStyle : Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final t in kWidgetThemes)
                _ThemeTile(
                  prefix: prefix,
                  option: t,
                  selected: value == t.key,
                  onTap: () => onPick(t.key),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('wtheme_${widgetThemeOf(value).key}'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
    return bare
        ? KeyedSubtree(key: null, child: inner)
        : Card(key: null, child: inner);
  }
}
