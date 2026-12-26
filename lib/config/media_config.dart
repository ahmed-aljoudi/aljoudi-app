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
    'أحمد النفيس',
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

  /// التفاسير (عربي). «الميسر» مخفي لحد ما يرد مجمع الملك فهد على طلب الإذن،
  /// و«المختصر» هو الأصلي (أحمد ٢٦ ك١ البند ٤: «موافق»).
  static const List<TextEdition> tafsirs = [
    TextEdition(
      'ar.jalalayn',
      'تفسير الجلالين',
      'Al-Jalalayn (Arabic)',
      'ar',
      'جلال الدين المحلي وجلال الدين السيوطي',
    ),
  ];

  /// ترجمات معاني القرآن، كلها من QuranEnc.com (موسوعة القرآن الكريم):
  /// يسمحون بالنشر بالتطبيقات بشروطهم (بدون تعديل، ونذكر المصدر والإصدار،
  /// ونحدّث لآخر إصدار). التركية والفرنسية ترجمتين للاختيار.
  /// (أحمد ٢٦ ك١ البند ٣: «موافق»؛ قبلها كانت من alquran.cloud)
  static const List<TextEdition> translations = [
    TextEdition(
      'qenc:english_saheeh',
      'الإنكليزية',
      'English',
      'en',
      'English Translation - Noor International Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:urdu_junagarhi',
      'الأردية',
      'اردو',
      'ur',
      'Urdu Translation - Muhammad Junagarhi (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:turkish_shaban',
      'التركية (شعبان بريتش)',
      'Türkçe (Shaaban British)',
      'tr',
      'Turkish Translation - Shaaban British (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:turkish_shahin',
      'التركية (د. علي أوزك وآخرون)',
      'Türkçe (Dr. Ali Ozek and others)',
      'tr',
      'Turkish Translation - Dr. Ali Ozek and others (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:kurdish_bamoki',
      'الكردية (السورانية)',
      'کوردی',
      'ku',
      'Kurdish Translation - Muhammad Salih Bamoki (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:french_rashid',
      'الفرنسية (رشيد معاش)',
      'Français (Rachid Maach)',
      'fr',
      'French Translation - Rachid Maach (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:french_montada',
      'الفرنسية (مركز نور الدولي)',
      'Français (Noor International Center)',
      'fr',
      'French translation - Noor International Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:indonesian_affairs',
      'الإندونيسية',
      'Bahasa Indonesia',
      'id',
      'Indonesian Translation - Ministry of Religious Affairs (QuranEnc.com)',
    ),
  ];

  // ---------------- أصوات الأذان ----------------
  /// أصوات الأذان الجاهزة داخل التطبيق.
  /// ١٧ كانون الأول ٢٠٢٦: المهندس أحمد طلب نشيل المؤذنين القدام، بعدين لكه
  /// التطبيق بلا أذان وطلب يكون أكو أذان دائماً. فرجعنا أذانين بس داخل
  /// التطبيق رخصتهم CC0 (مسموح نوزّعهم للكل)، حتى يكون أكو أذان من أول تشغيل.
  /// تسجيلاته هو من إسلام ويب (حقوقها محفوظة) تنضاف هنا بس بعد موافقتهم،
  /// ولحد ذاك الوقت يضيفها بموبايله من "إضافة أذان من ملف" (يكدر يختار كلها مرة وحدة).
  /// لإضافة صوت: الملف بـ android/app/src/main/res/raw/ بنفس الاسم [file].
  static const List<AdhanVoice> adhanVoices = [
    AdhanVoice('default', 'صوت تنبيه الجهاز', 'Device sound', null),
    // الملفات تنزل من مصدرها وقت البناء بـ Codemagic (codemagic.yaml)
    // وتنحط بـ res/raw. رخصتها CC0 (تأكدنا من صفحة كل واحد).
    AdhanVoice('calm', 'أذان هادئ', 'Calm adhan', 'adhan_builtin'),
    AdhanVoice(
      'fajr',
      'أذان الفجر، الحرم المكي',
      'Fajr adhan, Makkah',
      'adhan_fajr',
    ),
  ];

  /// الصوت الافتراضي للأذان: فجر بأذان الفجر، والباقي بالأذان الهادئ.
  /// (إذا الملف ما موجود بالنسخة، التطبيق يرجع لصوت الجهاز وحده.)
  static String defaultPrayerSound(String prayerKey) =>
      prayerKey == 'fajr' ? 'adhan_fajr' : 'adhan_calm';

  // ---------------- أذانات تنزل بضغطة ----------------
  /// تسجيلات أذان تنزل من مصدرها مرة وحدة وتشتغل بعدها بدون نت.
  /// ما نخلي ملف الصوت بالمستودع: الموبايل ينزله من مصدره وقت يختاره.
  /// لإضافة أذان: سطر DownloadableAdhan بس بعد ما نتأكد من رخصته بصفحته،
  /// الاسم والبلد بس، بدون أي ذكر لمذهب.
  /// ١٨ كانون الأول ٢٠٢٦: تأكدنا من رخصة هذول بصفحة كل ملف بويكيميديا.
  /// ماكو أذان عراقي برخصة مفتوحة لحد هسه (ينتظر موافقة إسلام ويب أو
  /// مؤذن يوقّع موافقة).
  static const List<DownloadableAdhan> downloadableAdhans = [
    DownloadableAdhan(
      id: 'aaqib_azeez',
      nameAr: 'أذان عاقب عزيز',
      nameEn: 'Adhan by Aaqib Azeez',
      countryAr: null,
      countryEn: null,
      url:
          'https://upload.wikimedia.org/wikipedia/commons/7/7d/The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3',
      sizeMb: 1.4,
      minutes: '1:27',
      credit: 'Aaqib Azeez (uploaded by Atcovi)',
      license: 'CC0 1.0',
      sourcePage:
          'https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3',
    ),
    DownloadableAdhan(
      id: 'azan_long',
      nameAr: 'أذان طويل',
      nameEn: 'Long adhan',
      countryAr: null,
      countryEn: null,
      url: 'https://upload.wikimedia.org/wikipedia/commons/8/86/Azan.ogg',
      sizeMb: 1.4,
      minutes: '3:03',
      credit: 'Andrewler, Wikimedia Commons',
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
