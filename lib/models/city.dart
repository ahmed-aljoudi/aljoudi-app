import '../l10n/lang_base.dart';

/// مدينة أو موقع لحساب المواقيت.
/// المدن العراقية الجاهزة كلها على توقيت بغداد، وأي مكان بالعالم
/// (بالبحث أو بموقع الجهاز) يجي ويا منطقته الزمنية ورمز دولته.
class City {
  final String name;
  final double lat;
  final double lng;
  final String nameEn;
  final String timeZone;
  final String country; // رمز الدولة مثل IQ
  const City(
    this.name,
    this.lat,
    this.lng,
    this.nameEn, {
    this.timeZone = kTimeZone,
    this.country = 'IQ',
  });

  /// اسم المدينة حسب لغة التطبيق
  String localName(String lang) => isArabicBase(lang) ? name : nameEn;

  Map<String, dynamic> toJson() => {
    'name': name,
    'nameEn': nameEn,
    'lat': lat,
    'lng': lng,
    'tz': timeZone,
    'cc': country,
  };

  static City? fromJson(Map<String, dynamic> m) {
    try {
      return City(
        '${m['name']}',
        (m['lat'] as num).toDouble(),
        (m['lng'] as num).toDouble(),
        '${m['nameEn'] ?? m['name']}',
        timeZone: '${m['tz'] ?? kTimeZone}',
        country: '${m['cc'] ?? ''}',
      );
    } catch (_) {
      return null;
    }
  }
}

const String kTimeZone = 'Asia/Baghdad';

/// المنطقة الزمنية للمكان المختار هسه (تتحدّث من الإعدادات)
String currentTimeZone = kTimeZone;

const List<City> kCities = [
  City('بغداد', 33.3152, 44.3661, 'Baghdad'),
  City('البصرة', 30.5085, 47.7804, 'Basra'),
  City('الموصل', 36.3489, 43.1577, 'Mosul'),
  City('أربيل', 36.1911, 44.0092, 'Erbil'),
  City('النجف', 32.0259, 44.3462, 'Najaf'),
  City('كربلاء', 32.6160, 44.0249, 'Karbala'),
  City('كركوك', 35.4681, 44.3922, 'Kirkuk'),
  City('السليمانية', 35.5613, 45.4306, 'Sulaymaniyah'),
  City('دهوك', 36.8669, 42.9503, 'Duhok'),
  City('الحلة', 32.4637, 44.4196, 'Hillah'),
  City('الديوانية', 31.9929, 44.9255, 'Diwaniyah'),
  City('الكوت', 32.5128, 45.8182, 'Kut'),
  City('الناصرية', 31.0439, 46.2575, 'Nasiriyah'),
  City('العمارة', 31.8356, 47.1440, 'Amarah'),
  City('السماوة', 31.3099, 45.2803, 'Samawah'),
  City('بعقوبة', 33.7466, 44.6436, 'Baqubah'),
  City('الرمادي', 33.4258, 43.2993, 'Ramadi'),
  City('الفلوجة', 33.3500, 43.7833, 'Fallujah'),
  City('تكريت', 34.6071, 43.6782, 'Tikrit'),
  City('سامراء', 34.1983, 43.8742, 'Samarra'),
];
