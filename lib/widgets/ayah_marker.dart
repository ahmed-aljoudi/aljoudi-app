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
  });

  final int number;
  final double size;
  final Color color;
  final Color pageColor;
  final bool stop;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RosettePainter(color: color, filled: stop, page: pageColor),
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
