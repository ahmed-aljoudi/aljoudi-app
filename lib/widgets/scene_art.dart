import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// مناظر هادئة مرسومة بالكود (بدون صور من برا): سماء وجبال ومسجد وهكذا،
/// حتى كل قسم أذكار يكون إله منظر يناسبه.
enum Scene {
  dawn,
  morning,
  evening,
  night,
  mosque,
  travel,
  home,
  food,
  rain,
  garden,
  water,
}

/// المنظر المناسب لكل قسم أذكار
Scene sceneFor(String id) => switch (id) {
  'morning' || 'duha' => Scene.morning,
  'evening' || 'after_maghrib' => Scene.evening,
  'sleep' || 'night' || 'waking' => Scene.night,
  'fajr' || 'after_fajr' => Scene.dawn,
  'adhan' ||
  'mosque' ||
  'after_dhuhr' ||
  'after_asr' ||
  'after_isha' ||
  'in_prayer' => Scene.mosque,
  'wudu' => Scene.water,
  'travel' => Scene.travel,
  'home' => Scene.home,
  'food' => Scene.food,
  'weather' => Scene.rain,
  _ => Scene.garden,
};

class SceneArt extends StatelessWidget {
  const SceneArt(this.scene, {super.key, this.radius = 18});
  final Scene scene;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: _ScenePainter(scene),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene);
  final Scene scene;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final rect = Offset.zero & s;
    void sky(List<Color> colors) => c.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(rect),
    );
    void stars(int n, int seed) {
      final r = math.Random(seed);
      final p = Paint()..color = Colors.white;
      for (var i = 0; i < n; i++) {
        p.color = Colors.white.withValues(alpha: 0.4 + r.nextDouble() * 0.6);
        c.drawCircle(
          Offset(r.nextDouble() * w, r.nextDouble() * h * 0.55),
          0.6 + r.nextDouble() * 1.2,
          p,
        );
      }
    }

    void crescent(Offset o, double r, Color bg) {
      c.drawCircle(o, r, Paint()..color = const Color(0xFFFFF3CF));
      c.drawCircle(
        o + Offset(r * 0.45, -r * 0.2),
        r * 0.9,
        Paint()..color = bg,
      );
    }

    void sun(Offset o, double r, Color col) {
      c.drawCircle(
        o,
        r * 2.2,
        Paint()
          ..shader = RadialGradient(
            colors: [col.withValues(alpha: 0.55), col.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: o, radius: r * 2.2)),
      );
      c.drawCircle(o, r, Paint()..color = col);
    }

    void hills(double base, double amp, Color col, int seed) {
      final r = math.Random(seed);
      final p = Path()..moveTo(0, h);
      p.lineTo(0, h * base);
      const n = 5;
      for (var i = 1; i <= n; i++) {
        final x = w * i / n;
        final cx = x - w / n / 2;
        final cy = h * (base - amp * (0.4 + r.nextDouble()));
        p.quadraticBezierTo(
          cx,
          cy,
          x,
          h * (base + (r.nextDouble() - 0.5) * amp * 0.4),
        );
      }
      p.lineTo(w, h);
      p.close();
      c.drawPath(p, Paint()..color = col);
    }

    void mountains(double base, Color col, int seed) {
      final r = math.Random(seed);
      final p = Path()..moveTo(0, h * base);
      var x = 0.0;
      while (x < w) {
        final step = w * (0.12 + r.nextDouble() * 0.12);
        p.lineTo(x + step / 2, h * (base - 0.18 - r.nextDouble() * 0.2));
        x += step;
        p.lineTo(x, h * (base - r.nextDouble() * 0.05));
      }
      p.lineTo(w, h);
      p.lineTo(0, h);
      p.close();
      c.drawPath(p, Paint()..color = col);
    }

    void mosque(double cx, double base, double size, Color col) {
      final p = Paint()..color = col;
      final bw = size * 1.4;
      c.drawRect(
        Rect.fromLTWH(cx - bw / 2, base - size * 0.55, bw, size * 0.55),
        p,
      );
      c.drawArc(
        Rect.fromCenter(
          center: Offset(cx, base - size * 0.55),
          width: size * 0.9,
          height: size * 0.95,
        ),
        math.pi,
        math.pi,
        true,
        p,
      );
      c.drawRect(
        Rect.fromLTWH(
          cx - size * 0.02,
          base - size * 1.18,
          size * 0.04,
          size * 0.16,
        ),
        p,
      );
      for (final dx in [-1.0, 1.0]) {
        final mx = cx + dx * bw * 0.62;
        c.drawRect(
          Rect.fromLTWH(
            mx - size * 0.06,
            base - size * 1.25,
            size * 0.12,
            size * 1.25,
          ),
          p,
        );
        final cone = Path()
          ..moveTo(mx - size * 0.09, base - size * 1.25)
          ..lineTo(mx, base - size * 1.5)
          ..lineTo(mx + size * 0.09, base - size * 1.25)
          ..close();
        c.drawPath(cone, p);
      }
    }

    void cloud(Offset o, double r, Color col) {
      final p = Paint()..color = col;
      c.drawCircle(o, r, p);
      c.drawCircle(o + Offset(r * 0.9, r * 0.2), r * 0.75, p);
      c.drawCircle(o + Offset(-r * 0.9, r * 0.25), r * 0.7, p);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx - r * 1.5, o.dy, r * 3.1, r * 0.8),
          Radius.circular(r * 0.4),
        ),
        p,
      );
    }

    switch (scene) {
      case Scene.dawn:
        sky(const [Color(0xFF1E2A4A), Color(0xFF5B5A84), Color(0xFFF0B48A)]);
        stars(28, 3);
        crescent(Offset(w * 0.78, h * 0.22), h * 0.08, const Color(0xFF2A3456));
        sun(Offset(w * 0.4, h * 0.82), h * 0.07, const Color(0xFFFFD9A0));
        mountains(0.86, const Color(0xFF3B3E62), 7);
        hills(0.92, 0.1, const Color(0xFF26294A), 2);
      case Scene.morning:
        sky(const [Color(0xFF8EC5E8), Color(0xFFCDE7F2), Color(0xFFFFF1D6)]);
        sun(Offset(w * 0.75, h * 0.28), h * 0.1, const Color(0xFFFFE08A));
        cloud(
          Offset(w * 0.25, h * 0.25),
          h * 0.07,
          Colors.white.withValues(alpha: 0.9),
        );
        mountains(0.8, const Color(0xFF9BB7C9), 11);
        hills(0.86, 0.12, const Color(0xFF8DBA7A), 5);
        hills(0.95, 0.08, const Color(0xFF6E9F5E), 9);
      case Scene.evening:
        sky(const [Color(0xFF4A3B6E), Color(0xFFC26A6A), Color(0xFFF2B27A)]);
        sun(Offset(w * 0.3, h * 0.78), h * 0.1, const Color(0xFFFFC27A));
        hills(0.84, 0.1, const Color(0xFF5A3A55), 4);
        mosque(w * 0.68, h * 0.86, h * 0.32, const Color(0xFF2E2140));
        hills(0.94, 0.05, const Color(0xFF2E2140), 6);
      case Scene.night:
        sky(const [Color(0xFF0F1630), Color(0xFF1F2B52), Color(0xFF3B3F6B)]);
        stars(60, 9);
        crescent(Offset(w * 0.72, h * 0.25), h * 0.1, const Color(0xFF16203E));
        mountains(0.85, const Color(0xFF242C4E), 13);
        hills(0.93, 0.08, const Color(0xFF151B33), 3);
      case Scene.mosque:
        sky(const [Color(0xFF6FA8A6), Color(0xFFBFDCD3), Color(0xFFF6EAD2)]);
        sun(Offset(w * 0.22, h * 0.3), h * 0.08, const Color(0xFFFFE6A8));
        hills(0.9, 0.06, const Color(0xFFA7C4A0), 8);
        mosque(w * 0.55, h * 0.92, h * 0.42, const Color(0xFF3F6F6A));
      case Scene.travel:
        sky(const [Color(0xFF9FC6E0), Color(0xFFE3EEF0)]);
        mountains(0.62, const Color(0xFF8FA7B8), 17);
        hills(0.72, 0.12, const Color(0xFF9CBF88), 12);
        final road = Path()
          ..moveTo(w * 0.47, h * 0.66)
          ..cubicTo(w * 0.6, h * 0.75, w * 0.25, h * 0.85, w * 0.35, h)
          ..lineTo(w * 0.7, h)
          ..cubicTo(w * 0.55, h * 0.85, w * 0.75, h * 0.75, w * 0.53, h * 0.66)
          ..close();
        c.drawPath(road, Paint()..color = const Color(0xFF6B6F78));
        c.drawPath(
          Path()
            ..moveTo(w * 0.5, h * 0.66)
            ..cubicTo(w * 0.64, h * 0.75, w * 0.42, h * 0.86, w * 0.52, h),
          Paint()
            ..color = const Color(0xFFF2E3B3)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case Scene.home:
        sky(const [Color(0xFF2F3E63), Color(0xFF6B6A8E), Color(0xFFE8B98C)]);
        stars(14, 21);
        hills(0.9, 0.06, const Color(0xFF3E4A5E), 14);
        final hx = w * 0.5, hb = h * 0.9, hw = h * 0.42;
        final house = Paint()..color = const Color(0xFFEFDCC0);
        c.drawRect(
          Rect.fromLTWH(hx - hw / 2, hb - hw * 0.6, hw, hw * 0.6),
          house,
        );
        c.drawPath(
          Path()
            ..moveTo(hx - hw * 0.6, hb - hw * 0.6)
            ..lineTo(hx, hb - hw * 1.05)
            ..lineTo(hx + hw * 0.6, hb - hw * 0.6)
            ..close(),
          Paint()..color = const Color(0xFFA0553A),
        );
        c.drawRect(
          Rect.fromLTWH(hx - hw * 0.08, hb - hw * 0.34, hw * 0.16, hw * 0.34),
          Paint()..color = const Color(0xFF7A4A33),
        );
        for (final dx in [-0.3, 0.22]) {
          c.drawRect(
            Rect.fromLTWH(hx + hw * dx, hb - hw * 0.45, hw * 0.1, hw * 0.1),
            Paint()..color = const Color(0xFFFFD37A),
          );
        }
      case Scene.food:
        c.drawRect(rect, Paint()..color = const Color(0xFFF3E2C4));
        c.drawRect(
          Rect.fromLTWH(0, h * 0.45, w, h * 0.55),
          Paint()..color = const Color(0xFFC98B58),
        );
        c.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.45, h * 0.68),
            width: h * 0.75,
            height: h * 0.32,
          ),
          Paint()..color = const Color(0xFFFBF5EA),
        );
        final r = math.Random(4);
        for (var i = 0; i < 7; i++) {
          c.drawOval(
            Rect.fromCenter(
              center: Offset(
                w * 0.45 + (r.nextDouble() - 0.5) * h * 0.4,
                h * 0.67 + (r.nextDouble() - 0.5) * h * 0.1,
              ),
              width: h * 0.08,
              height: h * 0.045,
            ),
            Paint()..color = const Color(0xFF6B3A22),
          );
        }
        final gx = w * 0.45 + h * 0.5;
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(gx, h * 0.4, h * 0.13, h * 0.3),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFBFE3EC).withValues(alpha: 0.9),
        );
        c.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.45 - h * 0.55, h * 0.62),
            width: h * 0.32,
            height: h * 0.2,
          ),
          Paint()..color = const Color(0xFFE2B36E),
        );
      case Scene.rain:
        sky(const [Color(0xFF6D7F93), Color(0xFFB7C3CC)]);
        cloud(Offset(w * 0.3, h * 0.28), h * 0.1, const Color(0xFFE6EBEF));
        cloud(Offset(w * 0.7, h * 0.22), h * 0.08, const Color(0xFFD7DEE4));
        final rp = Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..strokeWidth = 1.4;
        final r = math.Random(5);
        for (var i = 0; i < 40; i++) {
          final x = r.nextDouble() * w,
              y = h * 0.38 + r.nextDouble() * h * 0.45;
          c.drawLine(Offset(x, y), Offset(x - 3, y + 9), rp);
        }
        hills(0.92, 0.07, const Color(0xFF6E8C6A), 10);
      case Scene.garden:
        sky(const [Color(0xFFBFE0D6), Color(0xFFF6EBD3)]);
        sun(Offset(w * 0.8, h * 0.25), h * 0.08, const Color(0xFFFFDFA0));
        hills(0.78, 0.12, const Color(0xFFA9CB97), 16);
        hills(0.9, 0.1, const Color(0xFF7FAE72), 18);
        final r = math.Random(8);
        for (var i = 0; i < 14; i++) {
          final o = Offset(
            r.nextDouble() * w,
            h * 0.82 + r.nextDouble() * h * 0.15,
          );
          c.drawCircle(
            o,
            2.4,
            Paint()
              ..color = [
                const Color(0xFFF7C6D0),
                const Color(0xFFFFF2B3),
                Colors.white,
              ][i % 3],
          );
        }
      case Scene.water:
        sky(const [Color(0xFFBFE3EC), Color(0xFF7DB9CE)]);
        final p = Paint()
          ..color = Colors.white.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        for (var i = 1; i <= 4; i++) {
          c.drawOval(
            Rect.fromCenter(
              center: Offset(w * 0.5, h * 0.78),
              width: h * 0.25 * i,
              height: h * 0.07 * i,
            ),
            p..color = Colors.white.withValues(alpha: 0.7 - i * 0.12),
          );
        }
        final drop = Path()
          ..moveTo(w * 0.5, h * 0.2)
          ..cubicTo(
            w * 0.5 + h * 0.14,
            h * 0.42,
            w * 0.5 + h * 0.1,
            h * 0.56,
            w * 0.5,
            h * 0.56,
          )
          ..cubicTo(
            w * 0.5 - h * 0.1,
            h * 0.56,
            w * 0.5 - h * 0.14,
            h * 0.42,
            w * 0.5,
            h * 0.2,
          )
          ..close();
        c.drawPath(drop, Paint()..color = const Color(0xFFEAF7FB));
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.scene != scene;
}
