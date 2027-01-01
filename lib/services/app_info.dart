import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/hisn_translations.dart';
import '../data/opendua_data.dart';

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
      yield LicenseEntryWithLineBreaks([
        'خطا أميري وأميري قرآن - Amiri and Amiri Quran fonts',
      ], amiri);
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
        'خط مصحف المدينة - KFGQPC HAFS Uthmanic Script (0.18 + 3.0)',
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
        'Fajr adhan, Masjid al-Haram: by forrecordings, Internet Archive, CC0 1.0.\n'
        'Takbeer (opening «Allahu akbar, Allahu akbar» only): cut from the Bayat adhan of '
        'Mohammed Riyadh Al-Jubouri, edited (trimmed and cleaned) by Athaan.org, '
        'YouTube 84G8m00HLzw, CC BY 3.0 - https://www.youtube.com/watch?v=84G8m00HLzw\n'
        'Fajr adhan, IANT mosque (USA): IANT mosque, Richardson, Texas, edited '
        '(trimmed and cleaned) by Athaan.org, YouTube 6yqhzDnF5ec, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=6yqhzDnF5ec',
      );
      yield const LicenseEntryWithLineBreaks(
        ['أذانات تنزل بضغطة - Downloadable adhan recordings'],
        'Mohammed Riyadh Al-Jubouri (Bayat): Mohammed Riyadh Al-Jubouri, YouTube 84G8m00HLzw, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=84G8m00HLzw\n'
        'Mohammed Riyadh Al-Jubouri (Saba): Mohammed Riyadh Al-Jubouri, YouTube lYZ2ESQjrDA, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=lYZ2ESQjrDA\n'
        'Mohammed Riyadh Al-Jubouri (Hijazi): Mohammed Riyadh Al-Jubouri, YouTube Jav8ZOoyMT8, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=Jav8ZOoyMT8\n'
        'Mohammed Amin (Lami): Mohammed Amin, YouTube g0tZ3YJL694, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=g0tZ3YJL694\n'
        'Mohammed Amin (Fajr): Mohammed Amin, YouTube 51Alg40pXgc, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=51Alg40pXgc\n'
        'Amar Bellaha: Amar Bellaha (MCC East Bay), YouTube dbcCOtyKPQU, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=dbcCOtyKPQU\n'
        'Shahid Bajwa (Fajr): Shahid Bajwa, YouTube 6TmruRy6YdM, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=6TmruRy6YdM\n'
        'Djazuli (Fajr): Djazuli (filmed by Agung Ilmiawan), YouTube OMNqU8jxpkU, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=OMNqU8jxpkU\n'
        'Izberbash Central Mosque muezzin: Izberbash Central Mosque, YouTube 2Ap1oQU6DIg, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=2Ap1oQU6DIg\n'
        'Mustafa Bas (Fajr): Mustafa Baş, YouTube channel @HulusiEfendiVkf, video 9Mky8PHCBi8, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=9Mky8PHCBi8\n'
        'Nasser Al-Qatami: official YouTube channel @Alqtami, video tANcNdcM2VE, CC BY 3.0 - '
        'https://www.youtube.com/watch?v=tANcNdcM2VE\n'
        'Licence: Creative Commons Attribution 3.0 - '
        'https://creativecommons.org/licenses/by/3.0/\n'
        'Changes: Athaan.org trimmed and cleaned the recordings (all but Nasser '
        'Al-Qatami) and evened the volume. In the app they are made one channel with a soft start. '
        'The files are downloaded to the phone only when the user picks them.',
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
      // أحمد ٣١ ك١: «الاثنين» (صوتين للأذكار) و«اوك ضيفها كل شي»
      yield const LicenseEntryWithLineBreaks(
        ['أذكار بصوت محمد جمعة ومعانيها بالإنكليزي - OpenDua'],
        '$kOpenDuaAudioCredit\n$kOpenDuaDataCredit\n'
        'The recordings and the English meanings are used unchanged. They are '
        'downloaded only when the user picks them. No endorsement by OpenDua, '
        'Ihsan Labs or the Human Development Fund is implied. The licence '
        'covers the recordings and the English text only, not the Arabic '
        'supplication text.',
      );
      yield const LicenseEntryWithLineBreaks(
        ['أذكار الصباح والمساء بصوت مشاري العفاسي - IslamHouse.com'],
        'القارئ: مشاري بن راشد العفاسي — المصدر: IslamHouse.com\n'
        'أذكار الصباح: https://islamhouse.com/ar/audios/92368/\n'
        'أذكار المساء: https://islamhouse.com/ar/audios/327603/\n'
        'بإذن مكتوب من فريق IslamHouse.com (٢٤ كانون الأول ٢٠٢٦): الصوت كما '
        'هو بلا تغيير ولا مزج، مجانًا للمستخدم، وينزل فقط إذا اختاره.',
      );
      // أحمد ٣١ ك١: «اي ضيفها» (ترجمات حصن المسلم، بإذن IslamHouse.com)
      yield LicenseEntryWithLineBreaks(
        ['ترجمات حصن المسلم - IslamHouse.com'],
        'معاني الأذكار بلغة المستخدم من ترجمات كتاب «حصن المسلم» '
        '(سعيد بن علي بن وهف القحطاني).\n'
        'المصدر: IslamHouse.com - https://islamhouse.com\n'
        'من «موسوعة المحتوى الإسلامي» (islamenc.com)، الإصدار $kHisnVersion:\n'
        '${[for (final l in kHisnMeanings.keys) hisnPageUrl(l)].join('\n')}\n'
        'بإذن مكتوب من فريق IslamHouse.com (٣١ كانون الأول ٢٠٢٦): الترجمة كما '
        'نُشرت دون تغيير، ومجانًا للمستخدم. تُحذف أرقام الحواشي فقط.\n'
        'Hisn al-Muslim translations from IslamHouse.com, via the Islamic '
        'Content Encyclopedia (islamenc.com), version $kHisnVersion, shown as '
        'published, with written permission.',
      );
      // أحمد ٣١ ك١: «اي ضيفها» (أحاديث «كيف حال قلبك» المضافة)
      yield const LicenseEntryWithLineBreaks(
        ['موسوعة الأحاديث النبوية - موسوعة المحتوى الإسلامي'],
        'أحاديث «كيف حال قلبك» المضافة: نص الحديث وتخريجه ودرجته (صحيح أو '
        'حسن) كما في «موسوعة الأحاديث النبوية»، من «موسوعة المحتوى الإسلامي».\n'
        'المصدر: https://islamenc.com/ar/enc/101\n'
        'وتحت كل حديث رابط صفحته. بلا تغيير في النص.\n'
        'Hadith text, takhreej and grade from the Encyclopedia of Translated '
        'Prophetic Hadiths, via the Islamic Content Encyclopedia (islamenc.com).',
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
