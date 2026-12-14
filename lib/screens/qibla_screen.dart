import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';

import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';

/// اتجاه القبلة بالبوصلة.
/// الاتجاه ينحسب من إحداثيات المدينة المختارة بالإعدادات،
/// فما يحتاج إذن الموقع (GPS) ولا إنترنت.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, this.active = true});
  final bool active;

  /// للاختبارات وتوليد صور المتجر فقط: مصدر بوصلة وهمي.
  @visibleForTesting
  static Stream<CompassEvent>? debugEvents;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _sub;
  double? _heading;
  double? _accuracy;
  bool _noSensor = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(QiblaScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && _sub == null) _start();
    if (!widget.active) _stop();
  }

  void _start() {
    final debug = QiblaScreen.debugEvents;
    if (kIsWeb && debug == null) {
      setState(() => _noSensor = true);
      return;
    }
    final events = debug ?? FlutterCompass.events;
    if (events == null) {
      setState(() => _noSensor = true);
      return;
    }
    _sub = events.listen(
      (e) {
        if (!mounted) return;
        setState(() {
          _heading = e.heading;
          _accuracy = e.accuracy;
          _noSensor = e.heading == null;
        });
      },
      onError: (_) {
        if (mounted) setState(() => _noSensor = true);
      },
    );
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final qibla = PrayerService.qiblaFor(s.city);
    final heading = _heading ?? 0;
    // الفرق بين اتجاه الموبايل واتجاه القبلة
    var diff = (qibla - heading) % 360;
    if (diff > 180) diff -= 360;
    final aligned = _heading != null && diff.abs() < 4;
    final size = (MediaQuery.of(context).size.width * 0.8).clamp(240.0, 360.0);

    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Card(
            color: aligned ? AppColors.green : AppColors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    _noSensor
                        ? 'جهازك ما بيه بوصلة'
                        : aligned
                        ? 'أنت باتجاه القبلة ✅'
                        : (_heading == null
                              ? 'جاري تشغيل البوصلة...'
                              : diff > 0
                              ? 'لف الموبايل نحو اليمين'
                              : 'لف الموبايل نحو اليسار'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: aligned ? AppColors.gold : AppColors.green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'القبلة من ${s.city.name}: ${Arabic.digits(qibla.toStringAsFixed(0))}° من الشمال',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      color: aligned ? AppColors.white : AppColors.textSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // قرص البوصلة يدور عكس اتجاه الموبايل
                  Transform.rotate(
                    angle: -heading * math.pi / 180,
                    child: CustomPaint(
                      size: Size(size, size),
                      painter: _DialPainter(qibla: qibla, heading: heading),
                    ),
                  ),
                  // سهم ثابت يمثّل اتجاه الموبايل
                  const Positioned(
                    top: 0,
                    child: Icon(
                      Icons.arrow_drop_down,
                      size: 54,
                      color: AppColors.danger,
                    ),
                  ),
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: aligned ? AppColors.gold : AppColors.green,
                      border: Border.all(color: AppColors.gold, width: 3),
                    ),
                    child: const Icon(
                      Icons.mosque,
                      color: AppColors.white,
                      size: 36,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'طريقة الاستخدام',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.green,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '١. خلّي الموبايل مسطّح على كفّك أو على الطاولة.\n'
                    '٢. لف بهدوء لحد ما يصير رمز الكعبة والخط الذهبي تحت السهم الأحمر.\n'
                    '٣. ابتعد عن الحديد والسماعات والأجهزة الكهربائية.\n'
                    '٤. إذا الاتجاه مو مضبوط، حرّك الموبايل بشكل رقم ٨ بالهوا حتى تتعاير البوصلة.',
                    style: TextStyle(fontSize: 17, height: 1.7),
                  ),
                  if (_accuracy != null && _accuracy! > 30) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'دقة البوصلة ضعيفة هسه، سوّي حركة رقم ٨ بالموبايل.',
                      style: TextStyle(fontSize: 16, color: AppColors.danger),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'المدينة المختارة: ${s.city.name} (تتغيّر من الإعدادات)',
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textSoft,
                    ),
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

class _DialPainter extends CustomPainter {
  _DialPainter({required this.qibla, required this.heading});
  final double qibla;
  final double heading; // حتى تبقى حروف الاتجاهات معدولة للقراءة

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    canvas.drawCircle(c, r - 4, Paint()..color = AppColors.white);
    canvas.drawCircle(
      c,
      r - 4,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(
      c,
      r - 30,
      Paint()
        ..color = AppColors.greenLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // علامات الدرجات
    final tick = Paint()
      ..color = AppColors.textSoft
      ..strokeWidth = 1.5;
    for (var d = 0; d < 360; d += 10) {
      final a = (d - 90) * math.pi / 180;
      final len = d % 90 == 0 ? 18.0 : 9.0;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 6);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 6 - len);
      canvas.drawLine(p1, p2, tick);
    }

    // الاتجاهات الأربعة
    const labels = {0: 'ش', 90: 'شر', 180: 'ج', 270: 'غ'};
    labels.forEach((deg, label) {
      final a = (deg - 90) * math.pi / 180;
      final pos = c + Offset(math.cos(a), math.sin(a)) * (r - 44);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: AppTheme.uiFont,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: deg == 0 ? AppColors.danger : AppColors.green,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      // نعدل الحرف حتى يبقى مقروء مهما لفت البوصلة
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(heading * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    });

    // خط القبلة
    final qa = (qibla - 90) * math.pi / 180;
    final dir = Offset(math.cos(qa), math.sin(qa));
    canvas.drawLine(
      c,
      c + dir * (r - 40),
      Paint()
        ..color = AppColors.gold
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    // رمز الكعبة على طرف الخط
    final kaaba = c + dir * (r - 22);
    final rect = Rect.fromCenter(center: kaaba, width: 24, height: 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()..color = AppColors.text,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + 6, rect.width, 4),
      Paint()..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.qibla != qibla || old.heading != heading;
}
