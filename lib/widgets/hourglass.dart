import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// ساعة رملية للوقت الباقي للصلاة الجاية: الرمل اللي فوك هو الباقي،
/// واللي تحت هو اللي مضى من بعد الصلاة اللي فاتت. الرمل ينزل بخيط
/// رفيع وحبّات تلمع (حركة خفيفة تتوقف إذا الجهاز طالب تقليل الحركة).
class HourglassView extends StatefulWidget {
  const HourglassView({
    super.key,
    required this.fraction,
    this.height = 150,
    this.sand = const Color(0xFFE8B04A),
    this.frame = const Color(0xFF7A4A26),
  });

  /// كم مضى من الفترة: صفر بعد الأذان مباشرة، وواحد عند الأذان الجاي
  final double fraction;
  final double height;
  final Color sand;
  final Color frame;

  @override
  State<HourglassView> createState() => _HourglassViewState();
}

class _HourglassViewState extends State<HourglassView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    return Semantics(
      label: '${(widget.fraction.clamp(0, 1) * 100).round()}%',
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            key: const Key('hourglass'),
            size: Size(h * 0.62, h),
            painter: HourglassPainter(
              fraction: widget.fraction,
              t: _c.value,
              sand: widget.sand,
              frame: widget.frame,
            ),
          ),
        ),
      ),
    );
  }
}

class HourglassPainter extends CustomPainter {
  HourglassPainter({
    required this.fraction,
    required this.t,
    required this.sand,
    required this.frame,
  });
  final double fraction;
  final double t;
  final Color sand;
  final Color frame;

  /// شكل الزجاج: فقاعتين ورقبة ضيقة بالنص
  static Path glass(Rect r) {
    final cx = r.center.dx;
    final w = r.width / 2;
    final top = r.top;
    final bot = r.bottom;
    final mid = r.center.dy;
    final neck = w * 0.07;
    return Path()
      ..moveTo(cx - w * 0.86, top)
      ..lineTo(cx + w * 0.86, top)
      ..cubicTo(
        cx + w * 1.06,
        top + r.height * 0.20,
        cx + w * 0.30,
        mid - r.height * 0.10,
        cx + neck,
        mid,
      )
      ..cubicTo(
        cx + w * 0.30,
        mid + r.height * 0.10,
        cx + w * 1.06,
        bot - r.height * 0.20,
        cx + w * 0.86,
        bot,
      )
      ..lineTo(cx - w * 0.86, bot)
      ..cubicTo(
        cx - w * 1.06,
        bot - r.height * 0.20,
        cx - w * 0.30,
        mid + r.height * 0.10,
        cx - neck,
        mid,
      )
      ..cubicTo(
        cx - w * 0.30,
        mid - r.height * 0.10,
        cx - w * 1.06,
        top + r.height * 0.20,
        cx - w * 0.86,
        top,
      )
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final f = fraction.clamp(0.0, 1.0);
    final w = size.width;
    final h = size.height;
    final cap = h * 0.075;
    final g = Rect.fromLTRB(w * 0.08, cap * 0.9, w * 0.92, h - cap * 0.9);
    final mid = g.center.dy;
    final cx = g.center.dx;
    final path = glass(g);

    // ظل ناعم تحت الساعة
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h - cap * 0.25),
        width: w * 1.05,
        height: cap * 0.9,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // الزجاج من جوه
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: .10),
            Colors.white.withValues(alpha: .26),
            Colors.white.withValues(alpha: .08),
          ],
          stops: const [0, .45, 1],
        ).createShader(g),
    );

    final sandPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(sand, Colors.white, .35)!,
          sand,
          Color.lerp(sand, Colors.brown, .30)!,
        ],
      ).createShader(g);

    canvas.save();
    canvas.clipPath(path);
    // الرمل اللي فوك: ينقص من فوك لتحت (الباقي)
    final upH = (mid - g.top) * 0.86;
    final remain = 1 - f;
    if (remain > 0.002) {
      final level = mid - upH * math.pow(remain, 0.75);
      final top = Path()
        ..moveTo(g.left, level + 2)
        ..quadraticBezierTo(cx, level - 3, g.right, level + 2)
        ..lineTo(g.right, mid)
        ..lineTo(g.left, mid)
        ..close();
      canvas.drawPath(top, sandPaint);
    }
    // الرمل اللي تحت: كومة تعلى (اللي مضى)
    final lowH = (g.bottom - mid) * 0.80;
    if (f > 0.002) {
      final base = g.bottom - lowH * 0.30 * math.pow(f, 0.8);
      final peak = g.bottom - lowH * math.pow(f, 0.8);
      final mound = Path()
        ..moveTo(g.left, g.bottom)
        ..lineTo(g.left, base)
        ..quadraticBezierTo(cx - w * 0.12, peak, cx, peak)
        ..quadraticBezierTo(cx + w * 0.12, peak, g.right, base)
        ..lineTo(g.right, g.bottom)
        ..close();
      canvas.drawPath(mound, sandPaint);
    }
    // خيط الرمل النازل وحبات تلمع
    if (f > 0.0 && f < 1.0) {
      final peak = g.bottom - lowH * math.pow(f, 0.8);
      final stream = Paint()
        ..color = Color.lerp(sand, Colors.white, .25)!
        ..strokeWidth = math.max(1.2, w * 0.018);
      canvas.drawLine(Offset(cx, mid), Offset(cx, peak), stream);
      final dot = Paint()..color = Colors.white.withValues(alpha: .85);
      for (var i = 0; i < 4; i++) {
        final p = (t + i / 4) % 1.0;
        canvas.drawCircle(
          Offset(cx + math.sin((p + i) * 9) * 1.2, mid + (peak - mid) * p),
          w * 0.012,
          dot,
        );
      }
      final rnd = math.Random(7);
      for (var i = 0; i < 9; i++) {
        final a = rnd.nextDouble();
        final tw = (math.sin((t + a) * math.pi * 2) + 1) / 2;
        canvas.drawCircle(
          Offset(
            g.left + g.width * (0.2 + 0.6 * rnd.nextDouble()),
            mid - upH * 0.9 * rnd.nextDouble(),
          ),
          w * 0.008 * (0.5 + tw),
          Paint()..color = sand.withValues(alpha: .25 + .55 * tw),
        );
      }
    }
    canvas.restore();

    // حافة الزجاج ولمعة
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.02)
        ..color = Colors.white.withValues(alpha: .55),
    );
    final shine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.04
      ..color = Colors.white.withValues(alpha: .45);
    canvas.drawArc(
      Rect.fromLTRB(g.left + w * 0.10, g.top + h * 0.04, cx, mid - h * 0.06),
      math.pi * 0.95,
      math.pi * 0.45,
      false,
      shine,
    );
    canvas.drawArc(
      Rect.fromLTRB(g.left + w * 0.10, mid + h * 0.06, cx, g.bottom - h * 0.04),
      math.pi * 0.62,
      math.pi * 0.42,
      false,
      shine..color = Colors.white.withValues(alpha: .30),
    );

    // الغطاء الخشبي فوك وتحت
    for (final y in [0.0, h - cap]) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, y, w, cap),
        Radius.circular(cap * 0.45),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(frame, Colors.white, .35)!,
              frame,
              Color.lerp(frame, Colors.black, .35)!,
            ],
          ).createShader(r.outerRect),
      );
      canvas.drawLine(
        Offset(w * 0.08, y + cap * 0.28),
        Offset(w * 0.92, y + cap * 0.28),
        Paint()
          ..color = Colors.white.withValues(alpha: .35)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(HourglassPainter o) =>
      o.fraction != fraction || o.t != t || o.sand != sand || o.frame != frame;
}
