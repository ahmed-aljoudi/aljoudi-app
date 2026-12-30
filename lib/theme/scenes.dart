import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'jood_scenes.dart';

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

  /// جامع كبير بقبّة وقباب صغيرة وأربع منارات، مضوي من جوّا، على سما
  /// الغروب أو الليل
  grand,

  /// داخل جامع: محراب وشبابيك طويلة وحلقة القبّة وسجاد
  interior,

  /// سجادة صلاة على عشب أخضر وقت الغروب
  meadow,

  /// رواق أقواس بيضاء بتفاصيل ذهبية، وممشى مزخرف على بحر هادي وسما صافية
  seaside,

  /// جبل الجودي وسفينة مستقرّة فوقه (رسوم «الجودي» لجود)
  judi,

  /// فوانيس معلّقة مضوية
  lanterns,

  /// زخرفة نجمية ثمانية
  pattern,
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

  /// لون وسط السما (للغروب والفجر: ثلاث درجات)
  final Color? skyMid;

  /// شمس قريبة من الأفق وغيوم خفيفة
  final bool sun;

  /// لون القبّة إذا يختلف عن الجدار
  final Color? domeColor;

  /// لون السجاد (داخل الجامع والعشب)
  final Color? carpet;

  /// لمسة واقعية: أرض رخام لمّاعة بانعكاس وتظليل أطراف
  final bool lit;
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
    this.skyMid,
    this.sun = false,
    this.domeColor,
    this.carpet,
    this.lit = false,
  });
}

const List<MosqueScene> kScenes = [
  // ---- رسوم «الجودي» لجود (أحمد ٣٠ ك١)، بألوان دافئة ----
  MosqueScene(
    id: 'judi_sunrise',
    nameAr: 'جبل الجودي عند الشروق',
    nameEn: 'Mount Judi at sunrise',
    kind: SceneKind.judi,
    skyTop: Color(0xFFE97A55),
    skyMid: Color(0xFFF5A36A),
    skyBottom: Color(0xFFFCE0B8),
    wall: Color(0xFF9C4E5E),
    wallShade: Color(0xFFD98E8C),
    glow: Color(0xFFFFD27A),
    domeColor: Color(0xFF7A4528),
  ),
  MosqueScene(
    id: 'judi_dusk',
    nameAr: 'جبل الجودي عند المغرب',
    nameEn: 'Mount Judi at dusk',
    kind: SceneKind.judi,
    skyTop: Color(0xFF2F2756),
    skyMid: Color(0xFF9A4F7E),
    skyBottom: Color(0xFFF0A36F),
    wall: Color(0xFF3C2A55),
    wallShade: Color(0xFF6E4673),
    glow: Color(0xFFFFC27A),
    domeColor: Color(0xFF5E3B26),
    stars: true,
  ),
  MosqueScene(
    id: 'lanterns_rose',
    nameAr: 'فوانيس وردية',
    nameEn: 'Rose lanterns',
    kind: SceneKind.lanterns,
    skyTop: Color(0xFFF08C7A),
    skyMid: Color(0xFFF6B38E),
    skyBottom: Color(0xFFFDE3C6),
    wall: Color(0xFFD9653B),
    wallShade: Color(0xFFB8455A),
    glow: Color(0xFFFFE08A),
    domeColor: Color(0xFFE8A33D),
  ),
  MosqueScene(
    id: 'lanterns_night',
    nameAr: 'فوانيس الليل',
    nameEn: 'Night lanterns',
    kind: SceneKind.lanterns,
    skyTop: Color(0xFF1F1B3F),
    skyMid: Color(0xFF3E2C66),
    skyBottom: Color(0xFF6C3F72),
    wall: Color(0xFFE08A3A),
    wallShade: Color(0xFF8C4A6E),
    glow: Color(0xFFFFE6A0),
    domeColor: Color(0xFFC9563F),
    stars: true,
  ),
  MosqueScene(
    id: 'pattern_amber',
    nameAr: 'زخرفة كهرمانية',
    nameEn: 'Amber pattern',
    kind: SceneKind.pattern,
    skyTop: Color(0xFFC8662F),
    skyMid: Color(0xFFE89A45),
    skyBottom: Color(0xFFF6C66A),
    wall: Color(0xFFFFF2D8),
    wallShade: Color(0xFF9A4A22),
    glow: Color(0xFFFFE9B5),
    domeColor: Color(0xFFFFFFFF),
  ),
  MosqueScene(
    id: 'pattern_rose',
    nameAr: 'زخرفة وردية',
    nameEn: 'Rose pattern',
    kind: SceneKind.pattern,
    skyTop: Color(0xFFB8455A),
    skyMid: Color(0xFFE27C8C),
    skyBottom: Color(0xFFF7B9A6),
    wall: Color(0xFFFFEFF0),
    wallShade: Color(0xFF7E2E45),
    glow: Color(0xFFFFE0C2),
    domeColor: Color(0xFFFFD27A),
  ),
  // الأولى: رسمنا إحنا بالكود على فكرة جامع أبيض على البحر
  MosqueScene(
    id: 'seaside_white_gold',
    nameAr: 'جامع أبيض على البحر',
    nameEn: 'White mosque by the sea',
    kind: SceneKind.seaside,
    skyTop: Color(0xFF3B7BC2),
    skyMid: Color(0xFF7DB1DF),
    skyBottom: Color(0xFFDCEBF6),
    wall: Color(0xFFF8F5EF),
    wallShade: Color(0xFFB5C1D0),
    glow: Color(0xFFFFE2A6),
  ),
  // ---- الجديدة: بجو صور أحمد (رسم بالكود، مو صور) ----
  MosqueScene(
    id: 'mosque_sunset',
    nameAr: 'جامع الغروب',
    nameEn: 'Mosque at sunset',
    kind: SceneKind.grand,
    skyTop: Color(0xFF3E4F7A),
    skyMid: Color(0xFFE59A6B),
    skyBottom: Color(0xFFF7D2A4),
    wall: Color(0xFFF3EBE0),
    wallShade: Color(0xFFC2AE99),
    glow: Color(0xFFFFD9A0),
    sun: true,
  ),
  MosqueScene(
    id: 'mosque_night',
    nameAr: 'جامع الليل والهلال',
    nameEn: 'Mosque under the crescent',
    kind: SceneKind.grand,
    skyTop: Color(0xFF0E1830),
    skyMid: Color(0xFF1E3157),
    skyBottom: Color(0xFF3D5784),
    wall: Color(0xFFE6DDCF),
    wallShade: Color(0xFF8F8270),
    glow: Color(0xFFFFC978),
    stars: true,
  ),
  MosqueScene(
    id: 'mosque_green_dawn',
    nameAr: 'قبّة خضراء بالفجر',
    nameEn: 'Green dome at dawn',
    kind: SceneKind.grand,
    skyTop: Color(0xFF6E86B0),
    skyMid: Color(0xFFF0B998),
    skyBottom: Color(0xFFF9E3C7),
    wall: Color(0xFFF1E8DC),
    wallShade: Color(0xFFBFAE98),
    glow: Color(0xFFFFE0A8),
    domeColor: Color(0xFF2F8A55),
    sun: true,
  ),
  MosqueScene(
    id: 'interior_red',
    nameAr: 'داخل الجامع: سجاد أحمر',
    nameEn: 'Inside the mosque: red carpet',
    kind: SceneKind.interior,
    skyTop: Color(0xFFFFFFFF),
    skyBottom: Color(0xFFF3EEE7),
    wall: Color(0xFFF8F4EE),
    wallShade: Color(0xFFD6CBBC),
    glow: Color(0xFFFFE6B8),
    carpet: Color(0xFF8E2433),
  ),
  MosqueScene(
    id: 'interior_teal',
    nameAr: 'داخل الجامع: تركواز',
    nameEn: 'Inside the mosque: teal',
    kind: SceneKind.interior,
    skyTop: Color(0xFFFFFFFF),
    skyBottom: Color(0xFFEEF5F3),
    wall: Color(0xFFF6F8F7),
    wallShade: Color(0xFFC6D4D0),
    glow: Color(0xFFC4F2E6),
    carpet: Color(0xFF2B9384),
  ),
  MosqueScene(
    id: 'meadow_rug',
    nameAr: 'سجادة على العشب',
    nameEn: 'Prayer rug on the grass',
    kind: SceneKind.meadow,
    skyTop: Color(0xFF55699A),
    skyMid: Color(0xFFE7A07A),
    skyBottom: Color(0xFFF5CFA5),
    wall: Color(0xFF5A9A42),
    wallShade: Color(0xFF2E5E24),
    glow: Color(0xFFFFD7A0),
    carpet: Color(0xFFB0303A),
    sun: true,
  ),
  MosqueScene(
    id: 'portal_white_gold',
    nameAr: 'قوس أبيض وذهب',
    nameEn: 'White arch with gold',
    kind: SceneKind.portal,
    skyTop: Color(0xFF6F89B3),
    skyBottom: Color(0xFFDDE6F1),
    wall: Color(0xFFF6F3EE),
    wallShade: Color(0xFFC9BFB0),
    glow: Color(0xFFFFD58A),
    lit: true,
  ),
  // ---- القديمة ----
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
          colors: [sc.skyTop, ?sc.skyMid, sc.skyBottom],
          stops: sc.skyMid == null ? null : const [0, .62, 1],
        ).createShader(Offset.zero & size),
    );
    final real =
        sc.kind == SceneKind.grand ||
        sc.kind == SceneKind.interior ||
        sc.kind == SceneKind.meadow ||
        sc.kind == SceneKind.seaside;
    final jood =
        sc.kind == SceneKind.judi ||
        sc.kind == SceneKind.lanterns ||
        sc.kind == SceneKind.pattern;
    if (jood) {
      paintJoodScene(canvas, size, sc);
      _finish(canvas, size);
      return;
    }
    if (sc.stars) real ? _nightSky(canvas, size) : _stars(canvas, size);
    if (sc.sun) {
      _sunAndClouds(
        canvas,
        size,
        sc.kind == SceneKind.meadow
            ? Offset(w * .68, h * .57)
            : Offset(w * (sc.domeColor == null ? .2 : .8), h * .6),
      );
    }

    final ground = h * 0.86;
    switch (sc.kind) {
      case SceneKind.portal:
        _portal(canvas, size, ground);
        if (sc.lit) {
          _marble(canvas, size, ground, () => _portal(canvas, size, ground));
          _finish(canvas, size);
          return;
        }
      case SceneKind.dome:
        _dome(canvas, size, ground);
      case SceneKind.windows:
        _windows(canvas, size, ground);
      case SceneKind.skyline:
        _skyline(canvas, size, ground);
      case SceneKind.arcade:
        _arcade(canvas, size, ground);
      case SceneKind.grand:
        _grand(canvas, size, ground);
        _finish(canvas, size);
        return;
      case SceneKind.interior:
        _interior(canvas, size);
        _finish(canvas, size);
        return;
      case SceneKind.meadow:
        _meadow(canvas, size);
        _finish(canvas, size);
        return;
      case SceneKind.seaside:
        _seaside(canvas, size);
        _finish(canvas, size);
        return;
      case SceneKind.judi:
      case SceneKind.lanterns:
      case SceneKind.pattern:
        return;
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

  // ---------- جامع أبيض على البحر: رواق أقواس بيضاء بذهبي وممشى مزخرف ----------
  // رسم من عندنا بالكود (منظور بنقطة هروب وحدة)، مو منقول من أي صورة.

  /// نقطة بالمنظور: x يمين ويسار، y الارتفاع عن الأرض، z البُعد
  Offset _sp(Size s, double x, double y, double z) {
    final f = s.width * .9;
    return Offset(s.width * .52 + x * f / z, s.height * .5 + (1.6 - y) * f / z);
  }

  /// كم بكسل تصير الوحدة الوحدة على بُعد z
  double _sl(Size s, double z) => s.width * .9 / z;

  Path _poly(List<Offset> p) => Path()..addPolygon(p, true);

  /// مستطيل بمستوى جدار ثابت x (يمتد بالبُعد z)
  Path _wallQuad(
    Size s,
    double x,
    double y1,
    double y2,
    double z1,
    double z2,
  ) => _poly([
    _sp(s, x, y1, z1),
    _sp(s, x, y2, z1),
    _sp(s, x, y2, z2),
    _sp(s, x, y1, z2),
  ]);

  /// مستطيل بمستوى الأرض (أو أي ارتفاع ثابت y)
  Path _flatQuad(
    Size s,
    double y,
    double x1,
    double x2,
    double z1,
    double z2,
  ) => _poly([
    _sp(s, x1, y, z1),
    _sp(s, x2, y, z1),
    _sp(s, x2, y, z2),
    _sp(s, x1, y, z2),
  ]);

  /// نقاط قوس مدبّب بمستوى جدار ثابت x: من أسفل الجانب القريب لأسفل البعيد
  List<Offset> _archPts(Size s, double x, double z1, double z2, double spring) {
    final span = z2 - z1, r = span * .8;
    final a0 = math.acos(-.375);
    const n = 14;
    final pts = <Offset>[_sp(s, x, 0, z1), _sp(s, x, spring, z1)];
    for (var i = 1; i <= n; i++) {
      final th = math.pi - (math.pi - a0) * i / n;
      pts.add(_sp(s, x, spring + r * math.sin(th), z1 + r + r * math.cos(th)));
    }
    for (var i = 1; i <= n; i++) {
      final th = (math.pi - a0) * (1 - i / n);
      pts.add(_sp(s, x, spring + r * math.sin(th), z2 - r + r * math.cos(th)));
    }
    pts.add(_sp(s, x, 0, z2));
    return pts;
  }

  /// غيمة بيضاء ناعمة بظل خفيف من جوّا
  void _whiteCloud(Canvas c, Offset at, double width, math.Random rnd) {
    final shade = Color.lerp(scene.skyBottom, scene.skyTop, .45)!;
    for (var k = 0; k < 7; k++) {
      final o = at.translate(
        (rnd.nextDouble() - .5) * width * .75,
        (rnd.nextDouble() - .5) * width * .06,
      );
      final cw = width * (.3 + rnd.nextDouble() * .35);
      final r = Rect.fromCenter(
        center: o,
        width: cw,
        height: cw * (.3 + rnd.nextDouble() * .12),
      );
      c.drawOval(
        r.shift(Offset(0, cw * .07)),
        Paint()
          ..color = shade.withValues(alpha: .14)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * .08),
      );
      c.drawOval(
        r,
        Paint()
          ..color = Colors.white.withValues(alpha: .82)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * .045),
      );
    }
  }

  /// نجمة ثمانية ذهبية مرسومة على جدار ثابت x (تنضغط بالمنظور)
  void _wallStar(Canvas c, Size s, double x, double y, double z, double r) {
    final at = _sp(s, x, y, z);
    final ry = r * _sl(s, z);
    final rx = (_sp(s, x, y, z - r).dx - _sp(s, x, y, z + r).dx).abs() / 2;
    if (ry < .8) return;
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(rx / ry, 1);
    final p = Paint()..color = _gold;
    for (var k = 0; k < 2; k++) {
      c.save();
      c.rotate(k * math.pi / 4);
      c.drawRect(Rect.fromCircle(center: Offset.zero, radius: ry * .72), p);
      c.restore();
    }
    c.drawCircle(Offset.zero, ry * .34, Paint()..color = scene.wall);
    c.restore();
  }

  void _seaside(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final hy = h * .5;
    final px = math.max(.6, w * .0025);

    // السما: زرقة صافية تفتح نزولاً للأفق
    final skyR = Rect.fromLTRB(0, 0, w, hy);
    c.drawRect(
      skyR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [scene.skyTop, scene.skyMid ?? scene.skyTop, scene.skyBottom],
          stops: const [0, .55, 1],
        ).createShader(skyR),
    );
    _bloom(c, Offset(w * 1.02, -h * .04), w * 1.1, const Color(0xFFFFF6E2), .5);
    final rnd = math.Random(41);
    for (final (fx, fy, fw) in const [
      (.16, .09, .52),
      (.74, .06, .44),
      (.48, .2, .34),
      (.92, .25, .3),
      (.06, .31, .3),
      (.62, .36, .22),
    ]) {
      _whiteCloud(c, Offset(w * fx, h * fy), w * fw, rnd);
    }
    // طيور بعيدة
    final bird = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = px
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3C5470).withValues(alpha: .55);
    for (final (fx, fy, fs) in const [
      (.7, .16, .022),
      (.76, .14, .016),
      (.81, .18, .013),
    ]) {
      final o = Offset(w * fx, h * fy);
      final a = w * fs;
      c.drawPath(
        Path()
          ..moveTo(o.dx - a, o.dy)
          ..quadraticBezierTo(o.dx - a * .5, o.dy - a * .55, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + a * .5, o.dy - a * .55, o.dx + a, o.dy),
        bird,
      );
    }

    // البحر: هادي، يغمق كل ما يقرب
    final seaR = Rect.fromLTRB(0, hy, w, h);
    c.drawRect(
      seaR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8CC0E2), Color(0xFF3D88C0), Color(0xFF1B5D94)],
          stops: [0, .22, 1],
        ).createShader(seaR),
    );
    // لمعات موج صغيرة
    final glint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = px;
    var gy = hy + h * .006;
    var gap = h * .005;
    while (gy < h) {
      final depth = ((gy - hy) / (h * .5)).clamp(0.0, 1.0);
      glint.color = Colors.white.withValues(alpha: .1 + .16 * depth);
      for (var k = 0; k < 5; k++) {
        final x0 = rnd.nextDouble() * w;
        final len = w * (.012 + rnd.nextDouble() * .03) * (.3 + depth * 2);
        c.drawLine(Offset(x0, gy), Offset(x0 + len, gy), glint);
      }
      gap *= 1.22;
      gy += gap;
    }
    // ضباب الأفق
    final haze = Rect.fromLTRB(0, hy - h * .03, w, hy + h * .02);
    c.drawRect(
      haze,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .5),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(haze),
    );
    // صخرة صغيرة بالبحر
    final rk = Offset(w * .87, hy + h * .012);
    final rw = w * .075, rh = h * .016;
    c.drawPath(
      Path()
        ..moveTo(rk.dx - rw / 2, rk.dy)
        ..quadraticBezierTo(
          rk.dx - rw * .3,
          rk.dy - rh,
          rk.dx - rw * .05,
          rk.dy - rh * .9,
        )
        ..quadraticBezierTo(
          rk.dx + rw * .2,
          rk.dy - rh * 1.15,
          rk.dx + rw * .5,
          rk.dy,
        )
        ..close(),
      Paint()..color = const Color(0xFF5E6E78),
    );
    c.drawLine(
      Offset(rk.dx - rw * .55, rk.dy),
      Offset(rk.dx + rw * .55, rk.dy),
      Paint()
        ..color = Colors.white.withValues(alpha: .7)
        ..strokeWidth = px,
    );

    // آخر الممشى: أرض صغيرة عليها جامع أبيض بقبّة ومنارتين
    final land = _flatQuad(size, 0, -14, 9, 76, 96);
    c.drawPath(land, Paint()..color = const Color(0xFFE6DFD2));
    _farMosque(c, size, 84);

    // الممشى
    final floor = _flatQuad(size, 0, -2.2, 1.6, .7, 76);
    final fb = floor.getBounds();
    c.drawPath(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xFFEDE3D3), Color(0xFFF2EDE6)],
        ).createShader(fb),
    );
    // خطوط البلاط على الجانبين
    final grout = Paint()
      ..color = const Color(0xFFC9BBA6).withValues(alpha: .6)
      ..strokeWidth = math.max(.5, px * .7);
    for (final x in const [-1.6, 1.2]) {
      c.drawLine(_sp(size, x, 0, .7), _sp(size, x, 0, 76), grout);
    }
    for (var z = 1.0; z < 76; z += .62) {
      c.drawLine(_sp(size, -2.2, 0, z), _sp(size, -.95, 0, z), grout);
      c.drawLine(_sp(size, .8, 0, z), _sp(size, 1.6, 0, z), grout);
    }
    // ظل خفيف لاصق بالجدار
    for (final (x1, x2, a) in const [
      (-2.2, -2.0, .16),
      (-2.0, -1.8, .09),
      (-1.8, -1.6, .04),
    ]) {
      c.drawPath(
        _flatQuad(size, 0, x1, x2, .7, 62),
        Paint()..color = const Color(0xFF52607A).withValues(alpha: a),
      );
    }
    // السجادة الحجرية بالنص: أزرق وذهبي وكريمي
    const rx1 = -.85, rx2 = .7;
    final blue = const Color(0xFF24588C);
    final cream = const Color(0xFFF3ECDF);
    c.drawPath(_flatQuad(size, 0, rx1, rx2, .7, 76), Paint()..color = blue);
    for (final (a, b) in const [(-.95, -.85), (.7, .8)]) {
      c.drawPath(_flatQuad(size, 0, a, b, .7, 76), Paint()..color = _gold);
    }
    final tile = (rx2 - rx1) / 3;
    const dz = .55;
    for (var z = .7; z < 76; z += dz) {
      final rowPx = _sp(size, 0, 0, z).dy - _sp(size, 0, 0, z + dz).dy;
      if (rowPx < 1.2) break;
      for (var i = 0; i < 3; i++) {
        final x1 = rx1 + tile * i, x2 = x1 + tile;
        final xm = (x1 + x2) / 2, zm = z + dz / 2;
        final d = _poly([
          _sp(size, xm, 0, z),
          _sp(size, x2, 0, zm),
          _sp(size, xm, 0, z + dz),
          _sp(size, x1, 0, zm),
        ]);
        c.drawPath(d, Paint()..color = cream);
        if (rowPx < 4) continue;
        c.drawPath(
          d,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(.5, .02 * _sl(size, zm))
            ..color = _gold,
        );
        c.drawPath(
          _poly([
            _sp(size, xm, 0, zm - dz * .25),
            _sp(size, xm + tile * .25, 0, zm),
            _sp(size, xm, 0, zm + dz * .25),
            _sp(size, xm - tile * .25, 0, zm),
          ]),
          Paint()..color = blue,
        );
        final dot = _sp(size, xm, 0, zm);
        c.drawOval(
          Rect.fromCenter(
            center: dot,
            width: .09 * _sl(size, zm),
            height: rowPx * .14,
          ),
          Paint()..color = _gold,
        );
      }
    }

    // حافة الممشى جهة البحر، ويّا أعمدة إنارة ذهبية نحيفة
    c.drawPath(
      _wallQuad(size, 1.6, 0, .28, .7, 76),
      Paint()..color = Color.lerp(scene.wall, scene.wallShade, .4)!,
    );
    c.drawPath(
      _flatQuad(size, .28, 1.6, 1.85, .7, 76),
      Paint()..color = scene.wall,
    );
    c.drawLine(
      _sp(size, 1.6, .28, .7),
      _sp(size, 1.6, .28, 76),
      Paint()
        ..color = _gold
        ..strokeWidth = px,
    );
    for (var z = 67.0; z >= 9; z -= 9) {
      final k = _sl(size, z);
      final base = _sp(size, 1.72, .28, z), top = _sp(size, 1.72, 2.5, z);
      c.drawLine(
        base,
        top,
        Paint()
          ..color = const Color(0xFFB8924F)
          ..strokeWidth = math.max(.5, .07 * k),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: top.translate(0, -.14 * k),
            width: .2 * k,
            height: .32 * k,
          ),
          Radius.circular(.05 * k),
        ),
        Paint()..color = _gold,
      );
      _bloom(c, top.translate(0, -.14 * k), .5 * k, scene.glow, .35);
    }

    // الرواق: جدار أبيض بأقواس مدبّبة وأعمدة بتيجان ذهبية
    const wx = -2.2, deep = -2.65, spring = 2.6, zEnd = 61.2;
    final wallP = _wallQuad(size, wx, 0, 5.6, .7, zEnd);
    final wb = wallP.getBounds();
    c.drawPath(
      wallP,
      Paint()
        ..shader = LinearGradient(
          colors: [scene.wall, Color.lerp(scene.wall, scene.skyBottom, .45)!],
        ).createShader(wb),
    );
    // وجه نهاية الرواق
    c.drawPath(
      _poly([
        _sp(size, wx, 0, zEnd),
        _sp(size, wx, 6, zEnd),
        _sp(size, -2.75, 6, zEnd),
        _sp(size, -2.75, 0, zEnd),
      ]),
      Paint()..color = Color.lerp(scene.wall, scene.wallShade, .3)!,
    );
    final reveal = Color.lerp(scene.wall, const Color(0xFFFFF4DE), .5)!;
    for (var p = 58.0; p >= 1; p -= 3) {
      final z1 = p + .17, z2 = p + 3 - .17;
      final outer = _poly(_archPts(size, wx, z1, z2, spring));
      final inner = _poly(_archPts(size, deep, z1, z2, spring));
      c.drawPath(outer, Paint()..color = reveal);
      c.save();
      c.clipPath(outer);
      final ib = inner.getBounds();
      c.drawPath(
        inner,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(scene.wallShade, const Color(0xFF34465E), .35)!,
              scene.wallShade,
              Color.lerp(scene.wallShade, scene.wall, .4)!,
            ],
            stops: const [0, .6, 1],
          ).createShader(ib),
      );
      c.restore();
      final zm = (z1 + z2) / 2;
      final k = _sl(size, zm);
      // حافة ذهبية رفيعة على القوس
      final ap = _archPts(size, wx, z1, z2, spring);
      c.drawPath(
        Path()..addPolygon(ap.sublist(1, ap.length - 1), false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(.5, .05 * k)
          ..color = _gold,
      );
    }
    // أعمدة بتيجان وقواعد ذهبية، ونجمة بين كل قوسين
    for (var p = 61.0; p >= 1; p -= 3) {
      final k = _sl(size, p);
      if (k * .26 < .6) continue;
      final shaft = _wallQuad(size, -2.12, .2, 2.45, p - .13, p + .13);
      c.drawPath(
        shaft,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(scene.wall, scene.wallShade, .5)!,
              scene.wall,
              Colors.white,
              Color.lerp(scene.wall, scene.wallShade, .25)!,
            ],
            stops: const [0, .45, .7, 1],
          ).createShader(shaft.getBounds()),
      );
      final goldShine = Paint()
        ..shader =
            const LinearGradient(
              colors: [Color(0xFFB8914E), Color(0xFFF3D693), Color(0xFFC79D57)],
            ).createShader(
              _wallQuad(size, -2.1, 0, 2.8, p - .22, p + .22).getBounds(),
            );
      c.drawPath(_wallQuad(size, -2.1, 0, .2, p - .2, p + .2), goldShine);
      c.drawPath(
        _wallQuad(size, -2.1, 2.45, 2.75, p - .22, p + .22),
        goldShine,
      );
      c.drawPath(
        _wallQuad(size, -2.1, 2.75, 2.82, p - .25, p + .25),
        Paint()..color = scene.wall,
      );
      _wallStar(c, size, wx, 4.1, p, .26);
    }
    // إفريز ذهبي وشرفات فوك الجدار
    c.drawPath(
      _wallQuad(size, wx, 5.0, 5.15, .7, zEnd),
      Paint()..color = _gold,
    );
    c.drawPath(
      _wallQuad(size, wx, 5.42, 5.47, .7, zEnd),
      Paint()..color = _gold.withValues(alpha: .8),
    );
    for (var z = 60.4; z >= .9; z -= .8) {
      if (.4 * _sl(size, z) < .6) continue;
      c.drawPath(
        _poly([
          _sp(size, wx, 5.6, z),
          _sp(size, wx, 5.95, z),
          _sp(size, wx, 6.1, z + .225),
          _sp(size, wx, 5.95, z + .45),
          _sp(size, wx, 5.6, z + .45),
        ]),
        Paint()..color = scene.wall,
      );
    }
  }

  /// الجامع البعيد بآخر الممشى (كله على نفس البُعد z)
  void _farMosque(Canvas c, Size size, double z) {
    final k = _sl(size, z);
    double sx(double x) => _sp(size, x, 0, z).dx;
    double sy(double y) => _sp(size, 0, y, z).dy;
    final white = scene.wall;
    final shade = Color.lerp(scene.wall, scene.wallShade, .55)!;
    Paint vgrad(Rect r) => Paint()
      ..shader = LinearGradient(
        colors: [shade, white, white],
        stops: const [0, .35, 1],
      ).createShader(r);
    // منارتين
    for (final mx in const [-7.6, 4.6]) {
      final r = Rect.fromLTRB(sx(mx - .45), sy(15), sx(mx + .45), sy(0));
      c.drawRect(r, vgrad(r));
      final bal = Rect.fromLTRB(sx(mx - .7), sy(11.2), sx(mx + .7), sy(10.7));
      c.drawRect(bal, Paint()..color = _gold);
      c.drawPath(
        Path()
          ..moveTo(sx(mx - .45), sy(15))
          ..lineTo(sx(mx), sy(17.2))
          ..lineTo(sx(mx + .45), sy(15))
          ..close(),
        Paint()..color = _gold,
      );
    }
    // البناية
    final body = Rect.fromLTRB(sx(-6), sy(5), sx(3), sy(0));
    c.drawRect(body, vgrad(body));
    c.drawRect(
      Rect.fromLTRB(body.left, sy(5), body.right, sy(4.6)),
      Paint()..color = _gold,
    );
    for (var i = 0; i < 5; i++) {
      final x = -5 + i * 1.8;
      final r = Rect.fromLTRB(sx(x), sy(3.6), sx(x + .9), sy(.6));
      c.drawPath(arch(r), Paint()..color = const Color(0xFF6E87A6));
    }
    // الرقبة والقبّة
    final drum = Rect.fromLTRB(sx(-3.2), sy(5.9), sx(.2), sy(5));
    c.drawRect(drum, vgrad(drum));
    final cx = sx(-1.5), base = sy(5.9);
    final dr = 2.4 * k, dh = 3.2 * k;
    final dome = Path()
      ..moveTo(cx - dr, base)
      ..cubicTo(
        cx - dr * 1.08,
        base - dh * .7,
        cx - dr * .3,
        base - dh * .86,
        cx,
        base - dh,
      )
      ..cubicTo(
        cx + dr * .3,
        base - dh * .86,
        cx + dr * 1.08,
        base - dh * .7,
        cx + dr,
        base,
      )
      ..close();
    c.drawPath(dome, vgrad(dome.getBounds()));
    c.drawLine(
      Offset(cx, base - dh),
      Offset(cx, base - dh - .9 * k),
      Paint()
        ..color = _gold
        ..strokeWidth = math.max(.6, .18 * k),
    );
  }

  // ---------- المشاهد الجديدة: أقرب للواقع (ضوء وظل وضباب وانعكاس) ----------

  static const _gold = Color(0xFFE2B866);

  bool get _night => scene.stars;

  /// توهج ناعم يضيف ضوء فوك اللي تحته (مثل ضوء الكاميرا)
  void _bloom(Canvas c, Offset at, double radius, Color color, double a) {
    c.drawCircle(
      at,
      radius,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: a),
            color.withValues(alpha: a * .3),
            color.withValues(alpha: 0),
          ],
          stops: const [0, .3, 1],
        ).createShader(Rect.fromCircle(center: at, radius: radius)),
    );
  }

  /// لمسة أخيرة: تغميق خفيف للأطراف وحبيبات ناعمة حتى تبين مثل صورة
  void _finish(Canvas c, Size size) {
    final r = Offset.zero & size;
    c.drawRect(
      r,
      Paint()
        ..shader = RadialGradient(
          radius: .9,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: .3),
          ],
          stops: const [.5, 1],
        ).createShader(r),
    );
    final rnd = math.Random(scene.id.hashCode ^ 99);
    final n = (size.width * size.height / 60).clamp(300, 12000).toInt();
    final a = <Offset>[], b = <Offset>[];
    for (var i = 0; i < n; i++) {
      (i.isEven ? a : b).add(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
      );
    }
    c.drawPoints(
      ui.PointMode.points,
      a,
      Paint()
        ..color = Colors.white.withValues(alpha: .05)
        ..strokeWidth = 1,
    );
    c.drawPoints(
      ui.PointMode.points,
      b,
      Paint()
        ..color = Colors.black.withValues(alpha: .07)
        ..strokeWidth = 1,
    );
  }

  /// غيمة من عدة طبقات: جسمها أغمق وحافتها اللي جهة الشمس مضوية
  void _cloud(Canvas c, Offset at, double width, math.Random rnd, Offset sun) {
    final body = Color.lerp(scene.skyTop, scene.skyMid ?? scene.skyBottom, .6)!;
    final lit = Color.lerp(scene.glow, Colors.white, .25)!;
    final toSun = (sun - at);
    final dir = toSun / math.max(1, toSun.distance);
    for (var k = 0; k < 6; k++) {
      final o = at.translate(
        (rnd.nextDouble() - .5) * width * .8,
        (rnd.nextDouble() - .5) * width * .08,
      );
      final cw = width * (.35 + rnd.nextDouble() * .4);
      final r = Rect.fromCenter(center: o, width: cw, height: cw * .22);
      c.drawOval(
        r,
        Paint()
          ..color = body.withValues(alpha: .42)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * .07),
      );
      c.drawOval(
        r.shift(dir * cw * .05).deflate(cw * .03),
        Paint()
          ..blendMode = BlendMode.screen
          ..color = lit.withValues(alpha: .5)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, cw * .05),
      );
    }
  }

  /// شمس قريبة من الأفق: قرص وتوهج كبير وأشعة خفيفة وغيوم مضوية
  void _sunAndClouds(Canvas c, Size size, Offset sun) {
    final w = size.width, h = size.height;
    final warm = const Color(0xFFFFC98A);
    _bloom(c, sun, w * 1.1, warm, .55);
    _bloom(c, sun, w * .32, const Color(0xFFFFE7BF), .8);
    // أشعة
    c.save();
    c.translate(sun.dx, sun.dy);
    for (var i = 0; i < 9; i++) {
      c.rotate(math.pi * 2 / 9);
      final ray = Path()
        ..moveTo(0, 0)
        ..lineTo(w * 1.2, -w * .045)
        ..lineTo(w * 1.2, w * .045)
        ..close();
      c.drawPath(
        ray,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: .12),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: w * 1.2))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .02),
      );
    }
    c.restore();
    c.drawCircle(sun, w * .055, Paint()..color = const Color(0xFFFFF4DC));
    final rnd = math.Random(scene.id.hashCode ^ 7);
    for (var i = 0; i < 6; i++) {
      _cloud(
        c,
        Offset(w * rnd.nextDouble(), h * (.07 + rnd.nextDouble() * .32)),
        w * (.45 + rnd.nextDouble() * .4),
        rnd,
        sun,
      );
    }
    // ضباب الأفق
    final haze = Rect.fromLTRB(0, h * .45, w, h * .72);
    c.drawRect(
      haze,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            scene.skyBottom.withValues(alpha: 0),
            Color.lerp(
              scene.skyBottom,
              Colors.white,
              .3,
            )!.withValues(alpha: .45),
            scene.skyBottom.withValues(alpha: 0),
          ],
        ).createShader(haze),
    );
  }

  /// سما الليل: نجوم كثيرة بأحجام، مجرّة خفيفة، وهلال بضوء الأرض وهالة
  void _nightSky(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final rnd = math.Random(scene.id.hashCode);
    // درب التبانة
    c.save();
    c.translate(w * .45, h * .22);
    c.rotate(-.5);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 1.6, height: h * .12),
      Paint()
        ..color = const Color(0xFFBFC9E8).withValues(alpha: .08)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .05),
    );
    c.restore();
    for (var i = 0; i < 220; i++) {
      final o = Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .62);
      final fade = 1 - o.dy / (h * .62);
      final big = rnd.nextDouble() < .06;
      final r = big ? 1.1 + rnd.nextDouble() : .35 + rnd.nextDouble() * .6;
      final col = Color.lerp(
        Colors.white,
        rnd.nextBool() ? const Color(0xFFBFD3FF) : const Color(0xFFFFE6C2),
        rnd.nextDouble() * .6,
      )!;
      c.drawCircle(
        o,
        r,
        Paint()
          ..color = col.withValues(
            alpha: (.35 + rnd.nextDouble() * .65) * fade,
          ),
      );
      if (big) _bloom(c, o, r * 6, col, .35 * fade);
    }
    // الهلال
    final m = Offset(w * .78, h * .12);
    final r = w * .075;
    _bloom(c, m, r * 7, const Color(0xFFDDE6FF), .28);
    _bloom(c, m, r * 2.4, const Color(0xFFFFF3D6), .35);
    // ضوء الأرض على باقي القرص
    c.drawCircle(
      m,
      r,
      Paint()..color = const Color(0xFF8E9BB8).withValues(alpha: .22),
    );
    c.saveLayer(Rect.fromCircle(center: m, radius: r * 1.2), Paint());
    c.drawCircle(
      m,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.2),
          colors: const [Color(0xFFFFFBEF), Color(0xFFF1E2BE)],
        ).createShader(Rect.fromCircle(center: m, radius: r)),
    );
    // بقع خفيفة على سطح القمر
    for (final s in const [
      [-.45, .15, .22],
      [-.6, -.35, .14],
      [-.2, .55, .12],
    ]) {
      c.drawCircle(
        m.translate(s[0] * r, s[1] * r),
        s[2] * r,
        Paint()
          ..color = const Color(0xFFCDBE9C).withValues(alpha: .55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .06),
      );
    }
    c.drawCircle(
      m.translate(r * .42, -r * .12),
      r * .9,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Colors.black
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .04),
    );
    c.restore();
  }

  /// قبّة بصلية من قاعدة عرضها [width]
  Path _onion(double cx, double base, double width, double height) {
    final l = cx - width / 2, r = cx + width / 2;
    return Path()
      ..moveTo(l, base)
      ..cubicTo(
        l - width * .06,
        base - height * .55,
        cx - width * .16,
        base - height * .78,
        cx,
        base - height,
      )
      ..cubicTo(
        cx + width * .16,
        base - height * .78,
        r + width * .06,
        base - height * .55,
        r,
        base,
      )
      ..close();
  }

  /// قبّة مجسّمة: ضوء من جهة وظل من الثانية وحافة مضوية وأضلاع خفيفة
  void _domeAt(Canvas c, double cx, double base, double width, double height) {
    final dc = scene.domeColor ?? scene.wall;
    final path = _onion(cx, base, width, height);
    final rect = Rect.fromLTRB(
      cx - width * .56,
      base - height,
      cx + width * .56,
      base,
    );
    final shade = Color.lerp(dc, const Color(0xFF2A2230), _night ? .55 : .38)!;
    c.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: _night ? const Alignment(0, .9) : const Alignment(-.45, -.35),
          radius: 1.05,
          colors: [Color.lerp(dc, Colors.white, .55)!, dc, shade],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );
    c.save();
    c.clipPath(path);
    // أضلاع
    final rib = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.6, width * .008)
      ..color = shade.withValues(alpha: .25);
    for (final f in const [-.6, -.3, 0.0, .3, .6]) {
      c.drawPath(
        Path()
          ..moveTo(cx + f * width * .5, base)
          ..quadraticBezierTo(
            cx + f * width * .62,
            base - height * .55,
            cx,
            base - height,
          ),
        rib,
      );
    }
    // ضوء من تحت (الكشافات) وحافة مضوية
    c.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            scene.glow.withValues(alpha: _night ? .55 : .3),
            scene.glow.withValues(alpha: 0),
          ],
          stops: const [0, .6],
        ).createShader(rect),
    );
    c.drawPath(
      path.shift(Offset(-width * .03, 0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * .04
        ..color = Color.lerp(
          scene.glow,
          Colors.white,
          .4,
        )!.withValues(alpha: .35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * .02),
    );
    c.restore();
    // ظل تحت القبّة على الطبلة
    c.drawRect(
      Rect.fromLTRB(
        cx - width * .5,
        base,
        cx + width * .5,
        base + height * .05,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, height * .02),
    );
    // هلال ذهبي فوك القبّة
    final top = base - height;
    final gold = Paint()
      ..color = _gold
      ..strokeWidth = math.max(1, width * .022);
    c.drawLine(
      Offset(cx, top + height * .02),
      Offset(cx, top - height * .2),
      gold,
    );
    c.drawCircle(Offset(cx, top - height * .04), width * .028, gold);
    c.drawCircle(Offset(cx, top - height * .11), width * .02, gold);
    _bloom(c, Offset(cx, top - height * .1), width * .12, _gold, .35);
  }

  /// جدار مجسّم: إضاءة دافية من تحت ويخفت لفوك
  Paint _litWall(Rect r) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: _night
          ? [
              Color.lerp(scene.wall, scene.wallShade, .6)!,
              Color.lerp(scene.wall, scene.glow, .25)!,
            ]
          : [
              Color.lerp(scene.wall, Colors.white, .15)!,
              Color.lerp(scene.wall, scene.wallShade, .45)!,
            ],
    ).createShader(r);

  /// منارة اسطوانية: ظل وضوء جانبي، شرفات مضوية، راس بصلي
  void _minaret(Canvas c, double x, double top, double ground, double mw) {
    final body = Rect.fromLTRB(x - mw / 2, top, x + mw / 2, ground);
    final dc = scene.domeColor ?? scene.wall;
    c.drawRect(body, _litWall(body));
    c.drawRect(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: .25),
            Colors.white.withValues(alpha: 0),
            Colors.black.withValues(alpha: .28),
          ],
          stops: const [0, .4, 1],
        ).createShader(body),
    );
    for (final f in const [.2, .46]) {
      final y = top + (ground - top) * f;
      final band = Rect.fromLTRB(x - mw * .85, y, x + mw * .85, y + mw * .38);
      c.drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(scene.wall, Colors.white, .2)!,
              Color.lerp(scene.wallShade, Colors.black, .3)!,
            ],
          ).createShader(band),
      );
      c.drawRect(
        Rect.fromLTRB(
          band.left,
          band.bottom,
          band.right,
          band.bottom + mw * .2,
        ),
        Paint()..color = Colors.black.withValues(alpha: .2),
      );
      final lamp = Rect.fromLTRB(
        x - mw * .6,
        band.top - mw * .28,
        x + mw * .6,
        band.top,
      );
      c.drawRect(
        lamp,
        Paint()..color = Color.lerp(scene.glow, Colors.white, .45)!,
      );
      _bloom(
        c,
        lamp.center,
        mw * (_night ? 2.4 : 1.4),
        scene.glow,
        _night ? .7 : .4,
      );
    }
    final cap = _onion(x, top, mw * 1.05, mw * 1.7);
    final capR = Rect.fromLTRB(x - mw * .6, top - mw * 1.7, x + mw * .6, top);
    c.drawPath(
      cap,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(dc, Colors.white, .4)!,
            Color.lerp(dc, const Color(0xFF2A2230), .45)!,
          ],
        ).createShader(capR),
    );
    c.drawLine(
      Offset(x, top - mw * 1.65),
      Offset(x, top - mw * 2.4),
      Paint()
        ..color = _gold
        ..strokeWidth = math.max(1, mw * .12),
    );
  }

  /// مدينة بعيدة بالضباب تعطي عمق
  void _farCity(Canvas c, Size size, double ground) {
    final w = size.width, h = size.height;
    final rnd = math.Random(scene.id.hashCode ^ 3);
    final col = Color.lerp(
      scene.skyBottom,
      scene.wallShade,
      _night ? .55 : .35,
    )!;
    final p = Path()..moveTo(0, ground);
    var x = 0.0;
    while (x < w) {
      final bw = w * (.03 + rnd.nextDouble() * .06);
      final bh = h * (.02 + rnd.nextDouble() * .07);
      p
        ..lineTo(x, ground - bh)
        ..lineTo(x + bw, ground - bh);
      x += bw;
    }
    p
      ..lineTo(w, ground)
      ..close();
    c.drawPath(p, Paint()..color = col.withValues(alpha: .75));
    if (_night) {
      final win = Paint()..color = scene.glow.withValues(alpha: .7);
      for (var i = 0; i < 40; i++) {
        c.drawRect(
          Rect.fromLTWH(
            rnd.nextDouble() * w,
            ground - rnd.nextDouble() * h * .06,
            1.2,
            1.2,
          ),
          win,
        );
      }
    }
    // نخلتين
    for (final px in [w * .04, w * .97]) {
      final base = Offset(px, ground);
      final top = base.translate(w * .01, -h * .14);
      c.drawLine(
        base,
        top,
        Paint()
          ..color = Color.lerp(col, Colors.black, .35)!
          ..strokeWidth = w * .008,
      );
      for (var k = 0; k < 7; k++) {
        final ang = -math.pi / 2 + (k - 3) * .42;
        final tip = top.translate(
          math.cos(ang) * w * .06,
          math.sin(ang) * w * .03 + w * .02,
        );
        c.drawPath(
          Path()
            ..moveTo(top.dx, top.dy)
            ..quadraticBezierTo(
              (top.dx + tip.dx) / 2,
              top.dy - w * .02,
              tip.dx,
              tip.dy,
            ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * .012
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(col, Colors.black, .35)!,
        );
      }
    }
  }

  /// طبقة ضباب بلون السما تبعّد اللي وراها
  void _haze(Canvas c, Rect r, double a) {
    c.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            scene.skyBottom.withValues(alpha: 0),
            scene.skyBottom.withValues(alpha: a),
          ],
        ).createShader(r),
    );
  }

  /// جامع كبير: قبّة وقباب ومنارات، أروقة مضوية (بدون الأرض)
  void _grandBuilding(Canvas c, Size size, double ground) {
    final w = size.width, h = size.height;
    // منارات خلفية بالضباب
    _minaret(c, w * .22, h * .34, ground, w * .033);
    _minaret(c, w * .78, h * .34, ground, w * .033);
    _haze(c, Rect.fromLTRB(0, h * .3, w, ground), _night ? .25 : .35);
    // منارات قدّام
    _minaret(c, w * .07, h * .2, ground, w * .047);
    _minaret(c, w * .93, h * .2, ground, w * .047);
    // الجسم
    final body = Rect.fromLTRB(w * .12, h * .62, w * .88, ground);
    c.drawRect(body, _litWall(body));
    // الطبلة
    final drum = Rect.fromLTRB(w * .32, h * .545, w * .68, h * .62);
    c.drawRect(drum, _litWall(drum));
    c.drawRect(
      drum,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: .18),
            Colors.white.withValues(alpha: 0),
            Colors.black.withValues(alpha: .22),
          ],
        ).createShader(drum),
    );
    for (var i = 0; i < 7; i++) {
      final x = drum.left + drum.width * (i + .5) / 7;
      final r = Rect.fromCenter(
        center: Offset(x, drum.center.dy + drum.height * .05),
        width: drum.width * .055,
        height: drum.height * .6,
      );
      c.drawPath(
        arch(r, point: .8),
        Paint()..color = Color.lerp(scene.glow, Colors.white, .35)!,
      );
      _bloom(c, r.center, r.width * 2.2, scene.glow, _night ? .55 : .3);
    }
    _domeAt(c, w / 2, h * .548, w * .42, h * .215);
    _domeAt(c, w * .245, h * .622, w * .17, h * .085);
    _domeAt(c, w * .755, h * .622, w * .17, h * .085);
    // كورنيش ذهبي مع ظله
    final band = Rect.fromLTRB(
      body.left - w * .01,
      body.top,
      body.right + w * .01,
      body.top + h * .014,
    );
    c.drawRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3D99A), Color(0xFFB98D45)],
        ).createShader(band),
    );
    c.drawRect(
      Rect.fromLTRB(body.left, band.bottom, body.right, band.bottom + h * .012),
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: .22),
                Colors.black.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromLTRB(
                body.left,
                band.bottom,
                body.right,
                band.bottom + h * .012,
              ),
            ),
    );
    // أروقة مضوية
    const n = 7;
    for (var i = 0; i < n; i++) {
      final x = body.left + body.width * (i + .5) / n;
      final big = i == n ~/ 2;
      final aw = body.width / n * (big ? .72 : .56);
      final r = Rect.fromLTRB(
        x - aw / 2,
        body.top + body.height * (big ? .17 : .3),
        x + aw / 2,
        ground,
      );
      final a = arch(r, point: .62);
      // عمق: حافة القوس أغمق
      c.drawPath(
        arch(r.inflate(aw * .07), point: .62),
        Paint()..color = Color.lerp(scene.wallShade, Colors.black, .15)!,
      );
      if (big) {
        _lattice(c, a, r, cell: math.max(5, w / 62));
      } else {
        c.drawPath(
          a,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, .5),
              radius: .9,
              colors: [
                Color.lerp(scene.glow, Colors.white, .55)!,
                scene.glow,
                Color.lerp(scene.glow, const Color(0xFF7A4A22), .45)!,
              ],
              stops: const [0, .45, 1],
            ).createShader(r),
        );
        // فانوس معلّق
        final l = Offset(x, r.top + r.height * .42);
        c.drawCircle(l, aw * .09, Paint()..color = const Color(0xFFFFF4D8));
      }
      _bloom(
        c,
        r.center.translate(0, r.height * .1),
        aw * 1.25,
        scene.glow,
        _night ? .55 : .3,
      );
    }
    // ضوء على الأرض قدّام الأبواب
    _bloom(c, Offset(w / 2, ground), w * .5, scene.glow, _night ? .45 : .25);
  }

  /// أرض رخام لمّاعة: انعكاس الجامع عليها وخطوط بلاط بالمنظور
  void _marble(Canvas c, Size size, double ground, void Function() reflect) {
    final w = size.width, h = size.height;
    final fr = Rect.fromLTRB(0, ground, w, h);
    final top = Color.lerp(scene.wallShade, Colors.black, _night ? .45 : .2)!;
    final bottom = Color.lerp(scene.wallShade, Colors.black, _night ? .7 : .5)!;
    c.drawRect(
      fr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(fr),
    );
    c.save();
    c.clipRect(fr);
    c.saveLayer(
      fr,
      Paint()
        ..color = Colors.white.withValues(alpha: _night ? .4 : .32)
        ..imageFilter = ui.ImageFilter.blur(sigmaX: w * .004, sigmaY: w * .012),
    );
    c.translate(0, ground * 2);
    c.scale(1, -1);
    reflect();
    c.restore();
    // يخفت الانعكاس كل ما نبعد
    c.drawRect(
      fr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bottom.withValues(alpha: 0), bottom.withValues(alpha: .9)],
        ).createShader(fr),
    );
    final tile = Paint()
      ..color = Colors.white.withValues(alpha: .07)
      ..strokeWidth = .7;
    for (var x = -w; x < w * 2; x += w / 8) {
      c.drawLine(Offset(w / 2 + (x - w / 2) * .45, ground), Offset(x, h), tile);
    }
    var y = ground + h * .012;
    var g = h * .012;
    while (y < h) {
      c.drawLine(Offset(0, y), Offset(w, y), tile);
      g *= 1.45;
      y += g;
    }
    // لمعة
    c.drawRect(
      Rect.fromLTRB(0, ground, w, ground + h * .006),
      Paint()..color = Colors.white.withValues(alpha: .12),
    );
    c.restore();
  }

  void _grand(Canvas c, Size size, double ground) {
    _farCity(c, size, ground);
    _grandBuilding(c, size, ground);
    _marble(c, size, ground, () => _grandBuilding(c, size, ground));
  }

  /// داخل الجامع: أعمدة، ثريا، شبابيك يدخل منها ضوء، محراب، سجاد بالمنظور
  void _interior(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final carpet = scene.carpet ?? const Color(0xFF8E2433);
    final floorTop = h * .74;
    final vp = Offset(w / 2, h * .48);
    // الجدار مع ظل بالزوايا
    final wall = Rect.fromLTRB(0, 0, w, floorTop);
    c.drawRect(
      wall,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(scene.wallShade, Colors.black, .1)!,
            scene.wall,
            Color.lerp(scene.wall, scene.wallShade, .3)!,
          ],
          stops: const [0, .45, 1],
        ).createShader(wall),
    );
    // حلقة القبّة
    final ring = Rect.fromCenter(
      center: Offset(w / 2, -h * .04),
      width: w * 1.15,
      height: h * .34,
    );
    c.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * .04
        ..shader = LinearGradient(
          colors: [
            Color.lerp(carpet, Colors.black, .35)!,
            carpet,
            Color.lerp(carpet, Colors.black, .35)!,
          ],
        ).createShader(ring),
    );
    c.drawOval(
      ring.deflate(h * .032),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _gold,
    );
    for (var i = 0; i < 28; i++) {
      final t = math.pi * (i + .5) / 28;
      c.drawCircle(
        Offset(
          ring.center.dx + math.cos(t) * ring.width / 2,
          ring.center.dy + math.sin(t) * ring.height / 2,
        ),
        h * .0045,
        Paint()..color = const Color(0xFFF6E7C3),
      );
    }
    // الشبابيك والضوء الداخل منها
    for (final x in [w * .2, w * .32, w * .68, w * .8]) {
      final r = Rect.fromCenter(
        center: Offset(x, h * .4),
        width: w * .065,
        height: h * .3,
      );
      final shaft = Path()
        ..moveTo(r.left, r.top + r.height * .3)
        ..lineTo(r.right, r.top + r.height * .3)
        ..lineTo(x + (x - w / 2) * .25 + w * .09, floorTop + h * .1)
        ..lineTo(x + (x - w / 2) * .25 - w * .02, floorTop + h * .1)
        ..close();
      c.drawPath(
        shaft,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: .55),
              Colors.white.withValues(alpha: .06),
            ],
          ).createShader(shaft.getBounds())
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .012),
      );
      final a = arch(r, point: .5);
      c.drawPath(
        arch(r.inflate(w * .008), point: .5),
        Paint()..color = Color.lerp(scene.wallShade, Colors.black, .2)!,
      );
      c.drawPath(
        a,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color.lerp(scene.glow, Colors.white, .4)!],
          ).createShader(r),
      );
      // قضبان الشباك
      final bar = Paint()
        ..color = Color.lerp(
          scene.wallShade,
          Colors.black,
          .2,
        )!.withValues(alpha: .5)
        ..strokeWidth = .8;
      c.drawLine(Offset(x, r.top + r.height * .2), Offset(x, r.bottom), bar);
      c.drawLine(
        Offset(r.left, r.center.dy),
        Offset(r.right, r.center.dy),
        bar,
      );
      _bloom(c, r.center, w * .14, Colors.white, .55);
    }
    // المحراب بعمق
    final outer = Rect.fromLTRB(w * .38, h * .3, w * .62, floorTop);
    c.drawPath(
      arch(outer.inflate(w * .03), point: .55),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(carpet, Colors.white, .1)!,
            Color.lerp(carpet, Colors.black, .3)!,
          ],
        ).createShader(outer),
    );
    c.drawPath(
      arch(outer.inflate(w * .012), point: .55),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _gold,
    );
    final niche = arch(outer, point: .55);
    _lattice(c, niche, outer, cell: math.max(5, w / 60));
    // ظل داخلي يعطي عمق
    c.save();
    c.clipPath(niche);
    c.drawRect(
      outer,
      Paint()
        ..shader = RadialGradient(
          radius: .75,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: .35),
          ],
        ).createShader(outer),
    );
    c.restore();
    _bloom(c, Offset(w / 2, h * .55), w * .3, scene.glow, .45);
    // الأعمدة على الجانبين (قريبة من الكاميرا)
    for (final left in [true, false]) {
      final col = left
          ? Rect.fromLTRB(0, 0, w * .11, h)
          : Rect.fromLTRB(w * .89, 0, w, h);
      c.drawRect(
        col,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(scene.wallShade, Colors.black, .35)!,
              Color.lerp(scene.wall, Colors.white, .3)!,
              Color.lerp(scene.wallShade, Colors.black, .45)!,
            ],
            stops: const [0, .4, 1],
          ).createShader(col),
      );
      for (final y in [h * .16, h * .82]) {
        final cap = Rect.fromLTRB(col.left, y, col.right, y + h * .02);
        c.drawRect(
          cap,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF9C7434), Color(0xFFF3D99A), Color(0xFF8A6530)],
              stops: [0, .4, 1],
            ).createShader(cap),
        );
      }
    }
    // الثريا
    final chand = Offset(w / 2, h * .2);
    c.drawLine(
      Offset(w / 2, 0),
      chand,
      Paint()
        ..color = const Color(0xFF7A5A34)
        ..strokeWidth = 1,
    );
    final cr = Rect.fromCenter(center: chand, width: w * .34, height: h * .045);
    c.drawOval(
      cr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _gold,
    );
    for (var i = 0; i < 14; i++) {
      final t = math.pi * 2 * i / 14;
      final p = Offset(
        cr.center.dx + math.cos(t) * cr.width / 2,
        cr.center.dy + math.sin(t) * cr.height / 2,
      );
      c.drawCircle(p, w * .008, Paint()..color = const Color(0xFFFFF6DE));
      _bloom(c, p, w * .05, scene.glow, .5);
    }
    // السجاد بالمنظور
    final fl = Rect.fromLTRB(0, floorTop, w, h);
    c.drawRect(
      fl,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(carpet, Colors.black, .15)!,
            Color.lerp(carpet, Colors.white, .06)!,
            Color.lerp(carpet, Colors.black, .35)!,
          ],
          stops: const [0, .35, 1],
        ).createShader(fl),
    );
    double xAt(double xb, double y) =>
        vp.dx + (xb - vp.dx) * (y - vp.dy) / (h - vp.dy);
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .9
      ..color = _gold.withValues(alpha: .45);
    final rows = <double>[floorTop];
    var gap = h * .018;
    while (rows.last < h) {
      rows.add(rows.last + gap);
      gap *= 1.32;
    }
    for (var ri = 0; ri < rows.length - 1; ri++) {
      final y0 = rows[ri], y1 = rows[ri + 1];
      c.drawLine(Offset(0, y0), Offset(w, y0), gold);
      for (var xb = -w * 1.5; xb < w * 2.5; xb += w / 5) {
        final l0 = xAt(xb, y0), r0 = xAt(xb + w / 5, y0);
        final l1 = xAt(xb, y1), r1 = xAt(xb + w / 5, y1);
        final cell = Rect.fromLTRB(
          (l0 + l1) / 2 + (r0 - l0) * .18,
          y0 + (y1 - y0) * .12,
          (r0 + r1) / 2 - (r0 - l0) * .18,
          y1,
        );
        if (cell.right < 0 || cell.left > w) continue;
        c.drawPath(arch(cell, point: .65), gold);
      }
    }
    // بقع الضوء من الشبابيك على السجاد
    for (final x in [w * .18, w * .32, w * .68, w * .84]) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x + (x - w / 2) * .3, floorTop + h * .09),
          width: w * .16,
          height: h * .035,
        ),
        Paint()
          ..blendMode = BlendMode.screen
          ..color = Colors.white.withValues(alpha: .22)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .02),
      );
    }
    // ظل الأعمدة على الأرض والحافة
    c.drawRect(
      Rect.fromLTRB(0, floorTop - h * .004, w, floorTop + h * .01),
      Paint()
        ..color = Colors.black.withValues(alpha: .18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * .006),
    );
  }

  /// سجادة صلاة على عشب أخضر وقت الغروب، وجامع بعيد بالضباب
  void _meadow(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final horizon = h * .6;
    final rnd = math.Random(5);
    Path hills(double base, double amp, int seed) {
      final r = math.Random(seed);
      final p = Path()..moveTo(0, h);
      p.lineTo(0, base);
      var x = 0.0;
      while (x < w) {
        final step = w * (.18 + r.nextDouble() * .2);
        p.quadraticBezierTo(
          x + step / 2,
          base - amp * (.4 + r.nextDouble()),
          x + step,
          base,
        );
        x += step;
      }
      return p
        ..lineTo(w, h)
        ..close();
    }

    // تلال بعيدة بالضباب
    c.drawPath(
      hills(horizon - h * .02, h * .04, 1),
      Paint()..color = Color.lerp(scene.skyBottom, scene.wallShade, .3)!,
    );
    // جامع صغير بعيد
    final mc = Offset(w * .3, horizon - h * .035);
    final far = Paint()
      ..color = Color.lerp(scene.skyBottom, scene.wallShade, .5)!;
    c.drawPath(_onion(mc.dx, mc.dy, w * .09, h * .05), far);
    c.drawRect(
      Rect.fromLTRB(mc.dx - w * .07, mc.dy, mc.dx + w * .07, horizon),
      far,
    );
    for (final dx in [-w * .085, w * .085]) {
      c.drawRect(
        Rect.fromLTRB(
          mc.dx + dx - w * .006,
          mc.dy - h * .07,
          mc.dx + dx + w * .006,
          horizon,
        ),
        far,
      );
      c.drawPath(_onion(mc.dx + dx, mc.dy - h * .07, w * .014, h * .014), far);
    }
    _haze(c, Rect.fromLTRB(0, horizon - h * .15, w, horizon + h * .02), .35);
    // صف أشجار
    final trees = Path()..moveTo(0, horizon + h * .01);
    var x = 0.0;
    while (x < w) {
      final tw = w * (.04 + rnd.nextDouble() * .06);
      trees.quadraticBezierTo(
        x + tw / 2,
        horizon - h * (.015 + rnd.nextDouble() * .035),
        x + tw,
        horizon + h * .01,
      );
      x += tw;
    }
    trees
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    c.drawPath(
      trees,
      Paint()..color = Color.lerp(scene.wallShade, scene.skyBottom, .25)!,
    );
    // العشب: أغمق قدّام، ومضوي من ورا (الشمس وراه)
    final grass = Rect.fromLTRB(0, horizon + h * .008, w, h);
    c.drawRect(
      grass,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(scene.wall, scene.glow, .35)!,
            scene.wall,
            Color.lerp(scene.wall, scene.wallShade, .75)!,
          ],
          stops: const [0, .35, 1],
        ).createShader(grass),
    );
    _bloom(c, Offset(w * .68, horizon), w * .7, scene.glow, .35);
    // أعشاب بأطراف مضوية
    final tip = Color.lerp(scene.glow, Colors.white, .2)!;
    for (var i = 0; i < 900; i++) {
      final by =
          horizon + h * .01 + math.pow(rnd.nextDouble(), .7) * (h - horizon);
      final bx = rnd.nextDouble() * w;
      final d = (by - horizon) / (h - horizon);
      final len = 1.5 + d * h * .03;
      final lean = (rnd.nextDouble() - .5) * len * .5;
      c.drawLine(
        Offset(bx, by),
        Offset(bx + lean, by - len),
        Paint()
          ..strokeWidth = .5 + d * 1.1
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Color.lerp(
                scene.wallShade,
                Colors.black,
                .2,
              )!.withValues(alpha: .6),
              tip.withValues(alpha: .55 * (1 - d * .5)),
            ],
          ).createShader(Rect.fromLTRB(bx - 2, by - len, bx + 2, by)),
      );
    }
    // السجادة بالمنظور
    final carpet = scene.carpet ?? const Color(0xFFB0303A);
    final far0 = h * .72, near = h * .96;
    Path quad(double inset) {
      final fl = w * .37 + inset, fr = w * .63 - inset;
      final nl = w * .17 + inset * 1.7, nr = w * .83 - inset * 1.7;
      return Path()
        ..moveTo(fl, far0 + inset * .6)
        ..lineTo(fr, far0 + inset * .6)
        ..lineTo(nr, near - inset)
        ..lineTo(nl, near - inset)
        ..close();
    }

    // ظل طويل جهة الكاميرا
    c.drawPath(
      quad(0).shift(Offset(0, h * .018)),
      Paint()
        ..color = Colors.black.withValues(alpha: .35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .02),
    );
    final rugR = Rect.fromLTRB(w * .17, far0, w * .83, near);
    c.drawPath(
      quad(0),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(carpet, scene.glow, .35)!,
            carpet,
            Color.lerp(carpet, Colors.black, .3)!,
          ],
        ).createShader(rugR),
    );
    c.drawPath(
      quad(w * .022),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * .012
        ..color = _gold,
    );
    c.drawPath(
      quad(w * .036),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = _gold.withValues(alpha: .7),
    );
    final mr = Rect.fromLTRB(
      w * .44,
      far0 + h * .015,
      w * .56,
      far0 + h * .095,
    );
    c.drawPath(
      arch(mr, point: .55),
      Paint()..color = Color.lerp(carpet, Colors.black, .3)!,
    );
    c.drawPath(
      arch(mr, point: .55),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _gold,
    );
    final diamond = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _gold.withValues(alpha: .85);
    for (final f in const [.48, .66, .84]) {
      final cy = far0 + (near - far0) * f;
      final dw = w * (.04 + f * .07);
      c.drawPath(
        Path()
          ..moveTo(w / 2, cy - dw * .45)
          ..lineTo(w / 2 + dw, cy)
          ..lineTo(w / 2, cy + dw * .45)
          ..lineTo(w / 2 - dw, cy)
          ..close(),
        diamond,
      );
    }
    // نسيج السجادة
    c.save();
    c.clipPath(quad(0));
    final weave = Paint()
      ..color = Colors.black.withValues(alpha: .06)
      ..strokeWidth = .6;
    for (var y = far0; y < near; y += 2.2) {
      c.drawLine(Offset(0, y), Offset(w, y), weave);
    }
    c.restore();
    final fringe = Paint()
      ..color = const Color(0xFFF3E6CC)
      ..strokeWidth = 1;
    for (var i = 0; i <= 34; i++) {
      final fx = w * .17 + w * .66 * i / 34;
      c.drawLine(Offset(fx, near), Offset(fx, near + h * .014), fringe);
    }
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
