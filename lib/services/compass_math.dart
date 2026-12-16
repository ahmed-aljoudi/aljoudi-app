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

/// الكعبة المشرفة (إحداثيات الكعبة نفسها).
const double kKaabaLat = 21.4225;
const double kKaabaLng = 39.8262;

/// حسابات إضافية لصفحة القبلة: المسافة، والقمر، ونقاط خط أقصر مسار.
class QiblaGeo {
  QiblaGeo._();

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;

  /// المسافة على سطح الأرض بالكيلومتر (أقصر مسار).
  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat1)) *
            math.cos(_rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.clamp(0.0, 1.0)));
  }

  static double kaabaKm(double lat, double lng) =>
      distanceKm(lat, lng, kKaabaLat, kKaabaLng);

  /// نقاط على خط أقصر مسار بين نقطتين (للرسم على الخريطة).
  static List<({double lat, double lng})> path(
    double lat1,
    double lng1,
    double lat2,
    double lng2, {
    int steps = 48,
  }) {
    List<double> vec(double la, double ln) => [
      math.cos(_rad(la)) * math.cos(_rad(ln)),
      math.cos(_rad(la)) * math.sin(_rad(ln)),
      math.sin(_rad(la)),
    ];
    final a = vec(lat1, lng1);
    final b = vec(lat2, lng2);
    final dot = (a[0] * b[0] + a[1] * b[1] + a[2] * b[2]).clamp(-1.0, 1.0);
    final w = math.acos(dot);
    final out = <({double lat, double lng})>[];
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final double k1, k2;
      if (w < 1e-9) {
        k1 = 1 - t;
        k2 = t;
      } else {
        k1 = math.sin((1 - t) * w) / math.sin(w);
        k2 = math.sin(t * w) / math.sin(w);
      }
      final x = k1 * a[0] + k2 * b[0];
      final y = k1 * a[1] + k2 * b[1];
      final z = k1 * a[2] + k2 * b[2];
      out.add((
        lat: _deg(math.atan2(z, math.sqrt(x * x + y * y))),
        lng: _deg(math.atan2(y, x)),
      ));
    }
    return out;
  }

  /// مكان القمر (الاتجاه من الشمال الحقيقي والارتفاع) بالدرجات.
  /// معادلات مبسطة من التقويم الفلكي، دقتها حوالي درجة إلى درجتين.
  static ({double azimuth, double altitude}) moon(
    DateTime when,
    double lat,
    double lng,
  ) {
    final t = when.toUtc();
    final jd = t.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
    final d = jd - 2451545.0;
    final l = 218.316 + 13.176396 * d;
    final m = 134.963 + 13.064993 * d;
    final f = 93.272 + 13.229350 * d;
    final lon = _rad(l + 6.289 * math.sin(_rad(m)));
    final bet = _rad(5.128 * math.sin(_rad(f)));
    final e = _rad(23.439 - 0.0000004 * d);
    final ra = math.atan2(
      math.sin(lon) * math.cos(e) - math.tan(bet) * math.sin(e),
      math.cos(lon),
    );
    final dec = math.asin(
      math.sin(bet) * math.cos(e) + math.cos(bet) * math.sin(e) * math.sin(lon),
    );
    final gmst = CompassMath.norm360(280.46061837 + 360.98564736629 * d);
    final h = _rad(gmst + lng) - ra;
    final phi = _rad(lat);
    final alt = math.asin(
      math.sin(phi) * math.sin(dec) +
          math.cos(phi) * math.cos(dec) * math.cos(h),
    );
    final az = math.atan2(
      math.sin(h),
      math.cos(h) * math.sin(phi) - math.tan(dec) * math.cos(phi),
    );
    return (azimuth: CompassMath.norm360(_deg(az) + 180), altitude: _deg(alt));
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
