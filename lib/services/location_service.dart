import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/city.dart';

/// نتيجة طلب الموقع
enum LocateError { serviceOff, denied, failed }

class LocateResult {
  final City? place;
  final LocateError? error;
  const LocateResult.ok(City this.place) : error = null;
  const LocateResult.fail(LocateError this.error) : place = null;
}

/// إيجاد المكان بأي دولة بالعالم:
///  - بموقع الجهاز (GPS): يطلب الإذن بس لما المستخدم يضغط الزر، والموقع
///    يبقى على الجهاز ويستخدم بس لحساب المواقيت والقبلة.
///  - بالبحث عن اسم المدينة: من Open-Meteo (مجاني، بيانات GeoNames).
class LocationService {
  LocationService._();

  static const _geocodeApi = 'https://geocoding-api.open-meteo.com/v1/search';

  static Future<LocateResult> fromDevice({
    required String nameAr,
    required String nameEn,
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocateResult.fail(LocateError.serviceOff);
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return const LocateResult.fail(LocateError.denied);
      }
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 25),
          ),
        );
      } catch (e) {
        // داخل بناية أو الإشارة ضعيفة: نستخدم آخر موقع يعرفه الموبايل
        debugPrint('locate fresh: $e');
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return const LocateResult.fail(LocateError.failed);
      String zone = kTimeZone;
      try {
        zone = (await FlutterTimezone.getLocalTimezone()).identifier;
      } catch (_) {}
      return LocateResult.ok(
        City(
          nameAr,
          double.parse(pos.latitude.toStringAsFixed(4)),
          double.parse(pos.longitude.toStringAsFixed(4)),
          nameEn,
          timeZone: zone,
          country: _countryFromZone(zone),
        ),
      );
    } catch (e) {
      debugPrint('locate: $e');
      return const LocateResult.fail(LocateError.failed);
    }
  }

  /// الإذن بالموقع معطى (وقت استعمال التطبيق)
  static Future<bool> hasPermission() async {
    try {
      final p = await Geolocator.checkPermission();
      return p == LocationPermission.whileInUse ||
          p == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  /// المسافة بالكيلومتر بين نقطتين
  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  /// أقرب مدينة عراقية من القائمة إذا هي ضمن [maxKm] (رقمها بالقائمة)
  static int? nearestKnownCity(double lat, double lng, {double maxKm = 40}) {
    int? best;
    var bestKm = maxKm;
    for (var i = 0; i < kCities.length; i++) {
      final d = distanceKm(lat, lng, kCities[i].lat, kCities[i].lng);
      if (d <= bestKm) {
        best = i;
        bestKm = d;
      }
    }
    return best;
  }

  /// التحديث التلقائي للمكان: يشوف وين الموبايل هسه بدون ما يطلب إذن
  /// (إذا الإذن مو معطى يرجع null)، وبدون موقع بالخلفية. يرجع المكان الجديد
  /// بس إذا ابتعد أكثر من [minKm] عن المكان الحالي.
  static Future<City?> autoPlace(
    City current, {
    required String nameAr,
    required String nameEn,
    double minKm = 25,
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final perm = await Geolocator.checkPermission();
      if (perm != LocationPermission.whileInUse &&
          perm != LocationPermission.always) {
        return null;
      }
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 20),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return null;
      return placeFor(
        current,
        pos.latitude,
        pos.longitude,
        nameAr: nameAr,
        nameEn: nameEn,
        zone: await _zone(),
        minKm: minKm,
      );
    } catch (e) {
      debugPrint('auto place: $e');
      return null;
    }
  }

  static Future<String> _zone() async {
    try {
      return (await FlutterTimezone.getLocalTimezone()).identifier;
    } catch (_) {
      return kTimeZone;
    }
  }

  /// المكان الجديد لموقع ([lat],[lng]) أو null إذا هو قريب من المكان الحالي.
  /// إذا قريب من مدينة عراقية معروفة ناخذها باسمها، وإلا «موقعي» بإحداثياته.
  @visibleForTesting
  static City? placeFor(
    City current,
    double lat,
    double lng, {
    required String nameAr,
    required String nameEn,
    required String zone,
    double minKm = 25,
  }) {
    if (distanceKm(current.lat, current.lng, lat, lng) < minKm) return null;
    final known = nearestKnownCity(lat, lng);
    if (known != null) return kCities[known];
    return City(
      nameAr,
      double.parse(lat.toStringAsFixed(4)),
      double.parse(lng.toStringAsFixed(4)),
      nameEn,
      timeZone: zone,
      country: _countryFromZone(zone),
    );
  }

  /// يفتح إعدادات الموقع أو إعدادات التطبيق بالجهاز
  static Future<void> openSettings(LocateError e) async {
    if (e == LocateError.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }

  /// بحث عن مدينة بالاسم (أي لغة). يرجع قائمة فاضية إذا ماكو نت.
  static Future<List<City>> search(String query, String lang) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    final uri = Uri.parse(_geocodeApi).replace(
      queryParameters: {
        'name': q,
        'count': '15',
        'language': lang,
        'format': 'json',
      },
    );
    final res = await http.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    return parseSearch(utf8.decode(res.bodyBytes));
  }

  @visibleForTesting
  static List<City> parseSearch(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final out = <City>[];
    for (final r in (data['results'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(r as Map);
      if (m['latitude'] == null || m['timezone'] == null) continue;
      final parts = [
        '${m['name']}',
        if (m['admin1'] != null && m['admin1'] != m['name']) '${m['admin1']}',
        if (m['country'] != null) '${m['country']}',
      ];
      final label = parts.join('، ');
      out.add(
        City(
          label,
          (m['latitude'] as num).toDouble(),
          (m['longitude'] as num).toDouble(),
          parts.join(', '),
          timeZone: '${m['timezone']}',
          country: '${m['country_code'] ?? ''}'.toUpperCase(),
        ),
      );
    }
    return out;
  }

  /// تخمين رمز الدولة من المنطقة الزمنية (للمدن الكبيرة المعروفة)،
  /// حتى نختار طريقة الحساب المناسبة. إذا ما عرفناها نرجع فاضي.
  static String _countryFromZone(String zone) =>
      const {
        'Asia/Baghdad': 'IQ',
        'Asia/Riyadh': 'SA',
        'Africa/Cairo': 'EG',
        'Asia/Karachi': 'PK',
        'Asia/Kolkata': 'IN',
        'Asia/Dhaka': 'BD',
        'Asia/Kuwait': 'KW',
        'Asia/Qatar': 'QA',
        'Asia/Dubai': 'AE',
        'Asia/Bahrain': 'BH',
        'Asia/Muscat': 'OM',
        'Europe/Istanbul': 'TR',
        'Asia/Tehran': 'IR',
        'Asia/Kuala_Lumpur': 'MY',
        'Asia/Singapore': 'SG',
        'Asia/Jakarta': 'ID',
        'Europe/Paris': 'FR',
        'Europe/London': 'GB',
        'Europe/Moscow': 'RU',
        'Asia/Amman': 'JO',
        'Africa/Algiers': 'DZ',
        'Africa/Casablanca': 'MA',
        'Africa/Tunis': 'TN',
        'America/New_York': 'US',
        'America/Chicago': 'US',
        'America/Denver': 'US',
        'America/Los_Angeles': 'US',
        'America/Toronto': 'CA',
        'Asia/Damascus': 'SY',
        'Asia/Beirut': 'LB',
        'Africa/Khartoum': 'SD',
        'Asia/Aden': 'YE',
        'Africa/Tripoli': 'LY',
        'Asia/Kabul': 'AF',
      }[zone] ??
      '';
}
