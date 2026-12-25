import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../data/fasting_data.dart';
import '../l10n/strings.dart';
import '../screens/tasbeeh_screen.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';
import '../widgets/common.dart';
import '../widgets/tasbeeh_looks.dart';
import '../widgets/hourglass.dart';
import 'lock_soft.dart';

/// «شاشة الجودي» فوق قفل الموبايل: تطلع كل ما يشتغل الموبايل (اختيارية).
/// صفحتين بالسحب يمين ويسار: الساعة الكبيرة للصلاة القادمة، والمسبحة نفسها
/// اللي بالتطبيق (نفس العدّاد). سحبة لفوك ترجّع قفل الموبايل العادي.
class LockScreenPage extends StatefulWidget {
  const LockScreenPage({super.key, this.onClose, this.onOpenApp});

  /// يسكّر الشاشة ويرجع لقفل الموبايل
  final VoidCallback? onClose;

  /// يفتح التطبيق (بعد ما يفتح الموبايل)
  final VoidCallback? onOpenApp;

  /// ألوان الساعة (مثل الفيديو: أحمر، وغيره)
  static const colors = <String, Color>{
    'red': Color(0xFFE53935),
    'amber': Color(0xFFFFA726),
    'gold': Color(0xFFD4AF37),
    'emerald': Color(0xFF2FB57A),
    'sky': Color(0xFF42A5F5),
    'rose': Color(0xFFEC6A9C),
    'violet': Color(0xFF9C6BFF),
  };

  /// أشكال الساعة: قرص بقوس ملوّن، ساعة رملية، أرقام كبيرة
  static const faces = ['dial', 'hourglass', 'digital'];

  @override
  State<LockScreenPage> createState() => _LockScreenPageState();
}

/// تصاميم «شاشة الجودي» (أحمد ٢٥ ك١: كم تصميم اختياري، شبابي ورجالي ونسائي).
/// «الأصلي» هو اللي اعتمده (أسود، ولونه يختاره من الألوان). الباقي لكل واحد
/// خلفيته ولونه، ويا شكل المسبحة اللي يناسبه.
class LockStyle {
  const LockStyle({
    required this.id,
    required this.bg,
    this.accent,
    required this.dial,
    required this.tickLong,
    required this.tickShort,
    this.tasbeehLook,
    this.bead,
    this.fg = Colors.white,
    this.fgSoft = Colors.white70,
    this.glow = false,
    this.panel,
    this.dialEdge = const Color(0xFF3A3A40),
  });
  final String id;

  /// لون الكتابة الأساسي والخفيف (أبيض بالغامق، كحلي بالنهاري)
  final Color fg;
  final Color fgSoft;

  /// قوس القرص يضوي (مثل النيون)
  final bool glow;

  /// خلفية مربع المسبحة (null = الغامق المعتاد)
  final List<Color>? panel;
  final Color dialEdge;

  /// التصميم اللي ديرسم هسه (الشاشة وحدة، فيكفي واحد)
  static LockStyle current = all.first;

  /// الخلفية من فوك لجوه
  final List<Color> bg;

  /// لون الصلاة والقوس والذكر (null = اللون اللي يختاره)
  final Color? accent;

  /// القرص: من النص للحافة
  final List<Color> dial;
  final Color tickLong;
  final Color tickShort;

  /// شكل المسبحة ولون خرزها بهذا التصميم (null = اختياره بالمسبحة)
  final String? tasbeehLook;
  final Color? bead;

  static const all = <LockStyle>[
    LockStyle(
      id: 'classic',
      bg: [Colors.black, Colors.black],
      dial: [Color(0xFF2A2A2E), Color(0xFF0B0B0D)],
      tickLong: Color(0xFF8A8A92),
      tickShort: Color(0xFF55555C),
    ),
    // شبابي: كحلي وبنفسجي غامق ويا لون سماوي حي
    LockStyle(
      id: 'youth',
      bg: [Color(0xFF0B1026), Color(0xFF1E1456)],
      accent: Color(0xFF22D3EE),
      dial: [Color(0xFF1F2552), Color(0xFF0A0E24)],
      tickLong: Color(0xFF7C86D8),
      tickShort: Color(0xFF3A417A),
      tasbeehLook: 'ring',
      bead: Color(0xFF22D3EE),
    ),
    // رجالي: فحمي وزيتوني غامق ويا ذهبي هادي، والمسبحة خرز كهرمان
    LockStyle(
      id: 'men',
      bg: [Color(0xFF101210), Color(0xFF23261C)],
      accent: Color(0xFFC9A55A),
      dial: [Color(0xFF2C2D25), Color(0xFF101110)],
      tickLong: Color(0xFF9A9476),
      tickShort: Color(0xFF4C4B3D),
      tasbeehLook: 'amber',
      bead: Color(0xFFC98A3A),
    ),
    // نسائي: برقوقي ووردي غامق ويا وردي ناعم
    LockStyle(
      id: 'women',
      bg: [Color(0xFF2A1323), Color(0xFF4C2242)],
      accent: Color(0xFFF4A6BE),
      dial: [Color(0xFF41213A), Color(0xFF1C0D18)],
      tickLong: Color(0xFFC193AE),
      tickShort: Color(0xFF704B64),
      tasbeehLook: 'disc',
      bead: Color(0xFFF4A6BE),
    ),
    // نيون: كحلي غامق ويا قوس بنفسجي يضوي، والمسبحة دائرة خرز سماوي
    LockStyle(
      id: 'neon',
      bg: [Color(0xFF060A1C), Color(0xFF0E1433)],
      accent: Color(0xFFB59CFF),
      dial: [Color(0xFF151B3D), Color(0xFF070A1A)],
      tickLong: Color(0xFF67E8F9),
      tickShort: Color(0xFF2B3A66),
      tasbeehLook: 'ring',
      bead: Color(0xFF67E8F9),
      glow: true,
      dialEdge: Color(0xFF67E8F9),
    ),
    // ذهبي: أسود دافي ويا ذهبي، والمسبحة دائرة خرز ذهبي
    LockStyle(
      id: 'gold',
      bg: [Color(0xFF050403), Color(0xFF16100A)],
      accent: Color(0xFFE7B65C),
      dial: [Color(0xFF221A10), Color(0xFF070605)],
      tickLong: Color(0xFFB08D4E),
      tickShort: Color(0xFF4A3B22),
      tasbeehLook: 'ring',
      bead: Color(0xFFE7B65C),
      fgSoft: Color(0xFFCDBB98),
      dialEdge: Color(0xFF6B5532),
    ),
    // نهاري: فاتح هادي ويا كحلي، والمسبحة خرز أصفر
    LockStyle(
      id: 'day',
      bg: [Color(0xFFEEF0F5), Color(0xFFDCE0EA)],
      accent: Color(0xFF22348C),
      dial: [Color(0xFFF7F8FB), Color(0xFFD8DCE6)],
      tickLong: Color(0xFF7D86A8),
      tickShort: Color(0xFFBFC4D4),
      tasbeehLook: 'ring',
      bead: Color(0xFFF2B300),
      fg: Color(0xFF1B2552),
      fgSoft: Color(0xFF5A6286),
      panel: [Color(0xFFF4F5F9), Color(0xFFE0E3EC)],
      dialEdge: Color(0xFFC7CBD8),
    ),
    // زجاجي: أزرق رمادي ويا مربعات شفافة مثل الزجاج المضبب
    LockStyle(
      id: 'glass',
      bg: [Color(0xFF6A8AA0), Color(0xFF2B4256)],
      accent: Color(0xFF9FF0E4),
      dial: [Color(0x40FFFFFF), Color(0x14FFFFFF)],
      tickLong: Color(0xCCFFFFFF),
      tickShort: Color(0x55FFFFFF),
      tasbeehLook: 'disc',
      bead: Color(0xFF9FF0E4),
      fgSoft: Color(0xDDFFFFFF),
      panel: [Color(0x38FFFFFF), Color(0x14FFFFFF)],
      dialEdge: Color(0x66FFFFFF),
    ),
    // مربعات: مربعات بارزة موزّعة بعمودين على رمادي فاتح (lock_soft.dart)
    LockStyle(
      id: 'soft',
      bg: [SoftLook.bg, SoftLook.bg],
      accent: SoftLook.navy,
      dial: [Color(0xFFF7F8FB), Color(0xFFD8DCE6)],
      tickLong: Color(0xFF7D86A8),
      tickShort: Color(0xFFBFC4D4),
      fg: SoftLook.ink,
      fgSoft: SoftLook.soft,
    ),
  ];

  static LockStyle of(String id) =>
      all.firstWhere((e) => e.id == id, orElse: () => all.first);
}

class _LockScreenPageState extends State<LockScreenPage> {
  Timer? _tick;
  final _pages = PageController();
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _close() {
    HapticFeedback.selectionClick();
    widget.onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final style = LockStyle.of(s.lockScreenStyle);
    LockStyle.current = style;
    final color =
        style.accent ??
        LockScreenPage.colors[s.lockScreenColor] ??
        LockScreenPage.colors['red']!;
    // الكتابة هنا أصلاً كبيرة: تكبير خط التلفون ما يدفع الساعة برّه الشاشة
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: DecoratedBox(
          key: ValueKey('lock_style_${style.id}'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: style.bg,
            ),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragUpdate: (d) => _drag += d.delta.dy,
            onVerticalDragEnd: (_) {
              if (_drag < -90) _close();
              _drag = 0;
            },
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      children: [
                        if (style.id == 'soft')
                          SoftClockFace(
                            settings: s,
                            onOpenApp: (sec) async {
                              await s.setLockOpen(sec);
                              widget.onOpenApp?.call();
                            },
                          )
                        else
                          _ClockFace(settings: s, color: color, style: style),
                        // نفس مسبحة التطبيق (نفس العدّاد والشكل)، بحجم كبير
                        if (style.id == 'soft')
                          SoftTasbeeh(settings: s)
                        else
                          _LockTasbeeh(settings: s, color: color, style: style),
                      ],
                    ),
                  ),
                  _Bottom(
                    color: color,
                    onClose: _close,
                    onOpenApp: widget.onOpenApp,
                    pages: _pages,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({
    required this.color,
    required this.onClose,
    required this.pages,
    this.onOpenApp,
  });

  final Color color;
  final VoidCallback onClose;
  final VoidCallback? onOpenApp;
  final PageController pages;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('lock_open_app'),
            tooltip: context.tr('lock_open_app'),
            onPressed: onOpenApp,
            icon: Icon(Icons.home_rounded, color: LockStyle.current.fgSoft),
          ),
          Expanded(
            child: InkWell(
              key: const ValueKey('lock_close'),
              onTap: onClose,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.keyboard_arrow_up_rounded, color: color, size: 30),
                  Text(
                    context.tr('lock_swipe_up'),
                    style: TextStyle(
                      color: LockStyle.current.fgSoft,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('lock_switch_page'),
            tooltip: context.tr('lock_tasbeeh_page'),
            onPressed: () {
              final p = pages.hasClients ? (pages.page ?? 0).round() : 0;
              pages.animateToPage(
                p == 0 ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            },
            icon: Icon(
              Icons.swap_horiz_rounded,
              color: LockStyle.current.fgSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// الساعة الكبيرة: الصلاة القادمة ووقتها، والباقي لها
class _ClockFace extends StatelessWidget {
  const _ClockFace({
    required this.settings,
    required this.color,
    required this.style,
  });
  final SettingsService settings;
  final Color color;
  final LockStyle style;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final now = PrayerService.now();
    final next = PrayerService.next(s);
    final left = next.time.difference(now);
    final frac = PrayerService.elapsedFraction(s).clamp(0.0, 1.0);
    final face = LockScreenPage.faces.contains(s.lockScreenFace)
        ? s.lockScreenFace
        : 'dial';
    // بدون صفر زايد بأول الساعات: «١:١٩:٠٤» مو «٠١:١٩:٠٤» (أحمد ٢٥ ك١)
    var countdown = Arabic.countdown(left, arabicDigits: context.isAr);
    if (countdown.length > 1 &&
        (countdown.startsWith('0') || countdown.startsWith('٠')) &&
        countdown[1] != ':') {
      countdown = countdown.substring(1);
    }
    final size = MediaQuery.of(context).size;
    final dial = math.min(size.width * 0.86, size.height * 0.5);

    Widget clock;
    switch (face) {
      case 'hourglass':
        clock = Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HourglassView(
              key: const ValueKey('lock_hourglass'),
              fraction: frac,
              height: dial * 0.9,
              sand: color,
            ),
            const SizedBox(width: 18),
            _BigCount(text: countdown, color: color, size: dial * 0.16),
          ],
        );
      case 'digital':
        clock = Column(
          key: const ValueKey('lock_digital'),
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              child: Text(
                context.time(now),
                style: TextStyle(
                  color: LockStyle.current.fg,
                  fontSize: dial * 0.3,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ),
            _BigCount(text: countdown, color: color, size: dial * 0.14),
          ],
        );
      default:
        clock = SizedBox(
          key: const ValueKey('lock_dial'),
          width: dial,
          height: dial,
          child: CustomPaint(
            painter: LockDialPainter(
              remaining: 1 - frac,
              color: color,
              style: style,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BigCount(
                    text: countdown,
                    color: LockStyle.current.fg,
                    size: dial * 0.2,
                  ),
                  // «الوقت المتبقي» جوه الدائرة تحت الأرقام
                  Text(
                    context.tr('home_time_left'),
                    key: const ValueKey('lock_time_left_in_dial'),
                    style: TextStyle(
                      color: LockStyle.current.fgSoft,
                      fontSize: dial * 0.055,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    }

    // فوك: الساعة هسه وتاريخ اليوم (أحمد ٢٥ ك١)، وبعدها الصلاة القادمة
    final hijri =
        Fasting.hijri(now, s.hijriOffset) ??
        HijriCalendar.fromDate(DateTime(now.year, now.month, now.day));
    final hijriText = context.tr('home_hijri_date', {
      'd': context.num(hijri.hDay),
      'm': context.isAr
          ? hijri.longMonthName
          : Arabic.hijriMonthEn(hijri.hMonth),
      'y': context.num(hijri.hYear),
    });
    return Column(
      children: [
        const SizedBox(height: 10),
        if (face != 'digital')
          FittedBox(
            child: Text(
              context.time(now),
              key: const ValueKey('lock_now_time'),
              style: TextStyle(
                color: LockStyle.current.fg,
                fontSize: 56,
                fontWeight: FontWeight.w300,
              ),
            ),
          ),
        Text(
          '${Arabic.weekdayFor(now, context.lang)}، $hijriText',
          key: const ValueKey('lock_today'),
          textAlign: TextAlign.center,
          style: TextStyle(color: LockStyle.current.fg, fontSize: 18),
        ),
        Text(
          Arabic.gregorianFor(now, context.lang),
          style: TextStyle(color: LockStyle.current.fgSoft, fontSize: 16),
        ),
        // خط خفيف يعزل التاريخ عن الصلاة القادمة (أحمد ٢٥ ك١)
        Container(
          key: const ValueKey('lock_date_divider'),
          width: 180,
          height: 1,
          margin: const EdgeInsets.symmetric(vertical: 14),
          color: LockStyle.current.fgSoft.withValues(alpha: .35),
        ),
        Text(
          context.tr('lock_next_title'),
          style: TextStyle(
            color: LockStyle.current.fgSoft,
            fontSize: 18,
            height: 1.0,
          ),
        ),
        // الصلاة القادمة واسمها ووقتها مجموعة وحدة قريبة (أحمد ٢٥ ك١)
        FittedBox(
          child: Text(
            context.prayer(next.prayer),
            style: TextStyle(
              color: color,
              fontSize: 48,
              height: 1.15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          context.time(next.time),
          style: TextStyle(
            color: LockStyle.current.fg,
            fontSize: 34,
            height: 1.0,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: clock),
          ),
        ),
        if (face != 'dial')
          Text(
            context.tr('home_time_left'),
            style: TextStyle(color: LockStyle.current.fgSoft, fontSize: 16),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _BigCount extends StatelessWidget {
  const _BigCount({
    required this.text,
    required this.color,
    required this.size,
  });
  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textDirection: TextDirection.ltr,
    style: TextStyle(
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w300,
      letterSpacing: 1.5,
    ),
  );
}

/// قرص أسود بشرطات حوله، وقوس ملوّن بقدر الوقت الباقي للصلاة القادمة
/// (مثل الفيديو اللي دزّه: القوس يصغر كل ما يقرب الأذان).
class LockDialPainter extends CustomPainter {
  LockDialPainter({
    required this.remaining,
    required this.color,
    this.style = const LockStyle(
      id: 'classic',
      bg: [Colors.black, Colors.black],
      dial: [Color(0xFF2A2A2E), Color(0xFF0B0B0D)],
      tickLong: Color(0xFF8A8A92),
      tickShort: Color(0xFF55555C),
    ),
  });
  final double remaining;
  final Color color;
  final LockStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // القرص
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: style.dial,
          stops: const [0.2, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = style.dialEdge,
    );
    // الشرطات
    const ticks = 120;
    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < ticks; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / ticks;
      final long = i % 10 == 0;
      final inner = r * (long ? 0.80 : 0.85);
      tick
        ..color = long ? style.tickLong : style.tickShort
        ..strokeWidth = long ? 2.4 : 1.2;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * inner,
        c + Offset(math.cos(a), math.sin(a)) * (r * 0.92),
        tick,
      );
    }
    // القوس الملوّن (الباقي)
    final sweep = 2 * math.pi * remaining.clamp(0.0, 1.0);
    if (sweep > 0.01) {
      final rect = Rect.fromCircle(center: c, radius: r * 0.735);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.12
          ..strokeCap = StrokeCap.butt
          ..maskFilter = style.glow
              ? const MaskFilter.blur(BlurStyle.solid, 10)
              : null
          ..shader = SweepGradient(
            endAngle: sweep,
            colors: [color.withValues(alpha: 0.15), color],
            transform: const GradientRotation(-math.pi / 2),
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(LockDialPainter old) =>
      old.remaining != remaining ||
      old.color != color ||
      old.style.id != style.id;
}

/// المسبحة بقفل الشاشة: الذكر بخط كبير، والخرز كبير، والدكّة بأي مكان تعدّ.
/// العدّاد نفسه اللي بالتطبيق.
class _LockTasbeeh extends StatefulWidget {
  const _LockTasbeeh({
    required this.settings,
    required this.color,
    required this.style,
  });
  final SettingsService settings;
  final Color color;
  final LockStyle style;

  @override
  State<_LockTasbeeh> createState() => _LockTasbeehState();
}

class _LockTasbeehState extends State<_LockTasbeeh> {
  int _i = 0;

  Future<void> _reset(SettingsService s, TasbeehPhrase p) async {
    final ok = await confirmAction(
      context,
      title: context.tr('tasbeeh_reset_title'),
      message: context.tr('tasbeeh_reset_message', {'name': p.text}),
      confirmLabel: context.tr('tasbeeh_reset_confirm'),
    );
    if (!ok) return;
    await s.setTasbeehCount(p.key, 0);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final all = allTasbeeh(s);
    final p = all[_i % all.length];
    final count = s.tasbeehCount(p.key);
    final total = all.fold<int>(0, (a, x) => a + s.tasbeehCount(x.key));
    final target = tasbeehTargetFor(s, p);
    final look =
        widget.style.tasbeehLook ??
        (const ['ring', 'disc', 'amber'].contains(s.tasbeehLook)
            ? s.tasbeehLook
            : 'amber');
    final size = MediaQuery.of(context).size;
    final big = math.min(size.width * 0.82, size.height * 0.46);
    return GestureDetector(
      key: const ValueKey('lock_tasbeeh'),
      behavior: HitTestBehavior.opaque,
      onTap: () =>
          tasbeehCount(s, p.key, target: target, sound: s.lockTasbeehBead),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton(
                tooltip: context.tr('tasbeeh_title'),
                onPressed: () =>
                    setState(() => _i = (_i + all.length - 1) % all.length),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: LockStyle.current.fgSoft,
                  size: 34,
                ),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    p.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppTheme.duaFont,
                      color: widget.color,
                      fontSize: 40,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: context.tr('tasbeeh_title'),
                onPressed: () => setState(() => _i = (_i + 1) % all.length),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: LockStyle.current.fgSoft,
                  size: 34,
                ),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: TasbeehLookView(
                look: look,
                count: count,
                target: target,
                size: big,
                color:
                    widget.style.bead ??
                    Color(SettingsService.beadColors[s.beadColor]!),
                onTap: () => tasbeehCount(
                  s,
                  p.key,
                  target: target,
                  sound: s.lockTasbeehBead,
                ),
                plain: true,
                panel: widget.style.panel,
                ink: widget.style.fg,
              ),
            ),
          ),
          // العدّاد (هذا الذكر) بالسبحة نفسها، وهنا مجموع كل الأذكار سوا
          Text(
            '${context.tr('tasbeeh_total')}: ${context.num(total)}',
            key: const ValueKey('lock_tasbeeh_total'),
            style: TextStyle(
              color: LockStyle.current.fg,
              fontSize: big * 0.09,
              fontWeight: FontWeight.w300,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // تصفير العدّاد: ضغطة هنا، وبعدها تأكيد بالرسالة (ضغطتين وتأكيد)
              TextButton.icon(
                key: const ValueKey('lock_tasbeeh_reset'),
                onPressed: count == 0 ? null : () => _reset(s, p),
                icon: Icon(
                  Icons.restart_alt_rounded,
                  color: LockStyle.current.fgSoft,
                ),
                label: Text(
                  context.tr('tasbeeh_reset'),
                  style: TextStyle(
                    color: LockStyle.current.fgSoft,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // صوت الطقّة: يشتغل ويطفّى من هنا نفسه
              TextButton.icon(
                key: const ValueKey('lock_tasbeeh_sound'),
                onPressed: () async {
                  await s.setLockTasbeehSound(!s.lockTasbeehSound);
                  if (mounted) setState(() {});
                },
                icon: Icon(
                  s.lockTasbeehSound
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  color: LockStyle.current.fgSoft,
                ),
                label: Text(
                  context.tr(
                    s.lockTasbeehSound ? 'lock_sound_on' : 'lock_sound_off',
                  ),
                  style: TextStyle(
                    color: LockStyle.current.fgSoft,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
