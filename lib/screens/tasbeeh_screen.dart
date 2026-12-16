import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/strings.dart';
import '../services/feel_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'prayer_tasbeeh_screen.dart';

class TasbeehPhrase {
  final String key;
  final String text;
  const TasbeehPhrase(this.key, this.text);
}

/// لإضافة تسبيحة جديدة: زيد سطر هنا بمفتاح جديد (key) ما مستخدم قبل
const List<TasbeehPhrase> kTasbeeh = [
  TasbeehPhrase('subhan', 'سُبْحَانَ اللَّهِ'),
  TasbeehPhrase('hamd', 'الْحَمْدُ لِلَّهِ'),
  TasbeehPhrase('akbar', 'اللَّهُ أَكْبَرُ'),
  TasbeehPhrase('istighfar', 'أَسْتَغْفِرُ اللَّهَ'),
  TasbeehPhrase('salawat', 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ'),
];

/// أهداف العدّ الجاهزة
const List<int> kTasbeehTargets = [33, 99, 100, 1000];

/// المسبحة الإلكترونية: العدد ينحفظ لكل تسبيحة.
/// كل الإحساس اختياري: الاهتزاز وقوته، صوت الحبّة، الهدف، والعدّ بدون نظر.
class TasbeehScreen extends StatefulWidget {
  /// التسبيحة اللي تنفتح أول (مثلاً من تذكير الصلاة على النبي ﷺ)
  final String? initialKey;
  const TasbeehScreen({super.key, this.initialKey});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  late int _selected = widget.initialKey == null
      ? 0
      : kTasbeeh
            .indexWhere((p) => p.key == widget.initialKey)
            .clamp(0, kTasbeeh.length - 1);
  final _beads = GlobalKey<_BeadStringState>();

  TasbeehPhrase get _phrase => kTasbeeh[_selected];

  void _count(SettingsService s) {
    tasbeehCount(s, _phrase.key);
    _beads.currentState?.slide();
  }

  Future<void> _reset(SettingsService s) async {
    final ok = await confirmAction(
      context,
      title: context.tr('tasbeeh_reset_title'),
      message: context.tr('tasbeeh_reset_message', {'name': _phrase.text}),
      confirmLabel: context.tr('tasbeeh_reset_confirm'),
    );
    if (!ok) return;
    await s.setTasbeehCount(_phrase.key, 0);
    if (mounted) showSnack(context, context.tr('tasbeeh_reset_done'));
  }

  void _openBlind() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TasbeehBlindScreen(phrase: _phrase)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final count = s.tasbeehCount(_phrase.key);
    final total = kTasbeeh.fold<int>(0, (a, p) => a + s.tasbeehCount(p.key));
    final size = MediaQuery.of(context).size;
    final circle = (size.width * 0.58).clamp(190.0, 300.0);
    final target = s.tasbeehTarget;
    final inRound = count % target;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tasbeeh_title')),
        actions: [
          IconButton(
            tooltip: context.tr('tasbeeh_blind'),
            icon: const Icon(Icons.touch_app_outlined),
            onPressed: _openBlind,
          ),
          IconButton(
            tooltip: context.tr('tasbeeh_feel_title'),
            icon: const Icon(Icons.tune),
            onPressed: () => showTasbeehFeelSheet(context),
          ),
          IconButton(
            tooltip: context.tr('tasbeeh_reset'),
            icon: const Icon(Icons.restart_alt),
            onPressed: () => _reset(s),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // تسبيح بعد الصلاة: 33 ثم 33 ثم 33 ثم تمام المئة، كل وحدة بعدادها
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PrayerTasbeehScreen()),
            ),
            icon: const Icon(Icons.mosque_rounded),
            label: Text(context.tr('ptas_open')),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < kTasbeeh.length; i++)
                ChoiceChip(
                  label: Text(
                    kTasbeeh[i].text,
                    style: TextStyle(
                      fontFamily: AppTheme.duaFont,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: i == _selected
                          ? AppColors.white
                          : AppColors.primary,
                    ),
                  ),
                  selected: i == _selected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  showCheckmark: false,
                  side: BorderSide(color: AppColors.accent),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  onSelected: (_) => setState(() => _selected = i),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            _phrase.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.duaFont,
              fontSize: 36,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Semantics(
              button: true,
              label: context.tr('tasbeeh_tap_label'),
              child: GestureDetector(
                key: const ValueKey('tasbeeh_circle'),
                onTap: () => _count(s),
                child: SizedBox(
                  width: circle + 18,
                  height: circle + 18,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: inRound / target,
                          strokeWidth: 7,
                          backgroundColor: AppColors.accentSoft,
                          color: AppColors.accent,
                        ),
                      ),
                      Container(
                        width: circle,
                        height: circle,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [AppColors.primaryMid, AppColors.primary],
                          ),
                          border: Border.all(color: AppColors.accent, width: 5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x44000000),
                              blurRadius: 16,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.num(count),
                              style: TextStyle(
                                fontSize: 68,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accent,
                              ),
                            ),
                            Text(
                              context.tr('tasbeeh_of', {
                                'n': context.num(inRound),
                                't': context.num(target),
                              }),
                              style: TextStyle(
                                fontSize: 17,
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          BeadString(key: _beads, onSwipe: () => _count(s)),
          Text(
            context.tr('tasbeeh_swipe_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: AppColors.textSoft),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final t in kTasbeehTargets)
                ChoiceChip(
                  label: Text(context.num(t)),
                  selected: target == t,
                  onSelected: (_) => s.setTasbeehFeel(target: t),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final p in kTasbeeh)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              p.text,
                              style: const TextStyle(
                                fontFamily: AppTheme.duaFont,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          Text(
                            context.num(s.tasbeehCount(p.key)),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(),
                  Row(
                    children: [
                      Text(
                        context.tr('tasbeeh_total'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        context.num(total),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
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

/// يزيد العدّ ويعطي الإحساس اللي اختاره المستخدم (نبضة أقوى عند الهدف).
void tasbeehCount(SettingsService s, String key) {
  final next = s.tasbeehCount(key) + 1;
  if (next % s.tasbeehTarget == 0) {
    FeelService.pulse(s.tasbeehHaptic);
  } else {
    FeelService.tick(s.tasbeehHaptic);
  }
  if (s.tasbeehClick) FeelService.click();
  s.setTasbeehCount(key, next);
}

/// إعدادات إحساس السبحة (تنطبق على الأذكار هم)
Future<void> showTasbeehFeelSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final s = AppScope.of(ctx);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ctx.tr('tasbeeh_feel_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                ctx.tr('tasbeeh_haptic'),
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final h in const ['off', 'light', 'medium'])
                    ChoiceChip(
                      label: Text(ctx.tr('tasbeeh_haptic_$h')),
                      selected: s.tasbeehHaptic == h,
                      onSelected: (_) {
                        s.setTasbeehFeel(haptic: h);
                        FeelService.tick(h);
                      },
                    ),
                ],
              ),
              Text(
                ctx.tr('tasbeeh_haptic_hint'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ctx.tr('tasbeeh_click')),
                subtitle: Text(ctx.tr('tasbeeh_click_hint')),
                value: s.tasbeehClick,
                onChanged: (v) {
                  s.setTasbeehFeel(click: v);
                  if (v) FeelService.click();
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ctx.tr('tasbeeh_volume')),
                subtitle: Text(ctx.tr('tasbeeh_volume_hint')),
                value: s.tasbeehVolumeKeys,
                onChanged: (v) => s.setTasbeehFeel(volumeKeys: v),
              ),
              const SizedBox(height: 6),
              Text(
                ctx.tr('tasbeeh_target_hint'),
                style: TextStyle(fontSize: 14, color: AppColors.textSoft),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// خيط حبّات مثل السبحة الحقيقية: ينزلق حبّة وحدة ويا كل عدّة،
/// والسحب عليه يعدّ هم.
class BeadString extends StatefulWidget {
  final VoidCallback onSwipe;
  const BeadString({super.key, required this.onSwipe});
  @override
  State<BeadString> createState() => _BeadStringState();
}

class _BeadStringState extends State<BeadString>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  int _passed = 0;
  double _drag = 0;

  void slide() {
    _passed++;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (d) {
        // السحب باتجاه القراءة (يمين لليسار بالعربي) يعدّ
        _drag += rtl ? -d.delta.dx : d.delta.dx;
        if (_drag > 34) {
          _drag = 0;
          widget.onSwipe();
        } else if (_drag < -34) {
          _drag = 0;
        }
      },
      onHorizontalDragEnd: (_) => _drag = 0,
      child: SizedBox(
        height: 86,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _BeadPainter(
              shift: Curves.easeOut.transform(_c.value),
              passed: _passed,
              rtl: rtl,
              bead: AppColors.primary,
              beadLight: AppColors.primaryMid,
              mark: AppColors.accent,
              thread: AppColors.textSoft,
            ),
          ),
        ),
      ),
    );
  }
}

class _BeadPainter extends CustomPainter {
  final double shift;
  final int passed;
  final bool rtl;
  final Color bead, beadLight, mark, thread;
  _BeadPainter({
    required this.shift,
    required this.passed,
    required this.rtl,
    required this.bead,
    required this.beadLight,
    required this.mark,
    required this.thread,
  });

  static const double r = 13;
  static const double gap = 33;

  Offset _at(Size size, double x) {
    // خيط متدلّي شوية مثل السبحة بين إيدين
    final w = size.width;
    final t = (x / w).clamp(0.0, 1.0);
    final sag = 22 * math.sin(t * math.pi);
    return Offset(x, 26 + sag);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = thread.withValues(alpha: .45)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(0, _at(size, 0).dy);
    for (double x = 0; x <= size.width; x += 6) {
      final p = _at(size, x);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, line);

    final dir = rtl ? -1.0 : 1.0;
    final n = (size.width / gap).ceil() + 2;
    final start = rtl ? size.width + gap : -gap;
    for (var i = 0; i < n; i++) {
      final x = start + dir * (i * gap + shift * gap);
      if (x < -r || x > size.width + r) continue;
      final c = _at(size, x);
      // كل ١١ حبّة وحدة مميّزة مثل الفاصلة بالسبحة
      final index = passed - i;
      final special = index % 11 == 0;
      final paint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.4),
          colors: special ? [Colors.white, mark] : [beadLight, bead],
        ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(
        c.translate(0, 2),
        r,
        Paint()..color = const Color(0x22000000),
      );
      canvas.drawCircle(c, special ? r + 1.5 : r, paint);
    }
  }

  @override
  bool shouldRepaint(_BeadPainter o) =>
      o.shift != shift || o.passed != passed || o.bead != bead;
}

/// وضع العدّ بدون نظر: الضغط بأي مكان يعدّ، وأزرار الصوت إذا مفعّلة.
/// الشاشة تبقى شاغلة حتى ما تنطفي أثناء التسبيح.
class TasbeehBlindScreen extends StatefulWidget {
  final TasbeehPhrase phrase;
  const TasbeehBlindScreen({super.key, required this.phrase});
  @override
  State<TasbeehBlindScreen> createState() => _TasbeehBlindScreenState();
}

class _TasbeehBlindScreenState extends State<TasbeehBlindScreen> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(SettingsService s, KeyEvent e) {
    if (!s.tasbeehVolumeKeys) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.audioVolumeUp &&
        k != LogicalKeyboardKey.audioVolumeDown) {
      return KeyEventResult.ignored;
    }
    // نعدّ عند الضغط بس، ونمنع تغيير الصوت
    if (e is KeyDownEvent) tasbeehCount(s, widget.phrase.key);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final count = s.tasbeehCount(widget.phrase.key);
    final target = s.tasbeehTarget;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, e) => _onKey(s, e),
      child: Scaffold(
        backgroundColor: Color.lerp(AppColors.primary, Colors.black, .55),
        body: Semantics(
          button: true,
          label: context.tr('tasbeeh_tap_label'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => tasbeehCount(s, widget.phrase.key),
            child: SafeArea(
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.phrase.text,
                          style: TextStyle(
                            fontFamily: AppTheme.duaFont,
                            fontSize: 30,
                            color: AppColors.accentSoft,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.num(count),
                          style: TextStyle(
                            fontSize: 96,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent,
                          ),
                        ),
                        Text(
                          context.tr('tasbeeh_of', {
                            'n': context.num(count % target),
                            't': context.num(target),
                          }),
                          style: const TextStyle(
                            fontSize: 20,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Text(
                            s.tasbeehVolumeKeys
                                ? '${context.tr('tasbeeh_blind_hint')}\n${context.tr('tasbeeh_volume_on')}'
                                : context.tr('tasbeeh_blind_hint'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white60,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    child: IconButton(
                      tooltip: context.tr('tasbeeh_blind_exit'),
                      iconSize: 30,
                      color: Colors.white70,
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
