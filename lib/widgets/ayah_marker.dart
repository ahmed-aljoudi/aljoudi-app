import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../utils/arabic.dart';

/// علامة نهاية الآية: إطار دائري مزخرف وبنصه رقم الآية.
/// إذا الآية هي علامة التوقف، الإطار ينملي ويطلع بنصه كتاب مفتوح.
class AyahMarker extends StatelessWidget {
  const AyahMarker({
    super.key,
    required this.number,
    required this.size,
    required this.color,
    required this.pageColor,
    this.stop = false,
    this.oval = false,
  });

  final int number;
  final double size;
  final Color color;
  final Color pageColor;
  final bool stop;

  /// شكل بيضوي رفيع مزخرف بدل الوردة الدائرية
  final bool oval;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: oval ? size * 0.92 : size,
      height: oval ? size * 1.12 : size,
      child: CustomPaint(
        painter: oval
            ? _OvalPainter(color: color, filled: stop, page: pageColor)
            : _RosettePainter(color: color, filled: stop, page: pageColor),
        child: Center(
          child: stop
              ? Icon(
                  Icons.menu_book_rounded,
                  size: size * 0.42,
                  color: pageColor,
                )
              : Padding(
                  padding: EdgeInsets.only(top: size * 0.04),
                  child: Text(
                    Arabic.digits(number),
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: size * (number > 99 ? 0.30 : 0.36),
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: color,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _RosettePainter extends CustomPainter {
  _RosettePainter({
    required this.color,
    required this.filled,
    required this.page,
  });

  final Color color;
  final bool filled;
  final Color page;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, r * 0.06);

    // الحافة الخارجية: ١٦ قوس صغير مثل الوردة
    const petals = 16;
    final outer = Path();
    for (var i = 0; i < petals; i++) {
      final a = i * 2 * math.pi / petals;
      final p = c + Offset(math.cos(a), math.sin(a)) * (r * 0.86);
      outer.addOval(Rect.fromCircle(center: p, radius: r * 0.14));
    }
    final ring = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.86));
    final rosette = Path.combine(PathOperation.union, outer, ring);
    if (filled) {
      canvas.drawPath(rosette, Paint()..color = color);
    } else {
      canvas.drawPath(rosette, Paint()..color = page);
      canvas.drawPath(rosette, line);
    }

    // دائرة داخلية مزدوجة
    final inner = Paint()
      ..color = filled ? page : color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r * 0.04);
    canvas.drawCircle(c, r * 0.70, inner);
    if (!filled) canvas.drawCircle(c, r * 0.64, inner..strokeWidth *= 0.7);

    // نقاط زخرفة صغيرة بين القوسين
    final dot = Paint()..color = filled ? page : color;
    for (var i = 0; i < 8; i++) {
      final a = (i + 0.5) * 2 * math.pi / 8;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * (r * 0.78),
        r * 0.035,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(_RosettePainter old) =>
      old.color != color || old.filled != filled || old.page != page;
}

/// إطار بيضوي رفيع: خطين، وزخرفة ورقة صغيرة فوك وجوه، ونقطتين عالجنبين
class _OvalPainter extends CustomPainter {
  _OvalPainter({required this.color, required this.filled, required this.page});

  final Color color;
  final bool filled;
  final Color page;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final w = size.width / 2;
    final h = size.height / 2;
    final unit = math.min(w, h);
    Rect box(double k) => Rect.fromCenter(
      center: c,
      width: size.width * k,
      height: size.height * k,
    );

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.9, unit * 0.055);

    // الحافة: بيضوي وعليه أقواس صغيرة مثل الدانتيل
    const bumps = 20;
    final edge = Path()..addOval(box(0.84));
    for (var i = 0; i < bumps; i++) {
      final a = i * 2 * math.pi / bumps;
      final p = c + Offset(math.cos(a) * w * 0.84, math.sin(a) * h * 0.84);
      edge.addOval(Rect.fromCircle(center: p, radius: unit * 0.09));
    }
    final outer = Path.combine(
      PathOperation.union,
      edge,
      Path()..addOval(box(0.84)),
    );
    if (filled) {
      canvas.drawPath(outer, Paint()..color = color);
    } else {
      canvas.drawPath(outer, Paint()..color = page);
      canvas.drawPath(outer, line);
    }

    final ink = filled ? page : color;
    final thin = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, unit * 0.035);
    canvas.drawOval(box(0.66), thin);

    // ورقة صغيرة فوك وجوه داخل الإطار
    for (final dir in const [-1.0, 1.0]) {
      final tip = c + Offset(0, dir * h * 0.62);
      final base = c + Offset(0, dir * h * 0.47);
      final leaf = Path()
        ..moveTo(tip.dx, tip.dy)
        ..quadraticBezierTo(
          base.dx - unit * 0.16,
          (tip.dy + base.dy) / 2,
          base.dx,
          base.dy,
        )
        ..quadraticBezierTo(
          base.dx + unit * 0.16,
          (tip.dy + base.dy) / 2,
          tip.dx,
          tip.dy,
        );
      canvas.drawPath(leaf, Paint()..color = ink);
    }
    // نقطتين عالجنبين
    final dot = Paint()..color = ink;
    for (final dir in const [-1.0, 1.0]) {
      canvas.drawCircle(c + Offset(dir * w * 0.58, 0), unit * 0.04, dot);
    }
  }

  @override
  bool shouldRepaint(_OvalPainter old) =>
      old.color != color || old.filled != filled || old.page != page;
}
