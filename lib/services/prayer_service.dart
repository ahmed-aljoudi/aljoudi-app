import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/city.dart';
import 'settings_service.dart';

enum PrayerName { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerNameAr on PrayerName {
  String get ar => switch (this) {
    PrayerName.fajr => 'الفجر',
    PrayerName.sunrise => 'الشروق',
    PrayerName.dhuhr => 'الظهر',
    PrayerName.asr => 'العصر',
    PrayerName.maghrib => 'المغرب',
    PrayerName.isha => 'العشاء',
  };

  String get key => name;

  /// الشروق مو صلاة، فما عليه أذان ولا تنبيه
  bool get isPrayer => this != PrayerName.sunrise;
}

class DayTimes {
  final DateTime date; // التاريخ (يوم/شهر/سنة) بتوقيت المكان المختار
  final Map<PrayerName, tz.TZDateTime> times;
  const DayTimes(this.date, this.times);
}

class SunnahWindow {
  final tz.TZDateTime middleOfNight;
  final tz.TZDateTime lastThird;
  final tz.TZDateTime nextFajr;
  final tz.TZDateTime duhaStart;
  final tz.TZDateTime duhaEnd;
  const SunnahWindow({
    required this.middleOfNight,
    required this.lastThird,
    required this.nextFajr,
    required this.duhaStart,
    required this.duhaEnd,
  });
}

class NextPrayer {
  final PrayerName prayer;
  final tz.TZDateTime time;
  const NextPrayer(this.prayer, this.time);
}

/// يحسب مواقيت الصلاة بدون إنترنت، بالمعادلات الفلكية
class PrayerService {
  PrayerService._();

  static tz.Location get location {
    try {
      return tz.getLocation(currentTimeZone);
    } catch (_) {
      return tz.getLocation(kTimeZone);
    }
  }

  /// للفحص بس: وقت ثابت بدل وقت الموبايل
  static DateTime? debugNow;

  static tz.TZDateTime now() {
    final d = debugNow;
    if (d == null) return tz.TZDateTime.now(location);
    // الوقت الثابت ساعة المدينة نفسها (مو ساعة جهاز الفحص)
    return tz.TZDateTime(
      location,
      d.year,
      d.month,
      d.day,
      d.hour,
      d.minute,
      d.second,
    );
  }

  static CalculationParameters _params(SettingsService s) => paramsFor(
    methodKey: s.methodKey,
    hanafiAsr: s.hanafiAsr,
    lat: s.city.lat,
    offsets: s.offsets,
  );

  /// إعدادات الحساب لطريقة معيّنة (مفصولة عن الإعدادات حتى نگدر نفحصها بالاختبارات)
  static CalculationParameters paramsFor({
    required String methodKey,
    bool hanafiAsr = false,
    required double lat,
    Map<String, int> offsets = const {},
  }) {
    final CalculationParameters p = switch (methodKey) {
      'iraq' => iraqOfficial(),
      'jafari' => CalculationMethodParameters.jafari(),
      'umm_al_qura' => CalculationMethodParameters.ummAlQura(),
      'egyptian' => CalculationMethodParameters.egyptian(),
      'karachi' => CalculationMethodParameters.karachi(),
      'kuwait' => CalculationMethodParameters.kuwait(),
      'qatar' => CalculationMethodParameters.qatar(),
      'dubai' => CalculationMethodParameters.dubai(),
      'turkiye' => CalculationMethodParameters.turkiye(),
      'tehran' => CalculationMethodParameters.tehran(),
      'isna' => CalculationMethodParameters.northAmerica(),
      'moonsighting' => CalculationMethodParameters.moonsightingCommittee(),
      'singapore' => CalculationMethodParameters.singapore(),
      'indonesia' => CalculationMethodParameters.indonesian(),
      'france' => CalculationMethodParameters.france(),
      'russia' => CalculationMethodParameters.russia(),
      'jordan' => CalculationMethodParameters.jordan(),
      'algeria' => CalculationMethodParameters.algerian(),
      'morocco' => CalculationMethodParameters.morocco(),
      'tunisia' => CalculationMethodParameters.tunisia(),
      'gulf' => CalculationMethodParameters.gulfRegion(),
      _ => CalculationMethodParameters.muslimWorldLeague(),
    };
    p.madhab = hanafiAsr ? Madhab.hanafi : Madhab.shafi;
    // البلدان البعيدة عن خط الاستواء (أوروبا الشمالية مثلاً): الفجر والعشاء
    // ممكن ما يتحققون بالصيف، فنستخدم قاعدة سُبع الليل، وقرب القطب أقرب بلد
    if (lat.abs() > 48) {
      p.highLatitudeRule = HighLatitudeRule.seventhOfTheNight;
    }
    p.polarCircleResolution = PolarCircleResolution.aqrabBalad;
    p.adjustments[Prayer.fajr] = offsets['fajr'] ?? 0;
    p.adjustments[Prayer.sunrise] = offsets['sunrise'] ?? 0;
    p.adjustments[Prayer.dhuhr] = offsets['dhuhr'] ?? 0;
    p.adjustments[Prayer.asr] = offsets['asr'] ?? 0;
    p.adjustments[Prayer.maghrib] = offsets['maghrib'] ?? 0;
    p.adjustments[Prayer.isha] = offsets['isha'] ?? 0;
    return p;
  }

  /// التقويم الرسمي بالعراق: نفس زوايا رابطة العالم الإسلامي (فجر ١٨° وعشاء ١٧°)
  /// ويضيف دقائق ثابتة على وقت الأذان: الظهر +٥ عن الزوال (يعني +٤ عن حسابنا القديم)
  /// والعصر +٣ والمغرب +٣. تطابق مواقيت بغداد المنشورة رسمياً يوم ١٨ كانون الأول ٢٠٢٦.
  static CalculationParameters iraqOfficial() {
    final p = CalculationMethodParameters.muslimWorldLeague();
    p.methodAdjustments = {Prayer.dhuhr: 5, Prayer.asr: 3, Prayer.maghrib: 3};
    return p;
  }

  /// مواقيت يوم لمكان وطريقة معيّنة، بتوقيت [loc]
  static Map<PrayerName, tz.TZDateTime> compute(
    DateTime day, {
    required double lat,
    required double lng,
    required CalculationParameters params,
    required tz.Location loc,
  }) {
    final pt = PrayerTimes(
      date: DateTime.utc(day.year, day.month, day.day),
      coordinates: Coordinates(lat, lng),
      calculationParameters: params,
    );
    tz.TZDateTime z(DateTime t) => tz.TZDateTime.from(t, loc);
    return {
      PrayerName.fajr: z(pt.fajr),
      PrayerName.sunrise: z(pt.sunrise),
      PrayerName.dhuhr: z(pt.dhuhr),
      PrayerName.asr: z(pt.asr),
      PrayerName.maghrib: z(pt.maghrib),
      PrayerName.isha: z(pt.isha),
    };
  }

  /// مواقيت يوم معيّن (التاريخ حسب توقيت المكان المختار)
  static DayTimes forDate(DateTime day, SettingsService s) {
    final c = s.city;
    return DayTimes(
      DateTime(day.year, day.month, day.day),
      compute(day, lat: c.lat, lng: c.lng, params: _params(s), loc: location),
    );
  }

  /// أوقات الصلوات المستحبة لليلة/يوم [day]:
  /// الثلث الأخير ومنتصف الليل (بين مغرب هذا اليوم وفجر اليوم اللي بعده)، ووقت الضحى
  static SunnahWindow sunnahFor(DateTime day, SettingsService s) {
    final t = forDate(day, s);
    final next = forDate(DateTime(day.year, day.month, day.day + 1), s);
    final maghrib = t.times[PrayerName.maghrib]!;
    final night = next.times[PrayerName.fajr]!.difference(maghrib);
    return SunnahWindow(
      middleOfNight: maghrib.add(night ~/ 2),
      lastThird: maghrib.add(night * 2 ~/ 3),
      nextFajr: next.times[PrayerName.fajr]!,
      // الضحى: من بعد الشروق بربع ساعة تقريباً إلى قبل الظهر بعشر دقائق
      duhaStart: t.times[PrayerName.sunrise]!.add(const Duration(minutes: 15)),
      duhaEnd: t.times[PrayerName.dhuhr]!.subtract(const Duration(minutes: 10)),
    );
  }

  static DayTimes today(SettingsService s) {
    final n = now();
    return forDate(DateTime(n.year, n.month, n.day), s);
  }

  /// الصلاة الجاية (يتجاوز الشروق). إذا خلصت صلوات اليوم يرجع فجر باچر
  static NextPrayer next(SettingsService s) {
    final n = now();
    final t = forDate(DateTime(n.year, n.month, n.day), s);
    for (final p in PrayerName.values) {
      if (!p.isPrayer) continue;
      final time = t.times[p]!;
      if (time.isAfter(n)) return NextPrayer(p, time);
    }
    final tomorrow = DateTime(n.year, n.month, n.day + 1);
    final tt = forDate(tomorrow, s);
    return NextPrayer(PrayerName.fajr, tt.times[PrayerName.fajr]!);
  }

  /// وقت الصلاة اللي فاتت (من الخمس)، حتى نعرف كم مضى من الفترة
  static tz.TZDateTime previous(SettingsService s) {
    final n = now();
    final t = forDate(DateTime(n.year, n.month, n.day), s);
    tz.TZDateTime? last;
    for (final p in PrayerName.values) {
      if (!p.isPrayer) continue;
      final time = t.times[p]!;
      if (!time.isAfter(n)) last = time;
    }
    if (last != null) return last;
    final y = forDate(DateTime(n.year, n.month, n.day - 1), s);
    return y.times[PrayerName.isha]!;
  }

  /// كم مضى من الفترة بين الصلاة اللي فاتت والجاية (صفر لواحد)
  static double elapsedFraction(SettingsService s) {
    final from = previous(s);
    final to = next(s).time;
    final total = to.difference(from).inSeconds;
    if (total <= 0) return 0;
    return (now().difference(from).inSeconds / total).clamp(0.0, 1.0);
  }

  /// اتجاه القبلة بالدرجات من الشمال
  static double qiblaFor(City c) => Qibla.qibla(Coordinates(c.lat, c.lng));
}
