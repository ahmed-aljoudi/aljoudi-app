import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/settings_service.dart';
import 'scene_art.dart';

/// صورة كل صلاة حسب وقتها (رسمنا نحن، بلا صور من خارج):
/// الفجر: زرقة عميقة وأول الضوء بالأفق ونجوم تخفت.
/// الظهر: سماء زرقاء صافية والشمس عالية.
/// العصر: ضوء ذهبي دافئ والشمس أوطأ وظل طويل.
/// المغرب: غروب برتقالي أحمر والشمس على الأفق.
/// العشاء: ليل غامق بهلال ونجوم وشبابيك منوّرة، بلا شمس.
enum PrayerTime { fajr, dhuhr, asr, maghrib, isha }

PrayerTime? prayerTimeFor(String id) => switch (id) {
  'after_fajr' => PrayerTime.fajr,
  'after_dhuhr' => PrayerTime.dhuhr,
  'after_asr' => PrayerTime.asr,
  'after_maghrib' => PrayerTime.maghrib,
  'after_isha' => PrayerTime.isha,
  _ => null,
};

/// رسم قسم الأذكار: لأذكار بعد كل صلاة رسم وقتها (إلا إذا اختار الرسوم
/// السابقة من الإعدادات)، والباقي رسمه المعتاد.
class AdhkarArt extends StatelessWidget {
  const AdhkarArt(this.id, {super.key, this.radius = 18});
  final String id;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = prayerTimeFor(id);
    final s = context.dependOnInheritedWidgetOfExactType<AppScope>()?.notifier;
    if (t != null && (s == null || s.prayerArt == 'times')) {
      return PrayerSceneArt(t, radius: radius);
    }
    return SceneArt(sceneFor(id), radius: radius);
  }
}

class PrayerSceneArt extends StatelessWidget {
  const PrayerSceneArt(this.time, {super.key, this.radius = 12});
  final PrayerTime time;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: PrayerScenePainter(time),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _Look {
  const _Look({
    required this.sky,
    required this.stops,
    required this.mosque,
    required this.ground,
    required this.body,
    required this.bodyX,
    required this.bodyY,
    required this.bodyR,
    required this.glow,
    this.stars = 0,
    this.windows = false,
    this.clouds = false,
    this.shadow = false,
    this.moon = false,
  });
  final List<Color> sky;
  final List<double> stops;
  final Color mosque;
  final List<Color> ground;
  final Color body;
  final double bodyX, bodyY, bodyR;
  final Color glow;
  final int stars;
  final bool windows, clouds, shadow, moon;
}

const _looks = {
  PrayerTime.fajr: _Look(
    sky: [Color(0xFF0B1638), Color(0xFF243C7A), Color(0xFF7B78B0), Color(0xFFFFC08A)],
    stops: [0, 0.42, 0.72, 0.92],
    mosque: Color(0xFF141A33),
    ground: [Color(0xFF1B2140), Color(0xFF10142A)],
    body: Color(0xFFFFE2B8),
    bodyX: 0.5,
    bodyY: 1.02,
    bodyR: 0.10,
    glow: Color(0xCCFFC48A),
    stars: 18,
    moon: false,
  ),
  PrayerTime.dhuhr: _Look(
    sky: [Color(0xFF2F86D6), Color(0xFF5FAEEA), Color(0xFFBFE3F7)],
    stops: [0, 0.55, 1],
    mosque: Color(0xFF2E6F6A),
    ground: [Color(0xFF8DBF7A), Color(0xFF6FA35F)],
    body: Color(0xFFFFF6D2),
    bodyX: 0.5,
    bodyY: 0.16,
    bodyR: 0.085,
    glow: Color(0x99FFF3B0),
    clouds: true,
  ),
  PrayerTime.asr: _Look(
    sky: [Color(0xFF5E8FC4), Color(0xFFE9B96E), Color(0xFFF7D9A0)],
    stops: [0, 0.62, 1],
    mosque: Color(0xFF6B4A2E),
    ground: [Color(0xFFD9B377), Color(0xFFBF9459)],
    body: Color(0xFFFFE7A6),
    bodyX: 0.22,
    bodyY: 0.40,
    bodyR: 0.085,
    glow: Color(0x99FFD27A),
    shadow: true,
  ),
  PrayerTime.maghrib: _Look(
    sky: [Color(0xFF3B2A5E), Color(0xFFB4456A), Color(0xFFF07A3E), Color(0xFFFFC266)],
    stops: [0, 0.4, 0.75, 1],
    mosque: Color(0xFF2A1730),
    ground: [Color(0xFF4A2340), Color(0xFF2B1428)],
    body: Color(0xFFFFD37A),
    bodyX: 0.24,
    bodyY: 0.80,
    bodyR: 0.12,
    glow: Color(0xAAFF9A4A),
    stars: 3,
  ),
  PrayerTime.isha: _Look(
    sky: [Color(0xFF050A1E), Color(0xFF13214A), Color(0xFF2C4280)],
    stops: [0, 0.6, 1],
    mosque: Color(0xFF060914),
    ground: [Color(0xFF0E1530), Color(0xFF070B1C)],
    body: Color(0xFFFFF1C9),
    bodyX: 0.18,
    bodyY: 0.2,
    bodyR: 0.09,
    glow: Color(0x55FFF1C9),
    stars: 34,
    windows: true,
    moon: true,
  ),
};

class PrayerScenePainter extends CustomPainter {
  PrayerScenePainter(this.time);
  final PrayerTime time;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final l = _looks[time]!;
    final rect = Offset.zero & size;
    final m = math.min(w, h);
    // السماء
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: l.sky,
          stops: l.stops,
        ).createShader(rect),
    );
    // النجوم: ثابتة المكان، تخفت كلما قربت من الأفق
    if (l.stars > 0) {
      final rnd = math.Random(time.index * 31 + 7);
      final moonC = Offset(l.bodyX * w, l.bodyY * h);
      for (var i = 0; i < l.stars; i++) {
        final x = rnd.nextDouble() * w;
        final yf = rnd.nextDouble();
        final y = yf * h * (time == PrayerTime.fajr ? 0.55 : 0.7);
        final fade = time == PrayerTime.fajr ? (1 - yf) : 1.0;
        if (l.moon && (Offset(x, y) - moonC).distance < l.bodyR * w * 1.6) continue;
        final r = (0.35 + rnd.nextDouble() * 0.75) * m / 60;
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = Colors.white.withValues(alpha: 0.35 + 0.6 * fade * rnd.nextDouble()),
        );
      }
    }
    // هالة الضوء حول الشمس أو القمر
    final c = Offset(l.bodyX * w, l.bodyY * h);
    final br = l.bodyR * w;
    canvas.drawCircle(
      c,
      br * 4,
      Paint()
        ..shader = RadialGradient(
          colors: [l.glow, l.glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: br * 4)),
    );
    if (l.moon) {
      // هلال: دائرة ونقص منها دائرة
      final path = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: br)),
        Path()..addOval(Rect.fromCircle(center: c + Offset(br * 0.45, -br * 0.2), radius: br * 0.88)),
      );
      canvas.drawPath(path, Paint()..color = l.body);
    } else {
      canvas.drawCircle(c, br, Paint()..color = l.body);
    }
    // غيوم خفيفة بالظهر
    if (l.clouds) {
      final cp = Paint()..color = Colors.white.withValues(alpha: 0.85);
      void cloud(double x, double y, double s) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x * w, y * h), width: w * 0.22 * s, height: h * 0.08 * s), cp);
        canvas.drawOval(Rect.fromCenter(center: Offset((x - 0.05) * w, (y - 0.035) * h), width: w * 0.11 * s, height: h * 0.09 * s), cp);
        canvas.drawOval(Rect.fromCenter(center: Offset((x + 0.04) * w, (y - 0.04) * h), width: w * 0.13 * s, height: h * 0.11 * s), cp);
      }
      cloud(0.2, 0.3, 1);
      cloud(0.82, 0.42, 0.8);
    }
    // ضوء الأفق (الفجر والمغرب)
    if (time == PrayerTime.fajr || time == PrayerTime.maghrib) {
      final hr = Rect.fromLTWH(0, h * 0.6, w, h * 0.3);
      canvas.drawRect(
        hr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [l.glow, l.glow.withValues(alpha: 0)],
          ).createShader(hr),
      );
    }
    // الأرض
    final groundTop = h * 0.84;
    final gr = Rect.fromLTWH(0, groundTop, w, h - groundTop);
    final gPath = Path()
      ..moveTo(0, groundTop + h * 0.02)
      ..quadraticBezierTo(w * 0.3, groundTop - h * 0.02, w * 0.6, groundTop)
      ..quadraticBezierTo(w * 0.85, groundTop + h * 0.015, w, groundTop - h * 0.01)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    // الظل الطويل بالعصر (الشمس يسار، الظل يمين)
    if (l.shadow) {
      final sp = Path()
        ..moveTo(w * 0.36, groundTop + h * 0.01)
        ..lineTo(w * 0.86, groundTop + h * 0.01)
        ..lineTo(w * 1.12, h)
        ..lineTo(w * 0.42, h)
        ..close();
      canvas.drawPath(gPath, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: l.ground).createShader(gr));
      canvas.drawPath(sp, Paint()..color = const Color(0x33402810));
    } else {
      canvas.drawPath(gPath, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: l.ground).createShader(gr));
    }
    _mosque(canvas, w, h, groundTop, l);
  }

  void _mosque(Canvas canvas, double w, double h, double base, _Look l) {
    final p = Paint()..color = l.mosque;
    final cx = w * 0.6;
    final bw = w * 0.36; // عرض البناية
    final bh = h * 0.2;
    final top = base - bh;
    // البناية
    canvas.drawRect(Rect.fromLTWH(cx - bw / 2, top, bw, bh + 1), p);
    // القبة الكبيرة
    final dr = bw * 0.3;
    final dome = Path()
      ..moveTo(cx - dr, top)
      ..cubicTo(cx - dr, top - dr * 1.25, cx - dr * 0.15, top - dr * 1.35, cx, top - dr * 1.75)
      ..cubicTo(cx + dr * 0.15, top - dr * 1.35, cx + dr, top - dr * 1.25, cx + dr, top)
      ..close();
    canvas.drawPath(dome, p);
    canvas.drawRect(Rect.fromLTWH(cx - dr * 1.08, top - h * 0.015, dr * 2.16, h * 0.02), p);
    // الهلال فوق القبة
    final fy = top - dr * 1.75;
    canvas.drawLine(Offset(cx, fy), Offset(cx, fy - h * 0.05), p..strokeWidth = math.max(1, w * 0.008));
    // قبتان صغيرتان
    for (final s in [-1, 1]) {
      final sx = cx + s * bw * 0.33;
      final sr = bw * 0.12;
      canvas.drawCircle(Offset(sx, top), sr, p);
    }
    // منارتان
    for (final s in [-1, 1]) {
      final mx = cx + s * (bw / 2 + w * 0.035);
      final mw = w * 0.032;
      final mt = base - h * 0.58;
      canvas.drawRect(Rect.fromLTWH(mx - mw / 2, mt, mw, base - mt + 1), p);
      // الشرفة
      canvas.drawRect(Rect.fromLTWH(mx - mw * 0.9, mt + h * 0.12, mw * 1.8, h * 0.025), p);
      // الرأس المدبب
      canvas.drawPath(
        Path()
          ..moveTo(mx - mw * 0.75, mt)
          ..lineTo(mx, mt - h * 0.09)
          ..lineTo(mx + mw * 0.75, mt)
          ..close(),
        p,
      );
    }
    // الباب والشبابيك
    final door = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - bw * 0.07, base - bh * 0.55, bw * 0.14, bh * 0.55),
      topLeft: Radius.circular(bw * 0.07),
      topRight: Radius.circular(bw * 0.07),
    );
    final lit = l.windows || time == PrayerTime.fajr || time == PrayerTime.maghrib;
    final wp = Paint()
      ..color = lit ? const Color(0xFFFFD27A) : Colors.black.withValues(alpha: 0.18);
    canvas.drawRRect(door, wp);
    for (final s in [-1, 1]) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(cx + s * bw * 0.27 - bw * 0.04, base - bh * 0.7, bw * 0.08, bh * 0.32),
          topLeft: Radius.circular(bw * 0.04),
          topRight: Radius.circular(bw * 0.04),
        ),
        wp,
      );
    }
  }

  @override
  bool shouldRepaint(PrayerScenePainter old) => old.time != time;
}
