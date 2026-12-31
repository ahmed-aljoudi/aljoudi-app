// أحمد ٣١ ك١: «الاهداء شيلها حاليا»: اللوحة مشالة من «عن التطبيق»،
// والملف محفوظ هنا حتى ترجع لما يكول. صفحة «عن التطبيق» رجعت مثل 1.15.4.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import 'jood_art.dart';

/// لوحة الإهداء لجود بصفحة «عن التطبيق» (أحمد ٣٠ ك١): رسمة دافئة لجبل
/// الجودي والسفينة وهلال وفوانيس، وفوقها الإهداء وسطر الصدقة الجارية.
/// بدون صور ولا وجوه. [title] للمعاينة بس (صيغ الإهداء).
class DedicationCard extends StatelessWidget {
  const DedicationCard({super.key, this.title});
  final String? title;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      key: const ValueKey('dedication_card'),
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _DedicationPainter(rtl: rtl)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 64),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title ?? context.tr('about_dedication'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppTheme.duaFont,
                    fontSize: 30,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    shadows: [Shadow(color: Color(0x66000000), blurRadius: 6)],
                  ),
                ),
                const SizedBox(height: 4),
                const _Flourish(),
                const SizedBox(height: 8),
                Text(
                  context.tr('about_sadaqa_line'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.7,
                    color: Colors.white,
                    shadows: [Shadow(color: Color(0x55000000), blurRadius: 4)],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// زخرفة صغيرة تحت الإهداء: خط ونجمة بالوسط
class _Flourish extends StatelessWidget {
  const _Flourish();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(150, 14), painter: _FlourishPainter());
}

class _FlourishPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final mid = Offset(s.width / 2, s.height / 2);
    final line = Paint()
      ..color = const Color(0xFFFFE6A0)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(8, mid.dy), Offset(mid.dx - 14, mid.dy), line);
    c.drawLine(Offset(mid.dx + 14, mid.dy), Offset(s.width - 8, mid.dy), line);
    c.drawCircle(Offset(4, mid.dy), 2, Paint()..color = line.color);
    c.drawCircle(Offset(s.width - 4, mid.dy), 2, Paint()..color = line.color);
    starPath(c, mid, 7, Paint()..color = const Color(0xFFFFD66B), points: 8);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DedicationPainter extends CustomPainter {
  const _DedicationPainter({required this.rtl});
  final bool rtl;

  @override
  bool shouldRepaint(_DedicationPainter o) => o.rtl != rtl;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9A4F7E), Color(0xFFE2705A), Color(0xFFF4A65E)],
          stops: [0, .55, 1],
        ).createShader(rect),
    );
    double ex(double f) => rtl ? w * f : w * (1 - f);
    double sx(double f) => rtl ? w * (1 - f) : w * f;

    // نجوم وهلال بطرف البداية
    final rnd = math.Random(19);
    final st = Paint()..color = Colors.white.withValues(alpha: .8);
    for (var i = 0; i < 14; i++) {
      starPath(
        c,
        Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .16),
        1.4 + rnd.nextDouble() * 2.4,
        st,
      );
    }
    crescentPath(
      c,
      Offset(sx(.1), h * .16),
      14,
      Paint()..color = const Color(0xFFFFE6A0),
    );
    // فانوسين صغار بطرف النهاية
    lanternPath(c, Offset(ex(.08), 0), 58, glowAlpha: .45);
    lanternPath(c, Offset(ex(.17), 0), 40, glowAlpha: .45);

    // الشمس ورا الجبل
    final sun = Offset(w * .5, h * .95);
    c.drawCircle(
      sun,
      h * .55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE08A).withValues(alpha: .55),
            const Color(0xFFFFE08A).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: h * .55)),
    );

    // جبال بعيدة ثم الجودي والسفينة فوقه
    final far = Path()
      ..moveTo(0, h * .86)
      ..lineTo(w * .18, h * .8)
      ..lineTo(w * .36, h * .86)
      ..lineTo(w * .62, h * .78)
      ..lineTo(w * .82, h * .85)
      ..lineTo(w, h * .8)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(
      far,
      Paint()..color = const Color(0xFFD98E8C).withValues(alpha: .8),
    );
    final top = h * .78;
    final m = Path()
      ..moveTo(ex(-.02), h)
      ..lineTo(ex(-.02), h * .92)
      ..lineTo(ex(.1), top)
      ..lineTo(ex(.24), top)
      ..lineTo(ex(.4), h)
      ..close();
    c.drawPath(m, Paint()..color = const Color(0xFF8A4256));
    arkPath(c, Offset(ex(.17), top), math.min(w * .14, 54));
    // تلّة ناعمة قدّام
    c.drawPath(
      Path()
        ..moveTo(0, h * .94)
        ..quadraticBezierTo(w * .5, h * .86, w, h * .95)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: .14),
    );
  }
}
