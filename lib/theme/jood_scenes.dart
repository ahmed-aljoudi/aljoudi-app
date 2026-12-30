import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../widgets/jood_art.dart';
import 'scenes.dart';

/// خلفيات «الجودي» لجود (أحمد ٣٠ ك١): جبل الجودي والسفينة، وفوانيس،
/// وزخرفة نجمية. مرسومة بالكود، بدون وجوه، وكلها اختيارية من نفس قائمة
/// «خلفية بطاقة الصلاة» (الأساس يبقى بدون خلفية).
/// السما مرسومة قبلها بـ [ScenePainter].
void paintJoodScene(Canvas c, Size size, MosqueScene sc) {
  switch (sc.kind) {
    case SceneKind.judi:
      _judi(c, size, sc);
    case SceneKind.lanterns:
      _lanterns(c, size, sc);
    case SceneKind.pattern:
      _pattern(c, size, sc);
    default:
      break;
  }
}

void _stars(Canvas c, Size size, int seed, double upTo) {
  final rnd = math.Random(seed);
  final p = Paint()..color = Colors.white.withValues(alpha: .85);
  final n = (size.width * size.height / 2600).clamp(10, 70).toInt();
  for (var i = 0; i < n; i++) {
    final at = Offset(
      rnd.nextDouble() * size.width,
      rnd.nextDouble() * size.height * upTo,
    );
    final r = size.shortestSide * (.006 + rnd.nextDouble() * .01);
    rnd.nextBool() ? starPath(c, at, r * 1.6, p) : c.drawCircle(at, r * .6, p);
  }
}

// ───── جبل الجودي والسفينة ─────
void _judi(Canvas c, Size size, MosqueScene sc) {
  final w = size.width, h = size.height;
  if (sc.stars) {
    _stars(c, size, 31, .5);
    crescentPath(
      c,
      Offset(w * .14, h * .07),
      size.shortestSide * .07,
      Paint()..color = const Color(0xFFFFE9B0),
    );
  }
  // الشمس (أو ضو المغرب) ورا الجبل
  final sun = Offset(w * .72, h * .5);
  final rr = size.shortestSide * .5;
  c.drawCircle(
    sun,
    rr,
    Paint()
      ..shader = RadialGradient(
        colors: [sc.glow.withValues(alpha: .75), sc.glow.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: sun, radius: rr)),
  );
  c.drawCircle(sun, size.shortestSide * .1, Paint()..color = sc.glow);

  // سلسلة جبال بعيدة
  final far = Path()..moveTo(0, h * .66);
  const farPts = [
    (.12, .56),
    (.24, .62),
    (.4, .5),
    (.56, .6),
    (.7, .52),
    (.86, .6),
    (1.0, .55),
  ];
  for (final (x, y) in farPts) {
    far.lineTo(w * x, h * y);
  }
  far
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  c.drawPath(far, Paint()..color = sc.wallShade);

  // الجودي: قمة عريضة مسطّحة على جنب، والسفينة مستقرّة فوقها
  final top = h * .5;
  final m = Path()
    ..moveTo(-w * .05, h)
    ..lineTo(-w * .05, h * .62)
    ..cubicTo(w * .02, h * .56, w * .06, h * .52, w * .1, top)
    ..lineTo(w * .32, top)
    ..cubicTo(w * .46, h * .6, w * .7, h * .72, w * 1.05, h * .82)
    ..lineTo(w * 1.05, h)
    ..close();
  c.drawPath(
    m,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [sc.wall, Color.lerp(sc.wall, Colors.black, .25)!],
      ).createShader(Rect.fromLTRB(0, top, w, h)),
  );
  // ضو الشمس على طرف الجبل
  c.drawPath(
    Path()
      ..moveTo(w * .32, top)
      ..cubicTo(w * .46, h * .6, w * .7, h * .72, w * 1.05, h * .82)
      ..lineTo(w * .9, h * .84)
      ..cubicTo(w * .64, h * .74, w * .42, h * .62, w * .28, top + h * .02)
      ..close(),
    Paint()..color = sc.glow.withValues(alpha: .22),
  );
  arkPath(
    c,
    Offset(w * .21, top),
    math.min(w * .22, h * .15),
    hull: sc.domeColor ?? JoodPalette.brown,
    house: Color.lerp(sc.glow, JoodPalette.amber, .5),
  );

  // ضباب ناعم وطيور بعيدة
  c.drawRect(
    Rect.fromLTRB(0, h * .84, w, h),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          sc.skyBottom.withValues(alpha: 0),
          sc.skyBottom.withValues(alpha: .55),
        ],
      ).createShader(Rect.fromLTRB(0, h * .84, w, h)),
  );
  if (!sc.stars) {
    final bird = Paint()
      ..color = Colors.black.withValues(alpha: .35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, size.shortestSide * .006)
      ..strokeCap = StrokeCap.round;
    for (final (x, y, k) in const [
      (.52, .12, 1.0),
      (.6, .16, .8),
      (.46, .17, .7),
    ]) {
      final b = size.shortestSide * .03 * k;
      c.drawPath(
        Path()
          ..moveTo(w * x - b, h * y)
          ..quadraticBezierTo(w * x - b * .5, h * y - b * .6, w * x, h * y)
          ..quadraticBezierTo(w * x + b * .5, h * y - b * .6, w * x + b, h * y),
        bird,
      );
    }
  }
}

// ───── فوانيس معلّقة ─────
void _lanterns(Canvas c, Size size, MosqueScene sc) {
  final w = size.width, h = size.height;
  if (sc.stars) _stars(c, size, 47, .85);
  // نقاط ضو ناعمة
  final rnd = math.Random(5);
  for (var i = 0; i < 14; i++) {
    final at = Offset(rnd.nextDouble() * w, h * (.3 + rnd.nextDouble() * .7));
    final r = size.shortestSide * (.03 + rnd.nextDouble() * .06);
    c.drawCircle(at, r, Paint()..color = sc.glow.withValues(alpha: .12));
  }
  crescentPath(
    c,
    Offset(w * .8, h * .3),
    size.shortestSide * .07,
    Paint()..color = sc.glow,
  );
  // قوس بالأسفل مثل باب جامع، ظل خفيف
  final archW = w * .5;
  c.drawPath(
    pointedArch(Rect.fromLTWH(w * .5 - archW / 2, h * .62, archW, h * .45)),
    Paint()..color = sc.wallShade.withValues(alpha: .45),
  );
  // الفوانيس: صف فوانيس صغيرة فوق، بأطوال مختلفة (ما تغطي الكلام)
  const items = [
    (.07, .13, 0),
    (.2, .1, 1),
    (.33, .15, 2),
    (.5, .11, 0),
    (.67, .15, 1),
    (.8, .1, 2),
    (.93, .13, 0),
  ];
  final bodies = [sc.wall, sc.domeColor ?? JoodPalette.coral, sc.wallShade];
  final unit = math.min(h, w * 1.5);
  for (final (x, len, k) in items) {
    lanternPath(
      c,
      Offset(w * x, 0),
      unit * len,
      body: bodies[k],
      glowAlpha: sc.stars ? .55 : .4,
    );
  }
}

// ───── زخرفة نجمية (خاتم) ─────
void _pattern(Canvas c, Size size, MosqueScene sc) {
  final w = size.width, h = size.height;
  final cell = math.max(size.shortestSide / 4.2, 18.0);
  final line = Paint()
    ..color = sc.glow.withValues(alpha: .38)
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1, cell * .035)
    ..strokeJoin = StrokeJoin.round;
  final fill = Paint()..color = sc.wall.withValues(alpha: .16);
  Path khatam(Offset at, double r) {
    // نجمة ثمانية: مربّعين فوق بعض بزاوية ٤٥
    final a = Path(), b = Path();
    for (var i = 0; i < 4; i++) {
      final t1 = i * math.pi / 2, t2 = t1 + math.pi / 4;
      final p1 = at + Offset(math.cos(t1) * r, math.sin(t1) * r);
      final p2 = at + Offset(math.cos(t2) * r, math.sin(t2) * r);
      i == 0 ? a.moveTo(p1.dx, p1.dy) : a.lineTo(p1.dx, p1.dy);
      i == 0 ? b.moveTo(p2.dx, p2.dy) : b.lineTo(p2.dx, p2.dy);
    }
    a.close();
    b.close();
    return Path.combine(PathOperation.union, a, b);
  }

  for (var y = -cell / 2; y < h + cell; y += cell) {
    for (var x = -cell / 2; x < w + cell; x += cell) {
      final star = khatam(Offset(x, y), cell * .42);
      c.drawPath(star, fill);
      c.drawPath(star, line);
      c.drawCircle(Offset(x, y), cell * .08, Paint()..color = line.color);
      // معيّن صغير بين النجوم
      final m = Offset(x + cell / 2, y + cell / 2);
      final d = cell * .14;
      c.drawPath(
        Path()
          ..moveTo(m.dx, m.dy - d)
          ..lineTo(m.dx + d, m.dy)
          ..lineTo(m.dx, m.dy + d)
          ..lineTo(m.dx - d, m.dy)
          ..close(),
        Paint()..color = (sc.domeColor ?? sc.glow).withValues(alpha: .3),
      );
    }
  }
  // وسط مضوي (ميدالية) وهلال صغير
  final center = Offset(w / 2, h * .5);
  final r = size.shortestSide * .3;
  c.drawCircle(
    center,
    r * 1.3,
    Paint()
      ..shader = RadialGradient(
        colors: [sc.glow.withValues(alpha: .5), sc.glow.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: r * 1.3)),
  );
  final big = khatam(center, r);
  c.drawPath(big, Paint()..color = sc.wallShade.withValues(alpha: .4));
  c.drawPath(
    big,
    Paint()
      ..color = sc.glow.withValues(alpha: .6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, r * .04),
  );
  c.drawCircle(center, r * .5, Paint()..color = sc.wall.withValues(alpha: .5));
  crescentPath(c, center, r * .3, Paint()..color = sc.glow);
}
