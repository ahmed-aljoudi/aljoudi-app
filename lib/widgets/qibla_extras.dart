import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../models/city.dart';
import '../services/share_service.dart';
import '../services/compass_math.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../utils/arabic.dart';

/// أخضر هادئ لحالة "أنت تواجه القبلة"
const Color kQiblaOk = Color(0xFF3E9E6A);

/// يكتب الرقم بفواصل الآلاف بالإنجليزي (1,399)، وبدونها بالعربي (١٣٩٩).
String groupedNum(BuildContext context, num v) {
  final s = v.round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    // بالعربي نكتب الرقم بدون فاصلة حتى ما تلتبس مع الكسر العشري
    if (i > 0 && (s.length - i) % 3 == 0 && !context.isAr) b.write(',');
    b.write(s[i]);
  }
  return context.num(b.toString());
}

/// بطاقتان صغيرتان فوق البوصلة: الصلاة القادمة مع العد التنازلي،
/// والمسافة إلى الكعبة بالكيلومتر والميل.
class QiblaInfoRow extends StatefulWidget {
  const QiblaInfoRow({super.key, required this.active});
  final bool active;

  @override
  State<QiblaInfoRow> createState() => _QiblaInfoRowState();
}

class _QiblaInfoRowState extends State<QiblaInfoRow> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(QiblaInfoRow old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!widget.active) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final next = PrayerService.next(s);
    final left = next.time.difference(PrayerService.now());
    final km = QiblaGeo.kaabaKm(s.city.lat, s.city.lng);
    final mi = km / 1.609344;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _InfoTile(
              icon: Icons.schedule_rounded,
              label: context.tr('qibla_next_prayer'),
              value:
                  '${context.prayer(next.prayer)}  ${context.time(next.time)}',
              sub: context.tr('qibla_after', {
                't': Arabic.countdown(left, arabicDigits: context.isAr),
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _InfoTile(
              icon: Icons.place_outlined,
              label: context.tr('qibla_distance'),
              value: s.qiblaUnit == 'mi'
                  ? context.tr('qibla_mi', {'n': groupedNum(context, mi)})
                  : context.tr('qibla_km', {'n': groupedNum(context, km)}),
              sub: s.qiblaUnit == 'both'
                  ? context.tr('qibla_mi', {'n': groupedNum(context, mi)})
                  : context.tr('qibla_straight'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
  });
  final IconData icon;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: AppColors.textSoft),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // فحص ٣١ ك١: بالتلفون الصغير الوقت/المسافة چانت تنقص؛ هسه تصغر شوية
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: AppColors.textSoft),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الخريطة: كرة أرضية مرسومة بالكود، عليها خط أقصر مسار من المدينة إلى مكة.

class QiblaMapView extends StatelessWidget {
  const QiblaMapView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = s.city;
    final qibla = PrayerService.qiblaFor(c);
    final km = QiblaGeo.kaabaKm(c.lat, c.lng);
    final w = MediaQuery.of(context).size.width;
    final size = (w - 32).clamp(240.0, 420.0);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Center(
          child: SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _GlobePainter(
                lat: c.lat,
                lng: c.lng,
                you: context.tr('qibla_map_you'),
                makkah: context.tr('qibla_map_makkah'),
                north: context.tr('qibla_north'),
                rtl: context.isAr,
                dark: AppColors.dark,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('qibla_bearing', {
                    'city': c.localName(context.lang),
                    'deg': context.num(qibla.round()),
                  }),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${context.tr('qibla_distance')}: '
                  '${context.tr('qibla_km', {'n': groupedNum(context, km)})}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('qibla_map_note'),
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.6,
                    color: AppColors.textSoft,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    key: const ValueKey('qibla_open_haram_map'),
                    icon: const Icon(Icons.map_rounded),
                    label: Text(context.tr('qibla_open_haram')),
                    onPressed: () => ShareService.openUrl(
                      'https://www.google.com/maps/search/?api=1&query='
                      '$kKaabaLat,$kKaabaLng',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GlobePainter extends CustomPainter {
  _GlobePainter({
    required this.lat,
    required this.lng,
    required this.you,
    required this.makkah,
    required this.north,
    required this.rtl,
    required this.dark,
  });
  final double lat;
  final double lng;
  final String you;
  final String makkah;
  final String north;
  final bool rtl;
  final bool dark;

  static double _r(double d) => d * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final viewR = size.width / 2 - 2;
    final path = QiblaGeo.path(lat, lng, kKaabaLat, kKaabaLng);
    final mid = path[path.length ~/ 2];
    final lat0 = mid.lat;
    final lng0 = mid.lng;
    // نصف المسافة بالزاوية، حتى نكبّر الخريطة بحيث النقطتين يبينن زين
    final half =
        QiblaGeo.distanceKm(lat, lng, kKaabaLat, kKaabaLng) / 6371.0 / 2;
    final k = math.max(viewR, 0.55 * viewR / math.max(math.sin(half), 1e-3));
    final step = half * 180 / math.pi < 12 ? 5 : 15;

    Offset? proj(double la, double ln) {
      final p = _r(la), l = _r(ln - lng0), p0 = _r(lat0);
      final cosc =
          math.sin(p0) * math.sin(p) + math.cos(p0) * math.cos(p) * math.cos(l);
      if (cosc < 0) return null;
      final x = k * math.cos(p) * math.sin(l);
      final y =
          k *
          (math.cos(p0) * math.sin(p) -
              math.sin(p0) * math.cos(p) * math.cos(l));
      return c + Offset(x, -y);
    }

    final circle = Path()..addOval(Rect.fromCircle(center: c, radius: viewR));
    final sea = dark ? const Color(0xFF1C2A30) : const Color(0xFFE6F0EF);
    canvas.drawPath(circle, Paint()..color = sea);
    canvas.save();
    canvas.clipPath(circle);

    // خطوط الطول والعرض
    final grid = Paint()
      ..color = AppColors.primary.withValues(alpha: dark ? 0.25 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var la = -80; la <= 80; la += step) {
      _poly(canvas, [
        for (var ln = -180.0; ln <= 180; ln += 1) proj(la.toDouble(), ln),
      ], grid);
    }
    for (var ln = -180; ln < 180; ln += step) {
      _poly(canvas, [
        for (var la = -89.0; la <= 89; la += 1) proj(la, ln.toDouble()),
      ], grid);
    }

    // مدن للتوضيح (من قائمة مدن التطبيق)
    final dot = Paint()
      ..color = AppColors.textSoft.withValues(alpha: dark ? 0.5 : 0.35);
    for (final city in kCities) {
      final p = proj(city.lat, city.lng);
      if (p != null && (p - c).distance < viewR - 4) {
        canvas.drawCircle(p, 2.2, dot);
      }
    }

    // خط أقصر مسار (اتجاه القبلة)
    final line = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    _poly(canvas, [for (final p in path) proj(p.lat, p.lng)], line);

    final a = proj(lat, lng);
    final b = proj(kKaabaLat, kKaabaLng);
    if (a != null) {
      canvas.drawCircle(a, 9, Paint()..color = AppColors.primary);
      canvas.drawCircle(a, 4, Paint()..color = AppColors.white);
      _label(canvas, you, a + const Offset(0, -24), AppColors.primary);
    }
    if (b != null) {
      final rect = Rect.fromCenter(center: b, width: 22, height: 22);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = const Color(0xFF1F1A15),
      );
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top + 5, rect.width, 4),
        Paint()..color = const Color(0xFFD4A877),
      );
      _label(canvas, makkah, b + const Offset(0, 26), AppColors.primary);
    }
    canvas.restore();

    canvas.drawCircle(
      c,
      viewR,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // علامة الشمال (الشمال للأعلى)
    final np = Offset(c.dx + viewR * 0.72, c.dy - viewR * 0.72);
    canvas.drawCircle(np, 18, Paint()..color = AppColors.surface);
    final arrow = Path()
      ..moveTo(np.dx, np.dy - 12)
      ..lineTo(np.dx - 6, np.dy + 2)
      ..lineTo(np.dx + 6, np.dy + 2)
      ..close();
    canvas.drawPath(arrow, Paint()..color = AppColors.danger);
    _label(canvas, north, np + const Offset(0, 9), AppColors.danger, size: 12);
  }

  void _poly(Canvas canvas, List<Offset?> pts, Paint paint) {
    Path? p;
    for (final o in pts) {
      if (o == null) {
        if (p != null) canvas.drawPath(p, paint);
        p = null;
        continue;
      }
      if (p == null) {
        p = Path()..moveTo(o.dx, o.dy);
      } else {
        p.lineTo(o.dx, o.dy);
      }
    }
    if (p != null) canvas.drawPath(p, paint);
  }

  void _label(
    Canvas canvas,
    String text,
    Offset at,
    Color color, {
    double size = 15,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTheme.uiFont,
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color,
          shadows: [
            Shadow(color: AppColors.surface, blurRadius: 4),
            Shadow(color: AppColors.surface, blurRadius: 8),
          ],
        ),
      ),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_GlobePainter old) =>
      old.lat != lat || old.lng != lng || old.dark != dark || old.you != you;
}

// ---------------------------------------------------------------------------
// طريقة الشمس والقمر: بدون بوصلة. توجّه علامة الشمس (أو القمر) نحوها بالسما،
// والسهم يشير للقبلة.

class QiblaSkyView extends StatefulWidget {
  const QiblaSkyView({super.key, required this.active, this.now});
  final bool active;

  /// للاختبارات والمعاينات فقط
  final DateTime? now;

  @override
  State<QiblaSkyView> createState() => _QiblaSkyViewState();
}

class _QiblaSkyViewState extends State<QiblaSkyView> {
  Timer? _timer;
  bool? _useMoon; // null = اختيار تلقائي

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(QiblaSkyView old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    } else if (!widget.active) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = s.city;
    final now = widget.now ?? DateTime.now();
    final qibla = PrayerService.qiblaFor(c);
    final sun = CompassMath.sun(now, c.lat, c.lng);
    final moon = QiblaGeo.moon(now, c.lat, c.lng);
    final sunUp = sun.altitude > 2;
    final moonUp = moon.altitude > 2;
    final moonPicked = _useMoon ?? !sunUp;
    final useMoon = moonPicked ? moonUp : !sunUp && moonUp;
    final body = useMoon ? moon : sun;
    final visible = useMoon ? moonUp : sunUp;
    final key = useMoon ? 'moon' : 'sun';
    final w = MediaQuery.of(context).size.width;
    final size = (w * 0.78).clamp(240.0, 360.0);
    final rel = CompassMath.diff180(qibla, body.azimuth);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (sunUp && moonUp)
          Center(
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(Icons.wb_sunny_outlined),
                  label: Text(context.tr('qibla_sky_sun')),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(Icons.nightlight_outlined),
                  label: Text(context.tr('qibla_sky_moon')),
                ),
              ],
              selected: {useMoon},
              onSelectionChanged: (v) => setState(() => _useMoon = v.first),
            ),
          ),
        if (!visible) ...[
          const SizedBox(height: 24),
          Icon(Icons.bedtime_outlined, size: 64, color: AppColors.textSoft),
          const SizedBox(height: 12),
          Text(
            context.tr('qibla_sky_none'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, height: 1.6, color: AppColors.text),
          ),
        ] else ...[
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              width: size,
              height: size + 52,
              child: CustomPaint(
                painter: _SkyDialPainter(
                  rel: rel,
                  bodyAz: body.azimuth,
                  north: context.tr('qibla_north'),
                  rtl: context.isAr,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: useMoon
                          ? const Color(0xFFF4F1E8)
                          : const Color(0xFFF6C453),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (useMoon
                                      ? const Color(0xFFF4F1E8)
                                      : const Color(0xFFF6C453))
                                  .withValues(alpha: 0.6),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Icon(
                      useMoon ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                      size: 36,
                      color: useMoon
                          ? const Color(0xFF2C3440)
                          : const Color(0xFFB9741C),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('qibla_sky_hint_$key'),
                    style: const TextStyle(fontSize: 17, height: 1.6),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    rel.abs() < 3
                        ? context.tr('qibla_sky_same_$key')
                        : context.tr(
                            rel > 0
                                ? 'qibla_sky_right_$key'
                                : 'qibla_sky_left_$key',
                            {'deg': context.num(rel.abs().round())},
                          ),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('qibla_sky_at_$key', {
                      'deg': context.num(body.azimuth.round()),
                      'alt': context.num(body.altitude.round()),
                    }),
                    style: TextStyle(fontSize: 15, color: AppColors.textSoft),
                  ),
                  if (body.altitude < 10)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        context.tr('qibla_sky_low_$key'),
                        style: TextStyle(fontSize: 15, color: AppColors.danger),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('qibla_sky_moves'),
                    style: TextStyle(fontSize: 14, color: AppColors.textSoft),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SkyDialPainter extends CustomPainter {
  _SkyDialPainter({
    required this.rel,
    required this.bodyAz,
    required this.north,
    required this.rtl,
  });

  /// زاوية القبلة نسبة للشمس/القمر (موجب = مع عقارب الساعة)
  final double rel;
  final double bodyAz;
  final String north;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    // القرص ينزل شوية حتى علامة الشمس/القمر تبقى فوقه وما تغطي الكعبة
    final c = Offset(size.width / 2, size.height - size.width / 2);
    final r = size.width / 2 - 14;
    canvas.drawCircle(c, r, Paint()..color = AppColors.surface);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppColors.primarySoft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final tick = Paint()
      ..color = AppColors.textSoft.withValues(alpha: 0.6)
      ..strokeWidth = 1.4;
    for (var d = 0; d < 360; d += 15) {
      final a = (d - 90) * math.pi / 180;
      final len = d % 90 == 0 ? 14.0 : 7.0;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r - 2), c + dir * (r - 2 - len), tick);
    }

    // خط منقط نحو الشمس/القمر (فوق)
    final dash = Paint()
      ..color = AppColors.textSoft.withValues(alpha: 0.5)
      ..strokeWidth = 2;
    for (var y = 0.0; y < r - 10; y += 10) {
      canvas.drawLine(c - Offset(0, y), c - Offset(0, y + 5), dash);
    }

    // الشمال الحقيقي على الدائرة
    final na = (-bodyAz - 90) * math.pi / 180;
    final np = c + Offset(math.cos(na), math.sin(na)) * (r - 26);
    final tp = TextPainter(
      text: TextSpan(
        text: north,
        style: TextStyle(
          fontFamily: AppTheme.uiFont,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.danger,
        ),
      ),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    tp.paint(canvas, np - Offset(tp.width / 2, tp.height / 2));

    // سهم القبلة
    final qa = (rel - 90) * math.pi / 180;
    final dir = Offset(math.cos(qa), math.sin(qa));
    canvas.drawLine(
      c,
      c + dir * (r - 40),
      Paint()
        ..color = AppColors.accent
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    final kaaba = c + dir * (r - 22);
    final rect = Rect.fromCenter(center: kaaba, width: 26, height: 26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF1F1A15),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top + 6, rect.width, 4),
      Paint()..color = const Color(0xFFD4A877),
    );
    canvas.drawCircle(c, 10, Paint()..color = AppColors.accent);
    canvas.drawCircle(c, 4, Paint()..color = AppColors.surface);
  }

  @override
  bool shouldRepaint(_SkyDialPainter old) =>
      old.rel != rel || old.bodyAz != bodyAz || old.rtl != rtl;
}
