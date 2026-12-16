import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// خلفيات الواجهة: مشاهد جوامع مرسومة بالكود (بدون صور، فحجمها صفر تقريباً).
/// كلها اختيارية، والافتراضي بدون خلفية.
///
/// حتى تضيف مشهد: زيد سطر بـ [kScenes] واختار نوعه ([SceneKind]) وألوانه.
enum SceneKind {
  /// بوابة بقوس مدبّب وإطار مشبّك مضوي وفانوس
  portal,

  /// واجهة جامع بقبّة وباب مشبّك وشبابيك طويلة
  dome,

  /// جدار بثلاث شبابيك مقوّسة مضوية
  windows,

  /// قبّة ومنارتين على السما (ظل) ويا هلال ونجوم
  skyline,

  /// أروقة بأقواس متتالية
  arcade,
}

class MosqueScene {
  final String id;
  final String nameAr;
  final String nameEn;
  final SceneKind kind;

  /// السما من فوق لجوّا
  final Color skyTop, skyBottom;

  /// لون الجدار (الفاتح والظل)
  final Color wall, wallShade;

  /// لون الضوء الدافي
  final Color glow;

  /// نجوم وهلال (لليل والمغرب)
  final bool stars;
  const MosqueScene({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.kind,
    required this.skyTop,
    required this.skyBottom,
    required this.wall,
    required this.wallShade,
    this.glow = const Color(0xFFFFE2A6),
    this.stars = false,
  });
}

const List<MosqueScene> kScenes = [
  MosqueScene(
    id: 'portal_dusk',
    nameAr: 'بوابة المغرب',
    nameEn: 'Dusk portal',
    kind: SceneKind.portal,
    skyTop: Color(0xFF5D7196),
    skyBottom: Color(0xFFB9C6DC),
    wall: Color(0xFF8E9DBB),
    wallShade: Color(0xFF66779A),
  ),
  MosqueScene(
    id: 'dome_dusk',
    nameAr: 'قبّة المغرب',
    nameEn: 'Dusk dome',
    kind: SceneKind.dome,
    skyTop: Color(0xFF4F6A93),
    skyBottom: Color(0xFFC9D6E6),
    wall: Color(0xFFD9DFEA),
    wallShade: Color(0xFF9DA9C0),
  ),
  MosqueScene(
    id: 'windows_night',
    nameAr: 'شبابيك الليل',
    nameEn: 'Night windows',
    kind: SceneKind.windows,
    skyTop: Color(0xFF1B2440),
    skyBottom: Color(0xFF34436A),
    wall: Color(0xFF3E4C72),
    wallShade: Color(0xFF2A3554),
    stars: true,
  ),
  MosqueScene(
    id: 'skyline_night',
    nameAr: 'هلال ومنارات',
    nameEn: 'Crescent and minarets',
    kind: SceneKind.skyline,
    skyTop: Color(0xFF141B30),
    skyBottom: Color(0xFF3B4A75),
    wall: Color(0xFF34416A),
    wallShade: Color(0xFF1F2742),
    stars: true,
  ),
  MosqueScene(
    id: 'dome_dawn',
    nameAr: 'قبّة الفجر',
    nameEn: 'Dawn dome',
    kind: SceneKind.dome,
    skyTop: Color(0xFF8C93B8),
    skyBottom: Color(0xFFF2CDBE),
    wall: Color(0xFFEDE4E2),
    wallShade: Color(0xFFBDAFB5),
  ),
  MosqueScene(
    id: 'arcade_sand',
    nameAr: 'أروقة رملية',
    nameEn: 'Sand arcade',
    kind: SceneKind.arcade,
    skyTop: Color(0xFFC9A882),
    skyBottom: Color(0xFFF3E3C9),
    wall: Color(0xFFE6D3B5),
    wallShade: Color(0xFFB89B76),
  ),
  MosqueScene(
    id: 'portal_teal',
    nameAr: 'بوابة تركوازية',
    nameEn: 'Teal portal',
    kind: SceneKind.portal,
    skyTop: Color(0xFF3F6E6C),
    skyBottom: Color(0xFFA9CBC6),
    wall: Color(0xFF7FA6A2),
    wallShade: Color(0xFF55817D),
  ),
  MosqueScene(
    id: 'windows_rose',
    nameAr: 'شبابيك وردية',
    nameEn: 'Rose windows',
    kind: SceneKind.windows,
    skyTop: Color(0xFF8A6B7E),
    skyBottom: Color(0xFFE8C9CC),
    wall: Color(0xFFD7B9BE),
    wallShade: Color(0xFFA9868F),
  ),
  MosqueScene(
    id: 'dome_night',
    nameAr: 'قبّة الليل',
    nameEn: 'Night dome',
    kind: SceneKind.dome,
    skyTop: Color(0xFF141B2D),
    skyBottom: Color(0xFF2F3D63),
    wall: Color(0xFF56648A),
    wallShade: Color(0xFF39456A),
    stars: true,
  ),
  MosqueScene(
    id: 'skyline_dawn',
    nameAr: 'منارات الفجر',
    nameEn: 'Dawn minarets',
    kind: SceneKind.skyline,
    skyTop: Color(0xFF5B6E9A),
    skyBottom: Color(0xFFF0C59E),
    wall: Color(0xFF3D4766),
    wallShade: Color(0xFF2C3450),
  ),
  MosqueScene(
    id: 'arcade_olive',
    nameAr: 'أروقة زيتونية',
    nameEn: 'Olive arcade',
    kind: SceneKind.arcade,
    skyTop: Color(0xFF55705A),
    skyBottom: Color(0xFFC9D3B8),
    wall: Color(0xFFB7C2A6),
    wallShade: Color(0xFF7F9079),
  ),
  MosqueScene(
    id: 'portal_violet',
    nameAr: 'بوابة الخزامى',
    nameEn: 'Lavender portal',
    kind: SceneKind.portal,
    skyTop: Color(0xFF5A4F78),
    skyBottom: Color(0xFFC6BCDC),
    wall: Color(0xFF9C90BA),
    wallShade: Color(0xFF746893),
  ),
  MosqueScene(
    id: 'windows_white',
    nameAr: 'جدار أبيض',
    nameEn: 'White wall',
    kind: SceneKind.windows,
    skyTop: Color(0xFF7E95B5),
    skyBottom: Color(0xFFE3EAF2),
    wall: Color(0xFFEEF1F6),
    wallShade: Color(0xFFBFC8D6),
  ),
  MosqueScene(
    id: 'dome_gold',
    nameAr: 'قبّة ذهبية',
    nameEn: 'Golden dome',
    kind: SceneKind.dome,
    skyTop: Color(0xFF9C7A55),
    skyBottom: Color(0xFFF6DDB4),
    wall: Color(0xFFF1E4CC),
    wallShade: Color(0xFFC6AC86),
  ),
];

MosqueScene? sceneById(String id) {
  for (final s in kScenes) {
    if (s.id == id) return s;
  }
  return null;
}

/// يرسم المشهد بأي حجم. يرسم مرة وحدة (ما يتحرك) فخفيف.
class ScenePainter extends CustomPainter {
  final MosqueScene scene;
  const ScenePainter(this.scene);

  @override
  bool shouldRepaint(ScenePainter old) => old.scene.id != scene.id;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sc = scene;
    canvas.clipRect(Offset.zero & size);

    // السما
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sc.skyTop, sc.skyBottom],
        ).createShader(Offset.zero & size),
    );
    if (sc.stars) _stars(canvas, size);

    final ground = h * 0.86;
    switch (sc.kind) {
      case SceneKind.portal:
        _portal(canvas, size, ground);
      case SceneKind.dome:
        _dome(canvas, size, ground);
      case SceneKind.windows:
        _windows(canvas, size, ground);
      case SceneKind.skyline:
        _skyline(canvas, size, ground);
      case SceneKind.arcade:
        _arcade(canvas, size, ground);
    }
    _floor(canvas, size, ground, w);
  }

  // ---------- أدوات ----------

  static Path arch(Rect r, {double point = 0.55}) {
    // قوس مدبّب: الجوانب مستقيمة لحد خط البداية، وبعدين منحنيين يلتقون بالراس
    final spring = r.top + r.width * point;
    final cx = r.center.dx;
    return Path()
      ..moveTo(r.left, r.bottom)
      ..lineTo(r.left, spring)
      ..cubicTo(
        r.left,
        spring - r.width * 0.42,
        cx - r.width * 0.14,
        r.top + r.width * 0.07,
        cx,
        r.top,
      )
      ..cubicTo(
        cx + r.width * 0.14,
        r.top + r.width * 0.07,
        r.right,
        spring - r.width * 0.42,
        r.right,
        spring,
      )
      ..lineTo(r.right, r.bottom)
      ..close();
  }

  void _glowRect(Canvas c, Offset center, double radius, double a) {
    c.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            scene.glow.withValues(alpha: a),
            scene.glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// نقشة مشبّكة مضوية داخل شكل
  void _lattice(Canvas c, Path shape, Rect bounds, {double cell = 9}) {
    c.save();
    c.clipPath(shape);
    c.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(scene.glow, Colors.white, .35)!,
            Color.lerp(scene.glow, const Color(0xFF6B4A2B), .35)!,
          ],
          radius: .9,
        ).createShader(bounds),
    );
    final dark = Paint()
      ..color = Color.lerp(
        scene.wallShade,
        Colors.black,
        .45,
      )!.withValues(alpha: .75);
    final s = cell;
    var row = 0;
    for (var y = bounds.top; y < bounds.bottom + s; y += s * .86) {
      final shift = row.isOdd ? s / 2 : 0.0;
      for (var x = bounds.left - s + shift; x < bounds.right + s; x += s) {
        // نجمة ثمانية صغيرة (مربعين واحد مايل)
        final r = s * .27;
        c.drawRect(Rect.fromCircle(center: Offset(x, y), radius: r), dark);
        c.save();
        c.translate(x, y);
        c.rotate(math.pi / 4);
        c.drawRect(Rect.fromCircle(center: Offset.zero, radius: r), dark);
        c.restore();
      }
      row++;
    }
    c.restore();
  }

  void _stroke(
    Canvas c,
    Path p,
    double width, {
    double blur = 0,
    double a = 1,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = scene.glow.withValues(alpha: a);
    if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    c.drawPath(p, paint);
  }

  void _stars(Canvas c, Size size) {
    final rnd = math.Random(scene.id.hashCode);
    final p = Paint()..color = Colors.white;
    for (var i = 0; i < 46; i++) {
      final o = Offset(
        rnd.nextDouble() * size.width,
        rnd.nextDouble() * size.height * 0.5,
      );
      p.color = Colors.white.withValues(alpha: .35 + rnd.nextDouble() * .55);
      c.drawCircle(o, .6 + rnd.nextDouble() * 1.1, p);
    }
    // هلال
    final m = Offset(size.width * 0.82, size.height * 0.075);
    final r = size.shortestSide * 0.055;
    c.saveLayer(Rect.fromCircle(center: m, radius: r * 2), Paint());
    c.drawCircle(m, r, Paint()..color = const Color(0xFFFFF3D6));
    c.drawCircle(
      m.translate(r * .45, -r * .2),
      r * .88,
      Paint()..blendMode = BlendMode.clear,
    );
    c.restore();
  }

  void _lantern(Canvas c, Offset top, double s) {
    final line = Paint()
      ..color = scene.wallShade
      ..strokeWidth = 1;
    c.drawLine(top, top.translate(0, s * .9), line);
    final body = Rect.fromCenter(
      center: top.translate(0, s * 1.5),
      width: s * .55,
      height: s * 1.1,
    );
    _glowRect(c, body.center, s * 2.2, .55);
    c.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(s * .15)),
      Paint()..color = Color.lerp(scene.glow, Colors.white, .4)!,
    );
    c.drawRect(
      Rect.fromCenter(center: body.topCenter, width: s * .7, height: s * .14),
      Paint()..color = const Color(0xFF7A5A34),
    );
  }

  void _steps(Canvas c, double left, double right, double ground, double s) {
    for (var i = 0; i < 3; i++) {
      final y = ground - s * (3 - i);
      final grow = i * s * 1.4;
      c.drawRect(
        Rect.fromLTRB(left - grow, y, right + grow, y + s),
        Paint()
          ..color = Color.lerp(scene.wallShade, Colors.black, .2 + i * .1)!,
      );
      c.drawLine(
        Offset(left - grow, y),
        Offset(right + grow, y),
        Paint()
          ..color = Color.lerp(
            scene.wall,
            Colors.white,
            .3,
          )!.withValues(alpha: .5)
          ..strokeWidth = .8,
      );
    }
  }

  void _floor(Canvas c, Size size, double ground, double w) {
    final r = Rect.fromLTRB(0, ground, w, size.height);
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(scene.wallShade, Colors.black, .35)!,
            Color.lerp(scene.wallShade, Colors.black, .55)!,
          ],
        ).createShader(r),
    );
    // انعكاس الضوء على الرخام
    final refl = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          scene.glow.withValues(alpha: .28),
          scene.glow.withValues(alpha: 0),
        ],
      ).createShader(r);
    c.drawRect(Rect.fromLTRB(w * .38, ground, w * .62, size.height), refl);
    final tile = Paint()
      ..color = Colors.white.withValues(alpha: .07)
      ..strokeWidth = .7;
    for (var x = -w; x < w * 2; x += w / 7) {
      c.drawLine(
        Offset(w / 2 + (x - w / 2) * .55, ground),
        Offset(x, size.height),
        tile,
      );
    }
  }

  Paint _wallPaint(Rect r) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [scene.wall, Color.lerp(scene.wall, scene.wallShade, .55)!],
    ).createShader(r);

  // ---------- المشاهد ----------

  void _portal(Canvas c, Size size, double ground) {
    final w = size.width;
    final wallR = Rect.fromLTRB(0, size.height * 0.04, w, ground);
    c.drawRect(wallR, _wallPaint(wallR));
    // خطوط الحجر
    final joint = Paint()
      ..color = scene.wallShade.withValues(alpha: .35)
      ..strokeWidth = .8;
    for (var y = wallR.top + 30; y < ground; y += 34) {
      c.drawLine(Offset(0, y), Offset(w, y), joint);
    }
    final aw = math.min(w * 0.62, (ground - wallR.top) * 0.62);
    final outer = Rect.fromLTRB(
      w / 2 - aw / 2,
      wallR.top + (ground - wallR.top) * 0.1,
      w / 2 + aw / 2,
      ground,
    );
    final outerP = arch(outer);
    c.drawPath(outerP, Paint()..color = scene.wallShade);
    final mid = outer.deflate(aw * 0.09);
    final midR = Rect.fromLTRB(mid.left, mid.top, mid.right, ground);
    final midP = arch(midR);
    c.drawPath(
      midP,
      Paint()..color = Color.lerp(scene.wall, Colors.white, .25)!,
    );
    _stroke(c, midP, 6, blur: 7, a: .9);
    _stroke(c, midP, 1.6);
    // الإطار المشبّك المضوي
    final band = midR.deflate(aw * 0.035);
    final bandR = Rect.fromLTRB(band.left, band.top, band.right, ground);
    _lattice(c, arch(bandR), bandR, cell: math.max(6, aw / 26));
    // القوس الداخلي والباب
    final inner = bandR.deflate(aw * 0.09);
    final innerR = Rect.fromLTRB(inner.left, inner.top, inner.right, ground);
    final innerP = arch(innerR);
    c.drawPath(
      innerP,
      Paint()..color = Color.lerp(scene.wall, Colors.white, .4)!,
    );
    final win = Rect.fromLTRB(
      innerR.left + innerR.width * .2,
      innerR.top + innerR.width * .22,
      innerR.right - innerR.width * .2,
      innerR.top + innerR.height * .48,
    );
    _lattice(c, arch(win), win, cell: math.max(5, aw / 34));
    final door = Rect.fromLTRB(
      innerR.left + innerR.width * .16,
      innerR.top + innerR.height * .55,
      innerR.right - innerR.width * .16,
      ground - 2,
    );
    c.drawRect(
      door,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF3B2716), const Color(0xFF8A5A2E)],
        ).createShader(door),
    );
    _glowRect(c, door.bottomCenter, door.width, .45);
    _lantern(c, door.topCenter, door.width * .18);
    // أضواء أرضية على الجدار
    for (final x in [outer.left - aw * .12, outer.right + aw * .12]) {
      _glowRect(c, Offset(x, ground - 2), aw * .28, .7);
    }
    _steps(c, outer.left, outer.right, ground, size.height * .012);
  }

  void _dome(Canvas c, Size size, double ground) {
    final w = size.width, h = size.height;
    // جناحين جانبيين
    final side = Rect.fromLTRB(0, h * .5, w, ground);
    c.drawRect(side, _wallPaint(side));
    // الكتلة الوسطى
    final bw = w * .5;
    final block = Rect.fromLTRB(
      w / 2 - bw / 2,
      h * .36,
      w / 2 + bw / 2,
      ground,
    );
    c.drawRect(block, _wallPaint(block));
    c.drawRect(
      block,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = scene.wallShade.withValues(alpha: .6),
    );
    // القبّة
    final dw = bw * .74;
    final drum = Rect.fromLTRB(
      w / 2 - dw / 2,
      h * .31,
      w / 2 + dw / 2,
      h * .36,
    );
    c.drawRect(
      drum,
      Paint()..color = Color.lerp(scene.wall, scene.wallShade, .3)!,
    );
    final dome = Rect.fromLTRB(
      w / 2 - dw / 2,
      h * .31 - dw * .62,
      w / 2 + dw / 2,
      h * .31 + dw * .2,
    );
    c.save();
    c.clipRect(Rect.fromLTRB(0, 0, w, h * .315));
    c.drawOval(
      dome,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          colors: [Color.lerp(scene.wall, Colors.white, .5)!, scene.wallShade],
        ).createShader(dome),
    );
    c.restore();
    // الهلال فوق القبّة (رمح)
    final tip = Offset(w / 2, dome.top);
    final gold = Paint()..color = const Color(0xFFC9A45C);
    c.drawRect(
      Rect.fromCenter(
        center: tip.translate(0, -h * .03),
        width: 2,
        height: h * .06,
      ),
      gold,
    );
    for (final k in [.018, .038]) {
      c.drawCircle(tip.translate(0, -h * k), 3, gold);
    }
    // الباب المضوي
    final pw = bw * .5;
    final portal = Rect.fromLTRB(
      w / 2 - pw / 2,
      h * .45,
      w / 2 + pw / 2,
      ground,
    );
    c.drawRect(
      portal,
      Paint()..color = Color.lerp(scene.wall, Colors.white, .3)!,
    );
    _stroke(c, Path()..addRect(portal.inflate(4)), 4, blur: 5, a: .8);
    final screen = Rect.fromLTRB(
      portal.left + 5,
      portal.top + 5,
      portal.right - 5,
      portal.top + portal.height * .48,
    );
    _lattice(c, Path()..addRect(screen), screen, cell: math.max(6, pw / 12));
    final door = Rect.fromLTRB(
      screen.left,
      screen.bottom + 4,
      screen.right,
      ground - 1,
    );
    c.drawRect(
      door,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF6B4527),
            const Color(0xFFA9773F),
            const Color(0xFF6B4527),
          ],
        ).createShader(door),
    );
    c.drawLine(
      door.topCenter,
      door.bottomCenter,
      Paint()..color = const Color(0x55000000),
    );
    // شبابيك طويلة على الجانبين
    final ww = w * .045;
    for (final x in [
      w * .14,
      w * .86,
      block.left + bw * .12,
      block.right - bw * .12,
    ]) {
      final r = Rect.fromCenter(
        center: Offset(x, h * .7),
        width: ww,
        height: h * .26,
      );
      if (r.left > block.left &&
          r.right < block.right &&
          (x - w / 2).abs() < pw / 2 + ww) {
        continue;
      }
      _stroke(c, arch(r, point: .9), 3, blur: 4, a: .6);
      _lattice(c, arch(r, point: .9), r, cell: math.max(4, ww / 3));
    }
    _glowRect(c, Offset(w / 2, ground), pw * 1.2, .35);
    _steps(c, block.left, block.right, ground, h * .01);
  }

  void _windows(Canvas c, Size size, double ground) {
    final w = size.width, h = size.height;
    final wall = Rect.fromLTRB(0, h * .12, w, ground);
    c.drawRect(wall, _wallPaint(wall));
    // كورنيش
    c.drawRect(
      Rect.fromLTRB(0, wall.top, w, wall.top + h * .025),
      Paint()..color = Color.lerp(scene.wall, Colors.white, .2)!,
    );
    const n = 3;
    final gap = w / (n * 2 + 1);
    for (var i = 0; i < n; i++) {
      final cx = gap * (i * 2 + 1.5);
      final big = i == 1;
      final r = Rect.fromCenter(
        center: Offset(cx, h * (big ? .55 : .58)),
        width: gap * (big ? 1.15 : .95),
        height: h * (big ? .56 : .48),
      );
      final frame = arch(r.inflate(gap * .12), point: .7);
      c.drawPath(frame, Paint()..color = scene.wallShade);
      _stroke(c, arch(r, point: .7), 5, blur: 6, a: .85);
      _lattice(c, arch(r, point: .7), r, cell: math.max(6, gap / 6));
      if (big) _lantern(c, Offset(cx, r.top + r.height * .35), gap * .16);
      _glowRect(c, Offset(cx, ground), gap * .9, .4);
    }
  }

  void _skyline(Canvas c, Size size, double ground) {
    final w = size.width, h = size.height;
    final fill = Paint()..color = scene.wall;
    // القبّة
    final dw = w * .36;
    final base = h * .6;
    c.drawRect(Rect.fromLTRB(w * .2, base, w * .8, ground), fill);
    c.drawOval(
      Rect.fromLTRB(
        w / 2 - dw / 2,
        base - dw * .7,
        w / 2 + dw / 2,
        base + dw * .25,
      ),
      fill,
    );
    c.drawRect(
      Rect.fromCenter(
        center: Offset(w / 2, base - dw * .74),
        width: 2.5,
        height: h * .06,
      ),
      fill,
    );
    // منارتين
    for (final x in [w * .14, w * .86]) {
      final mw = w * .05;
      c.drawRect(Rect.fromLTRB(x - mw / 2, h * .22, x + mw / 2, ground), fill);
      c.drawRect(
        Rect.fromLTRB(x - mw * .8, h * .38, x + mw * .8, h * .4),
        fill,
      );
      c.drawRect(
        Rect.fromLTRB(x - mw * .8, h * .26, x + mw * .8, h * .275),
        fill,
      );
      final cap = Path()
        ..moveTo(x - mw / 2, h * .22)
        ..lineTo(x, h * .13)
        ..lineTo(x + mw / 2, h * .22)
        ..close();
      c.drawPath(cap, fill);
      _glowRect(c, Offset(x, h * .32), mw * 1.4, .35);
    }
    // شبابيك مضوية صغيرة
    final cnt = 7;
    for (var i = 0; i < cnt; i++) {
      final x = w * .25 + (w * .5) * (i + .5) / cnt;
      final r = Rect.fromCenter(
        center: Offset(x, h * .74),
        width: w * .025,
        height: h * .09,
      );
      c.drawPath(
        arch(r, point: .8),
        Paint()..color = Color.lerp(scene.glow, Colors.white, .2)!,
      );
      _glowRect(c, r.center, w * .04, .4);
    }
  }

  void _arcade(Canvas c, Size size, double ground) {
    final w = size.width, h = size.height;
    final wall = Rect.fromLTRB(0, h * .18, w, ground);
    c.drawRect(wall, _wallPaint(wall));
    const n = 4;
    final cw = w / n;
    for (var i = 0; i < n; i++) {
      final r = Rect.fromLTRB(
        cw * i + cw * .14,
        h * .32,
        cw * (i + 1) - cw * .14,
        ground,
      );
      final p = arch(r, point: .62);
      // جوّا الرواق: ضوء دافي متدرّج
      c.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(scene.glow, const Color(0xFF8A5A2E), .25)!,
              Color.lerp(scene.glow, Colors.white, .3)!,
            ],
          ).createShader(r),
      );
      _stroke(c, p, 2, a: .9);
      final inner = Rect.fromLTRB(
        r.left + r.width * .25,
        r.top + r.height * .35,
        r.right - r.width * .25,
        ground,
      );
      c.drawPath(
        arch(inner, point: .6),
        Paint()
          ..color = Color.lerp(
            scene.wallShade,
            Colors.black,
            .2,
          )!.withValues(alpha: .35),
      );
      _lantern(c, Offset(r.center.dx, r.top + r.width * .3), r.width * .1);
    }
    // شريط زخرفي فوق
    final band = Rect.fromLTRB(0, h * .21, w, h * .27);
    _lattice(c, Path()..addRect(band), band, cell: math.max(6, w / 40));
  }
}

/// صورة المشهد كـ ويدجت
class SceneView extends StatelessWidget {
  final MosqueScene scene;
  const SceneView(this.scene, {super.key});
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: ScenePainter(scene), size: Size.infinite),
  );
}
