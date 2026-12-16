// رسومات للمعاينة فقط: شكل ويدجت الساعة (نفس رسم الأندرويد) ولوحة ألوان التجويد
import 'dart:math' as math;

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/tajweed_screen.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:material_ui/material_ui.dart';

/// شكل ويدجت الساعة مثل ما يرسمه PrayerClockWidget.kt، بأوقات مثال
class ClockWidgetMock extends StatelessWidget {
  const ClockWidgetMock({super.key});

  static const names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
  static const times = [
    5 * 60 + 20,
    11 * 60 + 58,
    14 * 60 + 43,
    17 * 60,
    18 * 60 + 20,
  ];
  static const strs = ['5:20', '11:58', '2:43', '5:00', '6:20'];

  Widget _dial(int now, double size) {
    var next = times.indexWhere((t) => t > now);
    if (next < 0) next = 0;
    final left = ((times[next] - now) + 1440) % 1440;
    final h = left ~/ 60, m = left % 60;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size.square(size), painter: _Dial(next)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                names[next],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:00',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                strs[next],
                style: const TextStyle(color: Color(0xFFFCEBC4), fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E3A4A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text(
                'ويدجت الساعة (مثال)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'الصلاة الجاية بالأبيض، والقوس من الصلاة اللي فاتت لحد الجاية',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 18),
              _dial(13 * 60 + 10, 250),
              const SizedBox(height: 10),
              const Text(
                'الساعة ١:١٠ الظهر',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 18),
              _dial(20 * 60 + 30, 200),
              const SizedBox(height: 10),
              const Text(
                'الساعة ٨:٣٠ بالليل',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dial extends CustomPainter {
  _Dial(this.next);
  final int next;

  double _angle(int minutes) => ((minutes / 1440) * 360 + 180) % 360;

  @override
  void paint(Canvas c, Size size) {
    final half = size.width / 2;
    final o = Offset(half, half);
    const cream = Color(0xFFFCEBC4);
    c.drawCircle(
      o,
      half * 0.98,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.2),
          colors: const [Color(0xFFE8A07A), Color(0xFFC2622F)],
        ).createShader(Rect.fromCircle(center: o, radius: half)),
    );
    final ringR = half * 0.56;
    c.drawCircle(
      o,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = half * 0.035
        ..color = cream.withAlpha(110),
    );
    for (var h = 0; h < 24; h++) {
      final a = ((h * 15 + 180) % 360) * math.pi / 180;
      final long = h % 6 == 0;
      final r1 = ringR - half * 0.05;
      final r2 = ringR - half * (long ? 0.11 : 0.08);
      c.drawLine(
        Offset(half + r1 * math.sin(a), half - r1 * math.cos(a)),
        Offset(half + r2 * math.sin(a), half - r2 * math.cos(a)),
        Paint()
          ..color = cream.withAlpha(150)
          ..strokeWidth = half * (long ? 0.022 : 0.012),
      );
    }
    final t = ClockWidgetMock.times;
    final prev = next == 0 ? t.length - 1 : next - 1;
    final a0 = _angle(t[prev]);
    final sweep = ((_angle(t[next]) - a0) + 360) % 360;
    c.drawArc(
      Rect.fromCircle(center: o, radius: ringR),
      (a0 - 90) * math.pi / 180,
      sweep * math.pi / 180,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = half * 0.06
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withAlpha(220),
    );
    for (var i = 0; i < t.length; i++) {
      final a = _angle(t[i]) * math.pi / 180;
      final hl = i == next;
      final p = Offset(half + ringR * math.sin(a), half - ringR * math.cos(a));
      c.drawCircle(
        p,
        half * (hl ? 0.075 : 0.05),
        Paint()..color = hl ? Colors.white : cream,
      );
      if (hl) {
        c.drawCircle(p, half * 0.035, Paint()..color = const Color(0xFFC2622F));
      }
      final lr = ringR + half * 0.12;
      final tp = TextPainter(
        text: TextSpan(
          text: ClockWidgetMock.names[i],
          style: TextStyle(
            fontSize: half * 0.115,
            color: hl ? Colors.white : cream,
            fontWeight: hl ? FontWeight.bold : FontWeight.normal,
            fontFamily: 'Tajawal',
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      final sx = math.sin(a);
      final shift = sx > 0.35
          ? 0.0
          : sx < -0.35
          ? tp.width
          : tp.width / 2;
      tp.paint(
        c,
        Offset(half + lr * sx - shift, half - lr * math.cos(a) - tp.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(_Dial old) => old.next != next;
}

/// لوحة ألوان التجويد: الهادئة جنب الزاهية
class TajweedPaletteMock extends StatelessWidget {
  const TajweedPaletteMock({super.key});

  @override
  Widget build(BuildContext context) {
    final rules = [
      for (final r in kTajweedRules)
        if (!['b', 'h', 's'].contains(r.code)) r,
    ];
    return Scaffold(
      backgroundColor: const Color(0xFFF8F2E6),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'ألوان التجويد',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'تختار: هادئة (الافتراضي) أو زاهية',
              style: TextStyle(fontSize: 15, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                Expanded(child: SizedBox()),
                SizedBox(
                  width: 70,
                  child: Text(
                    'هادئة',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: Text(
                    'زاهية',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            for (final r in rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.nameAr,
                        style: TextStyle(
                          fontSize: 19,
                          fontFamily: 'Amiri',
                          color: kTajweedCalm[r.code],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 70,
                      child: Center(
                        child: CircleAvatar(
                          radius: 11,
                          backgroundColor: kTajweedCalm[r.code],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 70,
                      child: Center(
                        child: CircleAvatar(
                          radius: 11,
                          backgroundColor: r.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// شكل إشعار أوقات الصلاة على قفل الشاشة (تقريبي، كل موبايل يرسمه بطريقته)
class LockScreenMock extends StatelessWidget {
  const LockScreenMock({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3A4A5E), Color(0xFF1C2430)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const SizedBox(height: 30),
                const Icon(Icons.lock_outline, color: Colors.white70),
                const SizedBox(height: 10),
                const Text(
                  '1:10',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 84,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const Text(
                  'الأربعاء ١٦ كانون الأول',
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(235),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.mosque,
                            size: 18,
                            color: Color(0xFFC2622F),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'الجودي',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCEBC4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              '01:33:00',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFC2622F),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'الجاية: العصر • 2:43',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'الفجر 5:20  ·  الظهر 11:58  ·  العصر 2:43  ·  المغرب 5:00  ·  العشاء 6:20',
                        style: TextStyle(fontSize: 14, color: Colors.black87),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'إشعار هادئ بدون صوت، تشغّله من: التذكيرات ← أوقات الصلاة بقفل الشاشة',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// المصحف وفوكه نافذة شرح حكم (مثل لما تضغط حرف ملوّن)
class RuleSheetPreview extends StatefulWidget {
  const RuleSheetPreview({super.key, required this.code});
  final String code;
  @override
  State<RuleSheetPreview> createState() => _RuleSheetPreviewState();
}

class _RuleSheetPreviewState extends State<RuleSheetPreview> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showTajweedRuleSheet(
        context,
        kTajweedRules.firstWhere((r) => r.code == widget.code),
        onVerse: () {},
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      const QuranReaderScreen(initialPage: 604);
}
