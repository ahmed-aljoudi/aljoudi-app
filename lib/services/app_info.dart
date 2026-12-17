import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// معلومات النسخة الحالية (تُقرأ تلقائياً من pubspec.yaml عند البناء)
/// + تسجيل تراخيص الخطوط ونص القرآن حتى تظهر بصفحة التراخيص.
class AppInfo {
  AppInfo._();

  static String version = '1.0.0';
  static String buildNumber = '1';

  static Future<void> init() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) version = info.version;
      if (info.buildNumber.isNotEmpty) buildNumber = info.buildNumber;
    } catch (_) {
      // بالاختبارات أو إذا صار خلل، نبقى على القيمة الافتراضية
    }
    _registerLicenses();
  }

  static void _registerLicenses() {
    LicenseRegistry.addLicense(() async* {
      final amiri = await rootBundle.loadString('assets/fonts/OFL-Amiri.txt');
      yield LicenseEntryWithLineBreaks(['خط أميري - Amiri font'], amiri);
      final tajawal = await rootBundle.loadString(
        'assets/fonts/OFL-Tajawal.txt',
      );
      yield LicenseEntryWithLineBreaks(['خط تجوال - Tajawal font'], tajawal);
      for (final (name, file) in const [
        ('خط شهرزاد - Scheherazade New font', 'ScheherazadeNew'),
        ('خط نسخ نوتو - Noto Naskh Arabic font', 'NotoNaskhArabic'),
        ('خط لطيف - Lateef font', 'Lateef'),
        ('خط هرمتان - Harmattan font', 'Harmattan'),
        ('خط كوفي نوتو - Noto Kufi Arabic font', 'NotoKufiArabic'),
        ('خط نوتو البسيط - Noto Sans Arabic font', 'NotoSansArabic'),
      ]) {
        final text = await rootBundle.loadString('assets/fonts/OFL-$file.txt');
        yield LicenseEntryWithLineBreaks([name], text);
      }
      final hafsFont = await rootBundle.loadString(
        'assets/fonts/KFGQPC-UthmanicHafs-LICENSE.txt',
      );
      yield LicenseEntryWithLineBreaks([
        'خط مصحف المدينة - KFGQPC HAFS Uthmanic Script',
      ], hafsFont);
      yield const LicenseEntryWithLineBreaks(
        ['نص مصحف المدينة - KFGQPC Uthmani Hafs text'],
        'Uthmani Hafs text: King Fahd Glorious Quran Printing Complex (KFGQPC), '
        'Madinah - https://qurancomplex.gov.sa\n'
        'Used with the KFGQPC HAFS Uthmanic Script font, free of cost, '
        'unmodified, in a free app.',
      );
      yield const LicenseEntryWithLineBreaks(
        ['الأذان داخل التطبيق - Built-in adhan recordings'],
        'Calm adhan: "Beautiful adhan" by Adam-synagda, Wikimedia Commons, CC0 1.0.\n'
        'Fajr adhan, Masjid al-Haram: by forrecordings, Internet Archive, CC0 1.0.',
      );
      yield const LicenseEntryWithLineBreaks(
        ['نص القرآن الكريم - Tanzil Quran Text'],
        'Quran text: Tanzil Quran Text (Simple), Tanzil Project - https://tanzil.net\n'
        'License: Creative Commons Attribution 3.0 (CC BY 3.0).\n'
        'The text is included verbatim, without any change.',
      );
    });
  }
}
