// أشكال المسبحة (اختيارية): خرز دائري حول عدد كبير، قرص يتقدّم، وكهرمان
// على خيط. كلها رسم بالكود (خفيف على الموبايلات الضعيفة)، بلمعة وظل ناعم.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// لون الخرز مع لمعته (فاتح فوق، غامق تحت) حتى يبين مجسّم
class BeadPaint {
  BeadPaint(Color c)
    : base = c,
      light = Color.lerp(c, Colors.white, .55)!,
      dark = Color.lerp(c, Colors.black, .35)!;
  final Color base, light, dark;

  /// يرسم خرزة مجسّمة: تدرّج دائري، لمعة صغيرة، وظل خفيف
  void bead(Canvas c, Offset o, double r, {double glow = 0, bool dim = false}) {
    if (glow > 0) {
      c.drawCircle(
        o,
        r * (1.6 + glow * .4),
        Paint()
          ..color = base.withValues(alpha: .35 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
    c.drawCircle(
      o.translate(r * .12, r * .22),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: dim ? .10 : .28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .35),
    );
    final rect = Rect.fromCircle(center: o, radius: r);
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.35, -.45),
          radius: .95,
          colors: dim
              ? [
                  light.withValues(alpha: .35),
                  base.withValues(alpha: .22),
                  dark.withValues(alpha: .28),
                ]
              : [light, base, dark],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
    c.drawCircle(
      o.translate(-r * .32, -r * .36),
      r * .22,
      Paint()..color = Colors.white.withValues(alpha: dim ? .25 : .75),
    );
  }
}

/// المسبحة بشكلها المختار. الدكّة بأي مكان تعدّ وحدة.
class TasbeehLookView extends StatefulWidget {
  const TasbeehLookView({
    super.key,
    required this.look,
    required this.count,
    required this.target,
    required this.color,
    required this.onTap,
    this.size = 300,
    this.plain = false,
    this.panel,
    this.ink,
  });

  /// بس العدّاد (بدون «/ ٣٣» ونقاط الدورات): مسبحة شاشة القفل
  final bool plain;

  /// خلفية المربع ولون العدد (تصاميم شاشة القفل)، وإلا الغامق والأبيض
  final List<Color>? panel;
  final Color? ink;

  /// ring / disc / amber
  final String look;
  final int count;
  final int target;
  final Color color;
  final VoidCallback onTap;
  final double size;

  @override
  State<TasbeehLookView> createState() => _TasbeehLookViewState();
}

class _TasbeehLookViewState extends State<TasbeehLookView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  @override
  void didUpdateWidget(TasbeehLookView old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count) _a.forward(from: 0);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.target.clamp(1, 1 << 30);
    final inRound = widget.count % t;
    final rounds = widget.count ~/ t;
    final big = TextStyle(
      fontSize: widget.size * .2,
      fontWeight: FontWeight.w700,
      color: widget.ink ?? Colors.white,
      height: 1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final small = TextStyle(
      fontSize: widget.size * .055,
      color: (widget.ink ?? Colors.white).withValues(alpha: .7),
    );
    final number = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.num(widget.plain ? widget.count : inRound),
          key: const Key('look_count'),
          style: big,
        ),
        if (!widget.plain) Text('/ ${context.num(t)}', style: small),
        if (!widget.plain && rounds > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < rounds.clamp(0, 9); i++)
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
    final h = widget.look == 'amber' ? widget.size * 1.25 : widget.size;
    return Semantics(
      button: true,
      label: context.tr('tasbeeh_tap_label'),
      value: context.num(widget.count),
      child: GestureDetector(
        key: const ValueKey('tasbeeh_circle'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          key: Key('tasbeeh_look_${widget.look}'),
          width: widget.size + 24,
          height: h + 24,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors:
                  widget.panel ?? const [Color(0xFF1C2026), Color(0xFF0E1013)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: AnimatedBuilder(
            animation: _a,
            builder: (context, _) => Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(widget.size, h),
                  painter: switch (widget.look) {
                    'disc' => _DiscPainter(inRound / t, widget.color, _a.value),
                    'amber' => _AmberPainter(widget.color, _a.value),
                    _ => _RingPainter(inRound, t, widget.color, _a.value),
                  },
                ),
                if (widget.look == 'amber')
                  // الخيط على اليمين، والعدد على اليسار (بكل اللغات)
                  Positioned(
                    left: widget.size * .06,
                    width: widget.size * .5,
                    child: number,
                  )
                else
                  number,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// خرز على دائرة حول العدد، واللي انعدّ يضوي، وحلقة تقدّم ناعمة
class _RingPainter extends CustomPainter {
  _RingPainter(this.done, this.target, this.color, this.anim);
  final int done, target;
  final Color color;
  final double anim;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .42;
    final n = target.clamp(1, 33);
    final shown = target <= 33 ? done : (done * 33 / target).floor();
    final p = BeadPaint(color);
    final br = (2 * math.pi * r / n) * .32;
    // حلقة التقدّم
    final arc = Rect.fromCircle(center: c, radius: r * .7);
    canvas.drawArc(
      arc,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white.withValues(alpha: .08),
    );
    canvas.drawArc(
      arc,
      -math.pi / 2,
      2 * math.pi * done / target,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      final o = c + Offset(math.cos(a), math.sin(a)) * r;
      final lit = i < shown;
      final current = i == shown - 1;
      p.bead(
        canvas,
        o,
        br * (current ? 1 + .25 * (1 - anim) : 1),
        glow: current ? 1 - anim * .5 : 0,
        dim: !lit,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.done != done || o.anim != anim || o.color != color;
}

/// قرص: قطاع ملوّن يتقدّم حول الرقم (مثل المؤقت)
class _DiscPainter extends CustomPainter {
  _DiscPainter(this.v, this.color, this.anim);
  final double v;
  final Color color;
  final double anim;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .44;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.4),
          colors: [Color(0xFF3A3F47), Color(0xFF15181C)],
        ).createShader(rect),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * v,
      true,
      Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: -math.pi / 2 + 2 * math.pi * v.clamp(.01, 1),
          colors: [color.withValues(alpha: .15), color],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect),
    );
    // وجه القرص بالنص (حتى الرقم يبين واضح)
    canvas.drawCircle(
      c,
      r * .72,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, -.5),
          colors: [Color(0xFF2B2F36), Color(0xFF101215)],
        ).createShader(Rect.fromCircle(center: c, radius: r * .72)),
    );
    canvas.drawCircle(
      c,
      r * .72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: .12),
    );
    // لمعة فوق
    canvas.drawArc(
      rect.deflate(3),
      math.pi * 1.1,
      math.pi * .5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: .18 + .1 * (1 - anim)),
    );
  }

  @override
  bool shouldRepaint(_DiscPainter o) =>
      o.v != v || o.anim != anim || o.color != color;
}

/// كهرمان على خيط عمودي: الحبّات تنزل خطوة بكل دكّة
class _AmberPainter extends CustomPainter {
  _AmberPainter(this.color, this.anim);
  final Color color;
  final double anim;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * .72;
    final r = size.width * .13;
    final step = r * 2.15;
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = const Color(0xFF8E2A2A)
        ..strokeWidth = 2,
    );
    final p = BeadPaint(color);
    // الحركة: الخيط كله ينزل حبّة وحدة
    final shift = step * (1 - Curves.easeOut.transform(anim));
    for (var y = -step; y < size.height + step; y += step) {
      final cy = y + shift - step;
      final center = (cy - size.height / 2).abs() < step / 2;
      p.bead(canvas, Offset(x, cy), r, glow: center ? .6 : 0);
    }
  }

  @override
  bool shouldRepaint(_AmberPainter o) => o.anim != anim || o.color != color;
}

/// ثلاث جرار لتسبيح بعد الصلاة: كل جرة تمتلي خرز بعدد ذكرها
class TasbeehJars extends StatelessWidget {
  const TasbeehJars({
    super.key,
    required this.counts,
    required this.targets,
    required this.labels,
    required this.colors,
    required this.active,
  });
  final List<int> counts;
  final List<int> targets;
  final List<String> labels;
  final List<Color> colors;
  final int active;

  @override
  Widget build(BuildContext context) => Row(
    key: const Key('tasbeeh_jars'),
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      for (var i = 0; i < 3; i++)
        Column(
          children: [
            CustomPaint(
              size: const Size(92, 128),
              painter: _JarPainter(
                (counts[i] / targets[i]).clamp(0, 1).toDouble(),
                counts[i].clamp(0, targets[i]),
                colors[i],
                i == active,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              labels[i],
              style: TextStyle(
                fontWeight: i == active ? FontWeight.w700 : FontWeight.w400,
                color: i == active ? colors[i] : null,
              ),
            ),
            Text(
              '${context.num(counts[i].clamp(0, targets[i]))} / ${context.num(targets[i])}',
            ),
          ],
        ),
    ],
  );
}

class _JarPainter extends CustomPainter {
  _JarPainter(this.fill, this.n, this.color, this.active);
  final double fill;
  final int n;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(4, h * .14, w - 8, h * .86 - 2),
      const Radius.circular(18),
    );
    // الزجاج
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: .28),
            Colors.white.withValues(alpha: .08),
            Colors.white.withValues(alpha: .22),
          ],
        ).createShader(body.outerRect),
    );
    // الخرز جوه: صفوف من تحت لفوك
    final p = BeadPaint(color);
    const perRow = 5;
    final br = (w - 20) / perRow / 2;
    canvas.save();
    canvas.clipRRect(body);
    for (var i = 0; i < n; i++) {
      final row = i ~/ perRow, col = i % perRow;
      final cx = 10 + br + col * br * 2 + (row.isOdd ? br * .5 : 0);
      final cy = h - 6 - br - row * br * 1.75;
      p.bead(canvas, Offset(cx.clamp(br + 6, w - br - 6), cy), br * .92);
    }
    canvas.restore();
    // غطا الجرة وإطارها
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.4 : 1.4
        ..color = active ? color : Colors.white.withValues(alpha: .55),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * .2, 0, w * .6, h * .14),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.brown.withValues(alpha: .55),
    );
    // لمعة الزجاج
    canvas.drawLine(
      Offset(12, h * .25),
      Offset(12, h * .7),
      Paint()
        ..color = Colors.white.withValues(alpha: .5)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_JarPainter o) =>
      o.n != n || o.color != color || o.active != active;
}
