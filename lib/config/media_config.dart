/// ============================================================
///  مصادر الصوت والتفسير والترجمات  —  كلها مجانية ومسموح استخدامها
/// ============================================================
///
/// هنا تكدر تضيف قارئ أو مؤذن أو لغة ترجمة بسطر واحد.
///
/// المصادر:
///  - التلاوات والإذاعات وبث الحرمين: mp3quran.net (واجهة مجانية بدون مفتاح)
///  - التفسير والترجمات: alquran.cloud (مجانية بدون مفتاح، ونذكر اسم المترجم)
///  - حقوق التلاوات تبقى للقرّاء، وحقوق الترجمات للمترجمين.
///    التطبيق مجاني وبدون إعلانات، فما نبيع أي شي من هذا.
class MediaConfig {
  MediaConfig._();

  // ---------------- التلاوات والإذاعات ----------------
  static const String mp3QuranApi = 'https://mp3quran.net/api/v3';

  /// القرّاء من العراق (حسب رقمهم بموقع mp3quran.net).
  /// تأكدنا من بلد كل واحد منهم. لإضافة قارئ: حط رقمه هنا.
  static const List<int> iraqReciterIds = [
    127, // مصطفى رعد العزاوي
    38, // شيرزاد عبدالرحمن طاهر
    209, // وشيار حيدر اربيلي
    221, // رعد محمد الكردي
    268, // بيشه وا قادر الكردي
  ];

  /// قرّاء مشهورون يطلعون بأول القائمة (نبحث عنهم بالاسم)
  static const List<String> featuredReciterNames = [
    'عبدالباسط عبدالصمد',
    'محمد صديق المنشاوي',
    'محمود خليل الحصري',
    'مشاري العفاسي',
    'عبدالرحمن السديس',
    'سعود الشريم',
    'ماهر المعيقلي',
    'سعد الغامدي',
    'ياسر الدوسري',
    'أحمد بن علي العجمي',
    'ناصر القطامي',
    'محمد أيوب',
    'محمود علي البنا',
    'مصطفى إسماعيل',
    'محمد جبريل',
    'إدريس أبكر',
  ];

  // ---------------- التفسير والترجمات ----------------
  static const String quranTextApi = 'https://api.alquran.cloud/v1';

  /// التفاسير (عربي)
  static const List<TextEdition> tafsirs = [
    TextEdition(
      'ar.muyassar',
      'التفسير الميسر',
      'Al-Muyassar (Arabic)',
      'ar',
      'مجمع الملك فهد لطباعة المصحف الشريف',
    ),
    TextEdition(
      'ar.jalalayn',
      'تفسير الجلالين',
      'Al-Jalalayn (Arabic)',
      'ar',
      'جلال الدين المحلي وجلال الدين السيوطي',
    ),
  ];

  /// ترجمات معاني القرآن. لإضافة لغة: أضف سطر بنفس الشكل.
  /// (الرمز من قائمة alquran.cloud/api/edition)
  static const List<TextEdition> translations = [
    TextEdition(
      'en.sahih',
      'الإنكليزية',
      'English',
      'en',
      'Saheeh International',
    ),
    TextEdition(
      'ur.jalandhry',
      'الأردية',
      'Urdu',
      'ur',
      'Fateh Muhammad Jalandhry',
    ),
    TextEdition('tr.diyanet', 'التركية', 'Türkçe', 'tr', 'Diyanet İşleri'),
    TextEdition('ku.asan', 'الكردية', 'Kurdî', 'ku', 'Burhan Muhammad-Amin'),
    TextEdition(
      'fr.hamidullah',
      'الفرنسية',
      'Français',
      'fr',
      'Muhammad Hamidullah',
    ),
    TextEdition(
      'id.indonesian',
      'الإندونيسية',
      'Bahasa Indonesia',
      'id',
      'Kementerian Agama RI',
    ),
  ];

  // ---------------- أصوات الأذان ----------------
  /// أصوات المؤذنين للتنبيه. أول واحد هو صوت تنبيه الجهاز العادي.
  /// حتى نضيف صوت مؤذن نحتاج تسجيل مسموح استخدامه واسم المؤذن مؤكد،
  /// ونحط الملف بـ android/app/src/main/res/raw/ بنفس الاسم [file].
  static const List<AdhanVoice> adhanVoices = [
    AdhanVoice('default', 'صوت تنبيه الجهاز', 'Device sound', null),
    // أذانات محفوظة داخل التطبيق: تشتغل من أول تشغيل بدون تنزيل.
    // الملفات تنزل من مصدرها وقت البناء بـ Codemagic (codemagic.yaml)
    // وتنحط بـ res/raw. رخصتها CC0 (تأكدنا من صفحة كل واحد).
    AdhanVoice(
      'calm',
      'أذان هادئ (داخل التطبيق)',
      'Calm adhan (built in)',
      'adhan_builtin',
    ),
    AdhanVoice(
      'fajr',
      'أذان الفجر، الحرم المكي (داخل التطبيق)',
      'Fajr adhan, Makkah (built in)',
      'adhan_fajr',
    ),
  ];

  /// الصوت الافتراضي للأذان: فجر بأذان الفجر، والباقي بالأذان الهادئ
  static String defaultPrayerSound(String prayerKey) =>
      prayerKey == 'fajr' ? 'adhan_fajr' : 'adhan_calm';

  // ---------------- أذانات تنزل بضغطة ----------------
  /// تسجيلات أذان رخصتها تسمح نستخدمها ونوزّعها (تأكدنا من صفحة كل واحد).
  /// تنزل من مصدرها مرة وحدة وتشتغل بعدها بدون نت.
  /// لإضافة أذان: سطر جديد بنفس الشكل، بس بعد ما نتأكد من رخصته.
  /// الاسم والبلد بس، بدون أي ذكر لمذهب.
  static const List<DownloadableAdhan> downloadableAdhans = [
    DownloadableAdhan(
      id: 'makkah_mp3',
      nameAr: 'أذان الحرم المكي',
      nameEn: 'Masjid al-Haram, Makkah',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      url:
          'https://archive.org/download/MakkahAzan-ramadan/MakkahAzan-ramadan.mp3',
      sizeMb: 4.5,
      minutes: '4:43',
      credit: 'haramainstaff / Internet Archive',
      license: 'CC0 1.0',
      sourcePage: 'https://archive.org/details/MakkahAzan-ramadan',
    ),
    DownloadableAdhan(
      id: 'makkah_fajr',
      nameAr: 'أذان الفجر، الحرم المكي',
      nameEn: 'Fajr adhan, Masjid al-Haram',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      url:
          'https://archive.org/download/28MayFajrAdhanMakkah/28MayFajrAdhanMakkah.mp3',
      sizeMb: 4.7,
      minutes: '4:54',
      credit: 'forrecordings / Internet Archive',
      license: 'CC0 1.0',
      sourcePage: 'https://archive.org/details/28MayFajrAdhanMakkah',
    ),
    DownloadableAdhan(
      id: 'klcc',
      nameAr: 'أذان جامع KLCC',
      nameEn: 'KLCC Mosque',
      countryAr: 'ماليزيا',
      countryEn: 'Malaysia',
      url: 'https://archive.org/download/AzanZhurMasjidKlcc/CallToPrayer.mp3',
      sizeMb: 1.8,
      minutes: '3:07',
      credit: 'bryceroni / Internet Archive',
      license: 'CC0 1.0',
      sourcePage: 'https://archive.org/details/AzanZhurMasjidKlcc',
    ),
    DownloadableAdhan(
      id: 'asim_javed',
      nameAr: 'أذان عاصم جاويد',
      nameEn: 'Asim Javed',
      countryAr: null,
      countryEn: null,
      url:
          'https://archive.org/download/icr-friday-prayer-1st-adhan-17th-may-2024-9th-dhul-qadah-1445-by-asim-javed/ICR_Friday_Prayer_1st_Adhan_17th_May_2024_9th_Dhul_Qadah_1445_by_Asim_Javed.mp3',
      sizeMb: 2.1,
      minutes: '3:40',
      credit: 'Asim Javed / Internet Archive',
      license: 'CC0 1.0',
      sourcePage:
          'https://archive.org/details/icr-friday-prayer-1st-adhan-17th-may-2024-9th-dhul-qadah-1445-by-asim-javed',
    ),
    DownloadableAdhan(
      id: 'commons_calm',
      nameAr: 'أذان بصوت هادئ',
      nameEn: 'Calm adhan',
      countryAr: null,
      countryEn: null,
      url:
          'https://upload.wikimedia.org/wikipedia/commons/b/b0/Beautiful_adhan.ogg',
      sizeMb: 1.2,
      minutes: '2:34',
      credit: 'Adam-synagda / Wikimedia Commons',
      license: 'CC0 1.0',
      sourcePage: 'https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg',
    ),
    DownloadableAdhan(
      id: 'commons_azan',
      nameAr: 'أذان كامل',
      nameEn: 'Full adhan',
      countryAr: null,
      countryEn: null,
      url: 'https://upload.wikimedia.org/wikipedia/commons/8/86/Azan.ogg',
      sizeMb: 1.5,
      minutes: '3:03',
      credit: 'Andrewler / Wikimedia Commons',
      license: 'CC BY-SA 4.0',
      sourcePage: 'https://commons.wikimedia.org/wiki/File:Azan.ogg',
    ),
  ];

  static DownloadableAdhan? downloadableAdhan(String id) {
    for (final a in downloadableAdhans) {
      if (a.id == id) return a;
    }
    return null;
  }
}

/// أذان ينزل من مصدره بضغطة (مع اسم اللي سجّله ورخصته)
class DownloadableAdhan {
  final String id;
  final String nameAr;
  final String nameEn;

  /// البلد (null إذا المصدر ما ذكره)
  final String? countryAr;
  final String? countryEn;
  final String url;
  final double sizeMb;
  final String minutes;
  final String credit;
  final String license;
  final String sourcePage;
  const DownloadableAdhan({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.countryAr,
    required this.countryEn,
    required this.url,
    required this.sizeMb,
    required this.minutes,
    required this.credit,
    required this.license,
    required this.sourcePage,
  });

  /// رقمه بقائمة الأصوات
  String get soundId => 'dl_$id';

  String title(bool ar) {
    final n = ar ? nameAr : nameEn;
    final c = ar ? countryAr : countryEn;
    return c == null ? n : '$n، $c';
  }
}

/// نسخة نص (تفسير أو ترجمة) من alquran.cloud
class TextEdition {
  final String id;
  final String nameAr;
  final String nameEn;
  final String lang;
  final String author;
  const TextEdition(
    this.id,
    this.nameAr,
    this.nameEn,
    this.lang,
    this.author, {
    bool? rtl,
  }) : _rtl = rtl;
  final bool? _rtl;

  /// اتجاه الكتابة لهاي اللغة
  bool get isRtl =>
      _rtl ??
      const [
        'ar',
        'ur',
        'ku',
        'fa',
        'ps',
        'dv',
        'sd',
        'ug',
        'he',
      ].contains(lang);
}

/// صوت أذان
class AdhanVoice {
  final String id;
  final String nameAr;
  final String nameEn;

  /// اسم ملف الصوت بدون امتداد (null = صوت الجهاز)
  final String? file;
  const AdhanVoice(this.id, this.nameAr, this.nameEn, this.file);
}
