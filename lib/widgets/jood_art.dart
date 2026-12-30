import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// رسوم «الجودي» لجود: كلها مرسومة بالكود (بدون صور ولا وجوه)، بألوان
/// دافئة من البرتقالي للأصفر والوردي. اختيارية: ركن الأطفال يبقى كما هو
/// إلا إذا اختار المستخدم «رسوم دافئة» أو «رسوم ليلية» من «الألوان والشكل».
class JoodPalette {
  const JoodPalette._();
  static const orange = Color(0xFFF08A24);
  static const amber = Color(0xFFF6B443);
  static const yellow = Color(0xFFF7D154);
  static const pink = Color(0xFFEE6F8E);
  static const rose = Color(0xFFF6A5B3);
  static const coral = Color(0xFFE8654A);
  static const cream = Color(0xFFFFF6E8);
  static const brown = Color(0xFF9C5B34);
  static const teal = Color(0xFF3BB3A5);
  static const sky = Color(0xFF6EC1E4);
  static const plum = Color(0xFF3A2E63);
  static const plumLight = Color(0xFF5B3F79);
}

/// صورة قسم من ركن الأطفال (الوضوء، الصلاة، السور...). [night] للرسوم الليلية.
class KidArt extends StatelessWidget {
  const KidArt({
    super.key,
    required this.id,
    required this.color,
    this.night = false,
    this.size = 86,
  });
  final String id;
  final Color color;
  final bool night;
  final double size;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      key: ValueKey('kid_art_$id'),
      size: Size.square(size),
      painter: KidArtPainter(id, color, night: night),
    ),
  );
}

class KidArtPainter extends CustomPainter {
  const KidArtPainter(this.id, this.color, {this.night = false});
  final String id;
  final Color color;
  final bool night;

  @override
  bool shouldRepaint(KidArtPainter o) =>
      o.id != id || o.color != color || o.night != night;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final ox = (size.width - s) / 2, oy = (size.height - s) / 2;
    Offset p(double x, double y) => Offset(ox + x * s, oy + y * s);
    Rect r(double l, double t, double rr, double b) =>
        Rect.fromPoints(p(l, t), p(rr, b));

    // الأرضية: مربع مدوّر بتدرّج دافي (أو ليلي) ممزوج بلون القسم
    final bg = RRect.fromRectAndRadius(r(0, 0, 1, 1), Radius.circular(s * .26));
    final top = night
        ? Color.lerp(JoodPalette.plum, color, .18)!
        : Color.lerp(JoodPalette.cream, color, .28)!;
    final bottom = night
        ? Color.lerp(JoodPalette.plumLight, color, .3)!
        : Color.lerp(JoodPalette.rose, color, .32)!;
    canvas.drawRRect(
      bg,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(bg.outerRect),
    );
    canvas.save();
    canvas.clipRRect(bg);
    if (night) _sparkles(canvas, p, s, 7);

    switch (id) {
      case 'wudu':
        _wudu(canvas, p, r, s);
      case 'prayer':
        _rug(canvas, p, r, s);
      case 'surahs':
        _rehal(canvas, p, r, s);
      case 'pillars':
        _pillars(canvas, p, r, s);
      case 'duas':
        _lantern(canvas, p, r, s);
      case 'prophets':
        _ark(canvas, p, r, s);
      default:
        _star(canvas, p, r, s);
    }
    canvas.restore();
  }

  void _sparkles(Canvas c, Offset Function(double, double) p, double s, int n) {
    final rnd = math.Random(id.hashCode);
    final paint = Paint()..color = Colors.white.withValues(alpha: .8);
    for (var i = 0; i < n; i++) {
      final at = p(.08 + rnd.nextDouble() * .84, .06 + rnd.nextDouble() * .3);
      starPath(c, at, s * (.018 + rnd.nextDouble() * .02), paint);
    }
  }

  // ───── الوضوء: إبريق يصبّ قطرات بطشت ─────
  void _wudu(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    // الطشت
    final bowl = Path()
      ..moveTo(p(.16, .7).dx, p(.16, .7).dy)
      ..quadraticBezierTo(
        p(.5, 1.02).dx,
        p(.5, 1.02).dy,
        p(.84, .7).dx,
        p(.84, .7).dy,
      )
      ..close();
    c.drawPath(bowl, Paint()..color = JoodPalette.teal);
    c.drawOval(r(.16, .65, .84, .75), Paint()..color = const Color(0xFF7FD6CB));
    c.drawOval(r(.22, .67, .78, .73), Paint()..color = const Color(0xFFBFEFF5));
    // الإبريق
    final body = r(.18, .26, .52, .6);
    c.drawPath(
      Path()
        ..moveTo(p(.4, .44).dx, p(.4, .44).dy)
        ..cubicTo(
          p(.58, .42).dx,
          p(.58, .42).dy,
          p(.66, .34).dx,
          p(.66, .34).dy,
          p(.76, .3).dx,
          p(.76, .3).dy,
        ),
      Paint()
        ..color = JoodPalette.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .055
        ..strokeCap = StrokeCap.round,
    );
    c.drawPath(
      Path()..addArc(r(.1, .3, .26, .5), math.pi * .5, math.pi),
      Paint()
        ..color = JoodPalette.coral
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .04,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(r(.28, .17, .42, .29), Radius.circular(s * .02)),
      Paint()..color = JoodPalette.coral,
    );
    c.drawOval(r(.25, .14, .45, .19), Paint()..color = JoodPalette.amber);
    c.drawOval(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [JoodPalette.orange, JoodPalette.coral],
        ).createShader(body),
    );
    c.drawRect(r(.19, .4, .51, .45), Paint()..color = JoodPalette.yellow);
    c.drawOval(
      r(.24, .3, .32, .38),
      Paint()..color = Colors.white.withValues(alpha: .45),
    );
    // القطرات
    final drop = Paint()..color = const Color(0xFF8FD3F4);
    for (final (x, y, rr) in const [
      (.77, .42, .025),
      (.75, .52, .03),
      (.78, .61, .022),
    ]) {
      dropPath(c, p(x, y), s * rr, drop);
    }
  }

  // ───── الصلاة: سجادة بمحراب ─────
  void _rug(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    final fringe = Paint()
      ..color = JoodPalette.cream
      ..strokeWidth = s * .014
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 8; i++) {
      final x = .27 + i * .058;
      c.drawLine(p(x, .1), p(x, .15), fringe);
      c.drawLine(p(x, .85), p(x, .9), fringe);
    }
    final rug = RRect.fromRectAndRadius(
      r(.24, .14, .76, .86),
      Radius.circular(s * .03),
    );
    c.drawRRect(rug, Paint()..color = const Color(0xFFD9475F));
    c.drawRRect(
      rug.deflate(s * .03),
      Paint()
        ..color = JoodPalette.yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .018,
    );
    c.drawRRect(rug.deflate(s * .05), Paint()..color = JoodPalette.coral);
    final arch = pointedArch(r(.33, .22, .67, .64));
    c.drawPath(arch, Paint()..color = JoodPalette.cream);
    c.drawPath(
      arch,
      Paint()
        ..color = JoodPalette.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .014,
    );
    // قنديل صغير بالمحراب
    c.drawLine(
      p(.5, .3),
      p(.5, .38),
      Paint()
        ..color = JoodPalette.brown
        ..strokeWidth = s * .01,
    );
    c.drawCircle(p(.5, .42), s * .04, Paint()..color = JoodPalette.amber);
    c.drawCircle(
      p(.5, .42),
      s * .07,
      Paint()..color = JoodPalette.yellow.withValues(alpha: .35),
    );
    // شريط معيّنات
    final dia = Paint()..color = JoodPalette.yellow;
    for (var i = 0; i < 5; i++) {
      final cx = .34 + i * .08;
      c.drawPath(
        Path()
          ..moveTo(p(cx, .7).dx, p(cx, .7).dy)
          ..lineTo(p(cx + .03, .74).dx, p(cx + .03, .74).dy)
          ..lineTo(p(cx, .78).dx, p(cx, .78).dy)
          ..lineTo(p(cx - .03, .74).dx, p(cx - .03, .74).dy)
          ..close(),
        dia,
      );
    }
  }

  // ───── السور: مصحف مفتوح على رحل ─────
  void _rehal(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    final wood = Paint()
      ..color = JoodPalette.brown
      ..strokeWidth = s * .07
      ..strokeCap = StrokeCap.round;
    c.drawLine(p(.28, .88), p(.64, .52), wood);
    c.drawLine(p(.72, .88), p(.36, .52), wood..color = const Color(0xFFB8733F));
    // الغلاف
    Path page(bool left, double grow) {
      final sx = left ? -1.0 : 1.0;
      double x(double d) => .5 + sx * d;
      return Path()
        ..moveTo(p(.5, .6 + grow).dx, p(.5, .6 + grow).dy)
        ..lineTo(p(x(.33 + grow), .5 + grow).dx, p(x(.33 + grow), .5 + grow).dy)
        ..lineTo(
          p(x(.33 + grow), .24 - grow).dx,
          p(x(.33 + grow), .24 - grow).dy,
        )
        ..quadraticBezierTo(
          p(x(.16), .24).dx,
          p(x(.16), .24).dy,
          p(.5, .33 - grow).dx,
          p(.5, .33 - grow).dy,
        )
        ..close();
    }

    final cover = Paint()..color = JoodPalette.coral;
    c.drawPath(page(true, .03), cover);
    c.drawPath(page(false, .03), cover);
    c.drawPath(page(true, 0), Paint()..color = JoodPalette.cream);
    c.drawPath(page(false, 0), Paint()..color = const Color(0xFFFFFBF3));
    final line = Paint()
      ..color = JoodPalette.amber.withValues(alpha: .8)
      ..strokeWidth = s * .012
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = .32 + i * .055;
      c.drawLine(p(.22, y), p(.44, y + .03), line);
      c.drawLine(p(.56, y + .03), p(.78, y), line);
    }
    c.drawLine(
      p(.5, .33),
      p(.5, .6),
      Paint()
        ..color = JoodPalette.coral
        ..strokeWidth = s * .012,
    );
    starPath(c, p(.5, .13), s * .06, Paint()..color = JoodPalette.yellow);
  }

  // ───── الأركان: خمس أعمدة ملوّنة وقبّة ─────
  void _pillars(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    const cols = [
      JoodPalette.coral,
      JoodPalette.amber,
      JoodPalette.teal,
      JoodPalette.pink,
      JoodPalette.sky,
    ];
    final dome = Path()
      ..moveTo(p(.3, .43).dx, p(.3, .43).dy)
      ..cubicTo(
        p(.3, .26).dx,
        p(.3, .26).dy,
        p(.44, .22).dx,
        p(.44, .22).dy,
        p(.5, .14).dx,
        p(.5, .14).dy,
      )
      ..cubicTo(
        p(.56, .22).dx,
        p(.56, .22).dy,
        p(.7, .26).dx,
        p(.7, .26).dy,
        p(.7, .43).dx,
        p(.7, .43).dy,
      )
      ..close();
    c.drawPath(dome, Paint()..color = JoodPalette.amber);
    c.drawPath(
      Path()
        ..moveTo(p(.36, .36).dx, p(.36, .36).dy)
        ..quadraticBezierTo(
          p(.4, .27).dx,
          p(.4, .27).dy,
          p(.47, .22).dx,
          p(.47, .22).dy,
        ),
      Paint()
        ..color = Colors.white.withValues(alpha: .45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .02
        ..strokeCap = StrokeCap.round,
    );
    crescentPath(c, p(.5, .09), s * .04, Paint()..color = JoodPalette.yellow);
    c.drawRRect(
      RRect.fromRectAndRadius(r(.16, .42, .84, .49), Radius.circular(s * .02)),
      Paint()..color = JoodPalette.cream,
    );
    for (var i = 0; i < 5; i++) {
      final x = .23 + i * .135;
      c.drawRRect(
        RRect.fromRectAndRadius(
          r(x - .04, .5, x + .04, .8),
          Radius.circular(s * .02),
        ),
        Paint()..color = cols[i],
      );
      c.drawRect(
        r(x - .04, .5, x - .015, .8),
        Paint()..color = Colors.white.withValues(alpha: .28),
      );
    }
    c.drawRRect(
      RRect.fromRectAndRadius(r(.14, .8, .86, .86), Radius.circular(s * .015)),
      Paint()..color = JoodPalette.cream,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(r(.1, .86, .9, .91), Radius.circular(s * .015)),
      Paint()..color = const Color(0xFFF1D7B8),
    );
  }

  // ───── الأدعية: فانوس مضوي وهلال ─────
  void _lantern(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    lanternPath(c, p(.52, .02), s * .78, glowAlpha: night ? .55 : .4);
    crescentPath(c, p(.2, .22), s * .07, Paint()..color = JoodPalette.yellow);
    starPath(c, p(.82, .3), s * .035, Paint()..color = JoodPalette.yellow);
    starPath(c, p(.16, .5), s * .025, Paint()..color = JoodPalette.cream);
  }

  // ───── الأنبياء: سفينة على الجودي ─────
  void _ark(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    c.drawCircle(
      p(.78, .22),
      s * .1,
      Paint()..color = night ? const Color(0xFFFFF1C1) : JoodPalette.yellow,
    );
    final far = Path()
      ..moveTo(p(0, .66).dx, p(0, .66).dy)
      ..lineTo(p(.22, .4).dx, p(.22, .4).dy)
      ..lineTo(p(.36, .5).dx, p(.36, .5).dy)
      ..lineTo(p(.56, .3).dx, p(.56, .3).dy)
      ..lineTo(p(.66, .34).dx, p(.66, .34).dy)
      ..lineTo(p(1, .64).dx, p(1, .64).dy)
      ..lineTo(p(1, 1).dx, p(1, 1).dy)
      ..lineTo(p(0, 1).dx, p(0, 1).dy)
      ..close();
    c.drawPath(
      far,
      Paint()
        ..color = night ? const Color(0xFF7A5A93) : const Color(0xFFE59AA6),
    );
    arkPath(c, p(.5, .52), s * .5);
    final wave = Paint()
      ..color = night ? const Color(0xFF3E6FA0) : JoodPalette.sky;
    c.drawPath(wavesPath(p(0, .74), s, s * .05, 3), wave);
    c.drawPath(
      wavesPath(p(0, .84), s, s * .045, 4),
      Paint()..color = night ? const Color(0xFF2F5684) : JoodPalette.teal,
    );
  }

  // ───── نجومي: نجمة كبيرة بشريطة ─────
  void _star(
    Canvas c,
    Offset Function(double, double) p,
    Rect Function(double, double, double, double) r,
    double s,
  ) {
    for (final (x1, col) in const [
      (.36, JoodPalette.pink),
      (.64, JoodPalette.coral),
    ]) {
      c.drawPath(
        Path()
          ..moveTo(p(x1 - .06, .62).dx, p(x1 - .06, .62).dy)
          ..lineTo(p(x1 + .06, .62).dx, p(x1 + .06, .62).dy)
          ..lineTo(p(x1 + .04, .92).dx, p(x1 + .04, .92).dy)
          ..lineTo(p(x1, .86).dx, p(x1, .86).dy)
          ..lineTo(p(x1 - .04, .92).dx, p(x1 - .04, .92).dy)
          ..close(),
        Paint()..color = col,
      );
    }
    c.drawCircle(
      p(.5, .44),
      s * .34,
      Paint()..color = JoodPalette.yellow.withValues(alpha: .25),
    );
    starPath(c, p(.5, .46), s * .3, Paint()..color = JoodPalette.amber);
    starPath(c, p(.5, .46), s * .19, Paint()..color = JoodPalette.yellow);
    for (final (x, y, rr) in const [
      (.15, .2, .03),
      (.86, .18, .04),
      (.86, .66, .025),
    ]) {
      starPath(c, p(x, y), s * rr, Paint()..color = JoodPalette.cream);
    }
  }
}

// ───────────── أدوات رسم مشتركة ─────────────

/// نجمة خماسية
void starPath(Canvas c, Offset at, double r, Paint paint, {int points = 5}) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final rr = i.isEven ? r : r * .45;
    final a = -math.pi / 2 + i * math.pi / points;
    final pt = at + Offset(math.cos(a) * rr, math.sin(a) * rr);
    i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
  }
  c.drawPath(path..close(), paint);
}

/// هلال
void crescentPath(Canvas c, Offset at, double r, Paint paint) {
  final moon = Path()..addOval(Rect.fromCircle(center: at, radius: r));
  final cut = Path()
    ..addOval(
      Rect.fromCircle(center: at + Offset(r * .42, -r * .28), radius: r * .86),
    );
  c.drawPath(Path.combine(PathOperation.difference, moon, cut), paint);
}

/// قطرة ماء
void dropPath(Canvas c, Offset at, double r, Paint paint) {
  c.drawPath(
    Path()
      ..moveTo(at.dx, at.dy - r * 2)
      ..cubicTo(
        at.dx + r * 1.1,
        at.dy - r * .6,
        at.dx + r,
        at.dy + r,
        at.dx,
        at.dy + r,
      )
      ..cubicTo(
        at.dx - r,
        at.dy + r,
        at.dx - r * 1.1,
        at.dy - r * .6,
        at.dx,
        at.dy - r * 2,
      ),
    paint,
  );
}

/// قوس مدبّب بداخل [b]
Path pointedArch(Rect b) {
  final spring = b.top + b.height * .42;
  return Path()
    ..moveTo(b.left, b.bottom)
    ..lineTo(b.left, spring)
    ..cubicTo(
      b.left,
      b.top + b.height * .14,
      b.center.dx - b.width * .12,
      b.top + b.height * .04,
      b.center.dx,
      b.top,
    )
    ..cubicTo(
      b.center.dx + b.width * .12,
      b.top + b.height * .04,
      b.right,
      b.top + b.height * .14,
      b.right,
      spring,
    )
    ..lineTo(b.right, b.bottom)
    ..close();
}

/// أمواج: شريط متموّج من [start] بعرض [width]
Path wavesPath(Offset start, double width, double amp, int count) {
  final path = Path()..moveTo(start.dx, start.dy);
  final step = width / count;
  for (var i = 0; i < count; i++) {
    final x0 = start.dx + i * step;
    path.quadraticBezierTo(
      x0 + step * .25,
      start.dy - amp,
      x0 + step * .5,
      start.dy,
    );
    path.quadraticBezierTo(
      x0 + step * .75,
      start.dy + amp,
      x0 + step,
      start.dy,
    );
  }
  path
    ..lineTo(start.dx + width, start.dy + width)
    ..lineTo(start.dx, start.dy + width)
    ..close();
  return path;
}

/// سفينة (بدون ناس): [center] وسط سطح السفينة، [w] عرضها
void arkPath(Canvas c, Offset center, double w, {Color? hull, Color? house}) {
  final x = center.dx, y = center.dy;
  final hullPath = Path()
    ..moveTo(x - w * .52, y)
    ..lineTo(x + w * .52, y)
    ..quadraticBezierTo(x + w * .44, y + w * .3, x + w * .3, y + w * .32)
    ..lineTo(x - w * .3, y + w * .32)
    ..quadraticBezierTo(x - w * .44, y + w * .3, x - w * .52, y)
    ..close();
  c.drawPath(hullPath, Paint()..color = hull ?? JoodPalette.brown);
  c.drawRect(
    Rect.fromLTRB(x - w * .5, y + w * .05, x + w * .5, y + w * .09),
    Paint()..color = Colors.white.withValues(alpha: .25),
  );
  final h = Rect.fromLTRB(x - w * .26, y - w * .2, x + w * .26, y);
  c.drawRect(h, Paint()..color = house ?? JoodPalette.amber);
  c.drawPath(
    Path()
      ..moveTo(x - w * .32, y - w * .2)
      ..lineTo(x, y - w * .38)
      ..lineTo(x + w * .32, y - w * .2)
      ..close(),
    Paint()..color = JoodPalette.coral,
  );
  final win = Paint()..color = JoodPalette.cream;
  for (final dx in const [-.16, 0.0, .16]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + w * dx, y - w * .1),
          width: w * .08,
          height: w * .08,
        ),
        Radius.circular(w * .02),
      ),
      win,
    );
  }
}

/// فانوس معلّق مضوي: [top] نقطة التعليق، [h] طوله كله مع السلسلة
void lanternPath(
  Canvas c,
  Offset top,
  double h, {
  Color body = JoodPalette.orange,
  Color glass = const Color(0xFFFFE48A),
  double glowAlpha = .4,
}) {
  final u = h; // كل القياسات نسبةً للطول
  final x = top.dx, y = top.dy;
  Offset q(double dx, double dy) => Offset(x + dx * u, y + dy * u);
  // الضو
  final g = q(0, .5);
  c.drawCircle(
    g,
    u * .42,
    Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE08A).withValues(alpha: glowAlpha),
          const Color(0xFFFFE08A).withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: g, radius: u * .42)),
  );
  c.drawLine(
    q(0, 0),
    q(0, .16),
    Paint()
      ..color = JoodPalette.brown
      ..strokeWidth = u * .015,
  );
  c.drawCircle(q(0, .16), u * .025, Paint()..color = body);
  c.drawPath(
    Path()
      ..moveTo(q(-.15, .29).dx, q(-.15, .29).dy)
      ..lineTo(q(0, .18).dx, q(0, .18).dy)
      ..lineTo(q(.15, .29).dx, q(.15, .29).dy)
      ..close(),
    Paint()..color = body,
  );
  final glassPath = Path()
    ..moveTo(q(-.14, .3).dx, q(-.14, .3).dy)
    ..lineTo(q(.14, .3).dx, q(.14, .3).dy)
    ..lineTo(q(.19, .52).dx, q(.19, .52).dy)
    ..lineTo(q(.13, .74).dx, q(.13, .74).dy)
    ..lineTo(q(-.13, .74).dx, q(-.13, .74).dy)
    ..lineTo(q(-.19, .52).dx, q(-.19, .52).dy)
    ..close();
  c.drawPath(
    glassPath,
    Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, glass, JoodPalette.amber],
        stops: const [0, .45, 1],
      ).createShader(Rect.fromCircle(center: q(0, .52), radius: u * .24)),
  );
  final rib = Paint()
    ..color = body
    ..strokeWidth = u * .02
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  c.drawPath(glassPath, rib);
  c.drawLine(q(0, .3), q(0, .74), rib);
  c.drawLine(q(-.19, .52), q(.19, .52), rib..strokeWidth = u * .012);
  c.drawPath(
    Path()
      ..moveTo(q(-.15, .74).dx, q(-.15, .74).dy)
      ..lineTo(q(.15, .74).dx, q(.15, .74).dy)
      ..lineTo(q(.08, .84).dx, q(.08, .84).dy)
      ..lineTo(q(-.08, .84).dx, q(-.08, .84).dy)
      ..close(),
    Paint()..color = body,
  );
  c.drawCircle(q(0, .88), u * .03, Paint()..color = body);
}

/// لوحة ركن الأطفال المرسومة (بدل السما البنفسجية) لما يختار الرسوم.
/// [atEnd] الرسوم بطرف النهاية (اليسار بالعربي) حتى ما تغطي الكلام.
class KidBannerArtPainter extends CustomPainter {
  const KidBannerArtPainter({this.night = false, this.rtl = true});
  final bool night;
  final bool rtl;

  @override
  bool shouldRepaint(KidBannerArtPainter o) => o.night != night || o.rtl != rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: night
              ? const [Color(0xFF2E2552), Color(0xFF4A3470), Color(0xFF7A4A7E)]
              : const [Color(0xFFE2603F), Color(0xFFEC7A52), Color(0xFFF4A35E)],
        ).createShader(rect),
    );
    // الطرف اللي بيه الرسوم
    double ex(double f) => rtl ? w * f : w * (1 - f);

    if (night) {
      final rnd = math.Random(11);
      final st = Paint()..color = Colors.white.withValues(alpha: .85);
      for (var i = 0; i < 16; i++) {
        starPath(
          canvas,
          Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .6),
          1.6 + rnd.nextDouble() * 2.6,
          st,
        );
      }
      crescentPath(
        canvas,
        Offset(ex(.14), h * .24),
        h * .13,
        Paint()..color = const Color(0xFFFFE6A0),
      );
    } else {
      final sun = Offset(ex(.16), h * .62);
      canvas.drawCircle(
        sun,
        h * .5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE08A).withValues(alpha: .7),
              const Color(0xFFFFE08A).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: sun, radius: h * .5)),
      );
      canvas.drawCircle(sun, h * .17, Paint()..color = const Color(0xFFFFD66B));
    }

    // الجبل (الجودي) والسفينة فوقه، بطرف الرسوم
    final m = Path()
      ..moveTo(ex(-.05), h)
      ..lineTo(ex(-.05), h * .78)
      ..lineTo(ex(.12), h * .58)
      ..lineTo(ex(.2), h * .58)
      ..lineTo(ex(.5), h)
      ..close();
    canvas.drawPath(
      m,
      Paint()
        ..color = night ? const Color(0xFF241B45) : const Color(0xFFB8455A),
    );
    arkPath(
      canvas,
      Offset(ex(.16), h * .58),
      h * .3,
      hull: night ? const Color(0xFF5E3F2B) : JoodPalette.brown,
      house: night ? const Color(0xFFD98C3A) : JoodPalette.amber,
    );

    // تلال ناعمة بالأسفل
    final hill = Path()
      ..moveTo(0, h * .86)
      ..quadraticBezierTo(w * .35, h * .74, w * .62, h * .86)
      ..quadraticBezierTo(w * .85, h * .95, w, h * .8)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, Paint()..color = Colors.white.withValues(alpha: .16));

    // فوانيس معلّقة (بالليل) أو رايات صغيرة (بالنهار) من فوق
    if (night) {
      for (final (f, len) in const [(.27, .38), (.36, .28), (.45, .34)]) {
        lanternPath(canvas, Offset(ex(f), 0), h * len, glowAlpha: .5);
      }
    } else {
      final line = Path()
        ..moveTo(0, h * .06)
        ..quadraticBezierTo(w * .5, h * .26, w, h * .06);
      canvas.drawPath(
        line,
        Paint()
          ..color = Colors.white.withValues(alpha: .7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      const flags = [
        JoodPalette.yellow,
        JoodPalette.cream,
        JoodPalette.rose,
        JoodPalette.teal,
      ];
      final metrics = line.computeMetrics().first;
      const n = 13;
      for (var i = 1; i < n; i++) {
        final t = metrics.getTangentForOffset(metrics.length * i / n)!;
        final at = t.position;
        canvas.drawPath(
          Path()
            ..moveTo(at.dx - 6, at.dy)
            ..lineTo(at.dx + 6, at.dy)
            ..lineTo(at.dx, at.dy + 13)
            ..close(),
          Paint()..color = flags[i % flags.length],
        );
      }
    }
    // تعتيم خفيف حتى الكلام الأبيض يبين
    canvas.drawRect(
      rect,
      Paint()..color = Colors.black.withValues(alpha: night ? .05 : .08),
    );
  }
}
