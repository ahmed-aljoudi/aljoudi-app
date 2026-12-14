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
  final DateTime date; // التاريخ (يوم/شهر/سنة) بتوقيت بغداد
  final Map<PrayerName, tz.TZDateTime> times;
  const DayTimes(this.date, this.times);
}

class NextPrayer {
  final PrayerName prayer;
  final tz.TZDateTime time;
  const NextPrayer(this.prayer, this.time);
}

/// يحسب مواقيت الصلاة بدون إنترنت، بالمعادلات الفلكية
class PrayerService {
  PrayerService._();

  static tz.Location get location => tz.getLocation(kTimeZone);

  static tz.TZDateTime now() => tz.TZDateTime.now(location);

  static CalculationParameters _params(SettingsService s) {
    final CalculationParameters p = switch (s.methodKey) {
      'jafari' => CalculationMethodParameters.jafari(),
      'umm_al_qura' => CalculationMethodParameters.ummAlQura(),
      'egyptian' => CalculationMethodParameters.egyptian(),
      'karachi' => CalculationMethodParameters.karachi(),
      'kuwait' => CalculationMethodParameters.kuwait(),
      'qatar' => CalculationMethodParameters.qatar(),
      'dubai' => CalculationMethodParameters.dubai(),
      'turkiye' => CalculationMethodParameters.turkiye(),
      'tehran' => CalculationMethodParameters.tehran(),
      _ => CalculationMethodParameters.muslimWorldLeague(),
    };
    p.madhab = s.hanafiAsr ? Madhab.hanafi : Madhab.shafi;
    p.adjustments[Prayer.fajr] = s.offsets['fajr'] ?? 0;
    p.adjustments[Prayer.sunrise] = s.offsets['sunrise'] ?? 0;
    p.adjustments[Prayer.dhuhr] = s.offsets['dhuhr'] ?? 0;
    p.adjustments[Prayer.asr] = s.offsets['asr'] ?? 0;
    p.adjustments[Prayer.maghrib] = s.offsets['maghrib'] ?? 0;
    p.adjustments[Prayer.isha] = s.offsets['isha'] ?? 0;
    return p;
  }

  /// مواقيت يوم معيّن (التاريخ حسب توقيت بغداد)
  static DayTimes forDate(DateTime day, SettingsService s) {
    final c = s.city;
    final pt = PrayerTimes(
      date: DateTime.utc(day.year, day.month, day.day),
      coordinates: Coordinates(c.lat, c.lng),
      calculationParameters: _params(s),
    );
    tz.TZDateTime z(DateTime t) => tz.TZDateTime.from(t, location);
    return DayTimes(DateTime(day.year, day.month, day.day), {
      PrayerName.fajr: z(pt.fajr),
      PrayerName.sunrise: z(pt.sunrise),
      PrayerName.dhuhr: z(pt.dhuhr),
      PrayerName.asr: z(pt.asr),
      PrayerName.maghrib: z(pt.maghrib),
      PrayerName.isha: z(pt.isha),
    });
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

  /// اتجاه القبلة بالدرجات من الشمال
  static double qiblaFor(City c) => Qibla.qibla(Coordinates(c.lat, c.lng));
}
