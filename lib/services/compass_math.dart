import 'dart:math' as math;

import 'package:geomag/geomag.dart';

/// حسابات البوصلة والقبلة، كلها بدون إنترنت.
///
/// - الانحراف المغناطيسي: الفرق بين الشمال المغناطيسي (اللي يقراه حساس
///   الموبايل) والشمال الحقيقي (اللي تنحسب منه القبلة). ينحسب من نموذج
///   المجال المغناطيسي العالمي WMM-2025.
/// - شدة المجال المتوقعة: نقارن بيها قراءة الحساس، فإذا طلعت بعيدة يعني
///   أكو حديد أو سماعات أو مغناطيس قريب يخربط البوصلة.
/// - مكان الشمس: للمعايرة الاختيارية بالشمس.
class CompassMath {
  CompassMath._();

  static double norm360(double d) {
    final v = d % 360;
    return v < 0 ? v + 360 : v;
  }

  /// أقصر فرق بين اتجاهين، من -١٨٠ لحد +١٨٠.
  static double diff180(double a, double b) {
    var d = (a - b) % 360;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    return d;
  }

  static GeoMagResult? _mag(double lat, double lng, DateTime when) {
    try {
      return GeoMag().calculate(lat, lng, 0, when);
    } catch (_) {
      return null;
    }
  }

  /// الانحراف المغناطيسي بالدرجات (موجب = الشمال المغناطيسي شرق الحقيقي).
  static double declination(double lat, double lng, [DateTime? when]) {
    final d = _mag(lat, lng, when ?? DateTime.now())?.dec;
    return (d == null || d.isNaN) ? 0 : d;
  }

  /// شدة المجال المغناطيسي المتوقعة بالمايكروتسلا (µT).
  static double expectedFieldUt(double lat, double lng, [DateTime? when]) {
    final t = _mag(lat, lng, when ?? DateTime.now())?.ti;
    return (t == null || t.isNaN || t <= 0) ? 50 : t / 1000;
  }

  /// الاتجاه الحقيقي من قراءة مغناطيسية.
  static double trueFromMagnetic(double magnetic, double declination) =>
      norm360(magnetic + declination);

  /// هل قراءة الحساس قريبة من المجال الطبيعي للأرض؟
  /// أكثر من ٢٥٪ زيادة أو نقصان يعني تشويش.
  static bool fieldLooksNormal(double measuredUt, double expectedUt) {
    if (measuredUt <= 0 || expectedUt <= 0) return true;
    final r = measuredUt / expectedUt;
    return r >= 0.75 && r <= 1.25;
  }

  /// مكان الشمس (الاتجاه من الشمال الحقيقي، والارتفاع فوق الأفق) بالدرجات.
  /// معادلات NOAA المبسطة، دقتها أقل من درجة.
  static ({double azimuth, double altitude}) sun(
    DateTime when,
    double lat,
    double lng,
  ) {
    final t = when.toUtc();
    final jd = t.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    final jc = (jd - 2451545.0) / 36525.0;
    double rad(double d) => d * math.pi / 180;
    double deg(double r) => r * 180 / math.pi;

    final l0 = norm360(280.46646 + jc * (36000.76983 + jc * 0.0003032));
    final m = 357.52911 + jc * (35999.05029 - 0.0001537 * jc);
    final e = 0.016708634 - jc * (0.000042037 + 0.0000001267 * jc);
    final c =
        math.sin(rad(m)) * (1.914602 - jc * (0.004817 + 0.000014 * jc)) +
        math.sin(rad(2 * m)) * (0.019993 - 0.000101 * jc) +
        math.sin(rad(3 * m)) * 0.000289;
    final trueLong = l0 + c;
    final omega = 125.04 - 1934.136 * jc;
    final appLong = trueLong - 0.00569 - 0.00478 * math.sin(rad(omega));
    final obliq0 =
        23 +
        (26 + (21.448 - jc * (46.815 + jc * (0.00059 - jc * 0.001813))) / 60) /
            60;
    final obliq = obliq0 + 0.00256 * math.cos(rad(omega));
    final decl = deg(math.asin(math.sin(rad(obliq)) * math.sin(rad(appLong))));
    final y = math.pow(math.tan(rad(obliq / 2)), 2).toDouble();
    final eqTime =
        4 *
        deg(
          y * math.sin(2 * rad(l0)) -
              2 * e * math.sin(rad(m)) +
              4 * e * y * math.sin(rad(m)) * math.cos(2 * rad(l0)) -
              0.5 * y * y * math.sin(4 * rad(l0)) -
              1.25 * e * e * math.sin(2 * rad(m)),
        );
    final minutes = t.hour * 60 + t.minute + t.second / 60;
    var trueSolar = (minutes + eqTime + 4 * lng) % 1440;
    if (trueSolar < 0) trueSolar += 1440;
    var hourAngle = trueSolar / 4 - 180;
    if (hourAngle < -180) hourAngle += 360;

    final cosZen =
        math.sin(rad(lat)) * math.sin(rad(decl)) +
        math.cos(rad(lat)) * math.cos(rad(decl)) * math.cos(rad(hourAngle));
    final zenith = deg(math.acos(cosZen.clamp(-1.0, 1.0)));
    final azRad = math.atan2(
      math.sin(rad(hourAngle)),
      math.cos(rad(hourAngle)) * math.sin(rad(lat)) -
          math.tan(rad(decl)) * math.cos(rad(lat)),
    );
    final azimuth = norm360(deg(azRad) + 180);
    return (azimuth: azimuth, altitude: 90 - zenith);
  }
}

/// تنعيم اتجاه البوصلة حتى ما يرجف السهم (يتعامل صح مع اللفة ٣٥٩←٠).
class HeadingSmoother {
  HeadingSmoother({this.alpha = 0.25});
  final double alpha;
  double? _value;

  double? get value => _value;

  double add(double heading) {
    final v = _value;
    if (v == null) return _value = CompassMath.norm360(heading);
    return _value = CompassMath.norm360(
      v + alpha * CompassMath.diff180(heading, v),
    );
  }

  void reset() => _value = null;
}
