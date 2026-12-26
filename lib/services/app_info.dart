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
        ['المصحف المطبوع - مصحف المدينة النبوية، مجمع الملك فهد'],
        'صفحات مصحف المدينة النبوية (رواية حفص، إصدار 1441هـ) من مجمع الملك فهد '
        'لطباعة المصحف الشريف - https://qurancomplex.gov.sa/mushaf-printing\n'
        'يمكن استخدام النسخة المذكورة مجاناً في المجالات الشخصية والأعمال الفردية '
        'كافة ومواقع الإنترنت والبرامج الحاسوبية وغيرها، داخل المملكة العربية '
        'السعودية وخارجها.\n'
        'الصفحات معروضة كما هي من ملف المجمع الرسمي بدون أي تعديل، ونتأكد من '
        'بصمة الملف (SHA-256) قبل تجهيزها.',
      );
      yield const LicenseEntryWithLineBreaks(
        ['الأذان داخل التطبيق - Built-in adhan recordings'],
        'Calm adhan: "Beautiful adhan" by Adam-synagda, Wikimedia Commons, CC0 1.0.\n'
        'Fajr adhan, Masjid al-Haram: by forrecordings, Internet Archive, CC0 1.0.',
      );
      yield const LicenseEntryWithLineBreaks(
        ['أذانات تنزل بضغطة - Downloadable adhan recordings'],
        'Adhan by Aaqib Azeez: Wikimedia Commons, CC0 1.0 - '
        'https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3\n'
        'Long adhan ("Azan.ogg"): by Andrewler, Wikimedia Commons, '
        'CC BY-SA 4.0 - https://commons.wikimedia.org/wiki/File:Azan.ogg\n'
        'Changes: converted to one channel, with a soft fade-in at the start. '
        'The files are downloaded to the phone from their source.',
      );
      final apache = await rootBundle.loadString(
        'assets/licenses/APACHE-2.0.txt',
      );
      yield const LicenseEntryWithLineBreaks(
        ['نموذج التلاوة للتسميع - quran-asr-tiny'],
        'نموذج التعرّف على التلاوة: quran-asr-tiny من Abdou على Hugging Face، '
        'برخصة MIT. يعمل على الهاتف نفسه، وينزل فقط إذا اختاره المستخدم.\n'
        'Quran recitation recognition model "quran-asr-tiny" by Abdou '
        '(https://huggingface.co/Abdou/quran-asr-tiny), MIT License. '
        'The model file is unchanged (int8 ONNX, fixed revision a291b33, '
        'checked with SHA-256 before use). Its feature extraction was ported '
        'to Dart. Runs with ONNX Runtime (MIT License) through '
        'flutter_onnxruntime (MIT License). The author does not endorse this '
        'app.',
      );
      yield LicenseEntryWithLineBreaks(
        ['نموذج ملاحظات التجويد - Tajweed v2 (HisnLabs)'],
        'نموذج ملاحظات التجويد: Tajweed v2 من HisnLabs، رخصة Apache-2.0. '
        'أداة للتعلّم والمراجعة، لا تغني عن المعلّم.\n'
        'Tajweed check model "Tajweed v2" by HisnLabs '
        '(https://huggingface.co/HisnLabs/tajweed-v2), licensed under the '
        'Apache License 2.0. The model file is unchanged; its rule engine '
        '(imam.py) was ported to Dart, and the expected phonetic script of each '
        'ayah was generated with it and the quran-transcript phonetizer (MIT '
        'License). The files are downloaded to the phone only if the user '
        'chooses them. HisnLabs does not endorse this app.\n'
        'Runs with ONNX Runtime (MIT License, Copyright (c) Microsoft '
        'Corporation) through flutter_onnxruntime (MIT License).\n\n'
        '$apache',
      );
      yield const LicenseEntryWithLineBreaks(
        ['نص القرآن الكريم - Tanzil Quran Text'],
        'Quran text: Tanzil Quran Text (Simple), Tanzil Project - https://tanzil.net\n'
        'Copyright (C) 2007-2021 Tanzil Project\n'
        'License: Creative Commons Attribution 3.0 (CC BY 3.0).\n'
        'The text is included verbatim, without any change.',
      );
      yield const LicenseEntryWithLineBreaks(
        ['المختصر في تفسير القرآن الكريم – مركز تفسير للدراسات القرآنية'],
        'المختصر في تفسير القرآن الكريم – مركز تفسير للدراسات القرآنية، '
        'وترجماته، بموافقة المركز (٢٤ كانون الأول 2026): مجاني لكل المستخدمين، '
        'والنص منقول دون أي تغيير من موسوعة القرآن الكريم QuranEnc.com التي '
        'تنشره مع المركز، ورقم الإصدار يظهر تحت كل تفسير، ويُحدَّث إلى آخر إصدار '
        'وتصحيحاتهم.\n'
        'Translations and tafsir from QuranEnc.com (Encyclopedia of the Noble '
        "Qur'an) - https://quranenc.com\n"
        'Shown unchanged, with the publisher, source and version number under '
        'each text, and kept up to date with the latest version, under the '
        "site's terms of use.",
      );
      yield const LicenseEntryWithLineBreaks(
        ['التفاسير التراثية - الموسوعة القرآنية quranpedia.net'],
        'التفاسير التراثية في المكتبة من الموسوعة القرآنية (quranpedia.net)، '
        'عبر واجهتها المجانية المسموح استخدامها داخل التطبيقات. النص كما هو '
        'دون تعديل، ويتجدّد من المصدر لأن الموسوعة تصحّح نصوصها باستمرار.\n'
        'Classical tafsir texts from Quranpedia (https://quranpedia.net) '
        'through its free public API, which may be used inside apps. Shown '
        'unchanged and refreshed from the source.',
      );
    });
  }
}
