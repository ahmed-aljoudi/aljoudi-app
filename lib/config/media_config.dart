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
    // أحمد ٣١ ك١: «اوك ضيفها كل شي»: ترجمة لكل لغة واجهة باقية، من QuranEnc
    // بنفس الشروط (بلا تعديل، المصدر ورقم الإصدار، التحديث لآخر إصدار)
    TextEdition(
      'qenc:persian_ih',
      'الفارسية',
      'فارسی',
      'fa',
      'Persian Translation - Rowwad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:malay_basumayyah',
      'الملايوية',
      'Bahasa Melayu',
      'ms',
      'Malay Translation - Abdullah Basmeih (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:bengali_rwwad',
      'البنغالية',
      'বাংলা',
      'bn',
      'Bengali Translation - Rowwad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:hindi_omari',
      'الهندية',
      'हिन्दी',
      'hi',
      'Hindi Translation - Azizul Haq Al-Omari (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:german_bubenheim',
      'الألمانية (بوبنهايم)',
      'Deutsch (Bubenheim)',
      'de',
      'German Translation - Frank Bubenheim (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:german_rwwad',
      'الألمانية (مركز رواد)',
      'Deutsch (Rowwad)',
      'de',
      'German Translation - Rowwad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:spanish_garcia',
      'الإسبانية (عيسى غارسيا)',
      'Español (Isa García)',
      'es',
      'Spanish Translation - Isa Garcia (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:spanish_montada_eu',
      'الإسبانية (مركز نور الدولي)',
      'Español (Noor International)',
      'es',
      'Spanish Translation - Noor International Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:russian_aboadel',
      'الروسية',
      'Русский',
      'ru',
      'Russian Translation - Abu Adel (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:somali_yacob',
      'الصومالية',
      'Soomaali',
      'so',
      'Somali Translation - Abdullah Hasan Yaqoub (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:hausa_gummi',
      'الهوسا',
      'Hausa',
      'ha',
      'Hausa Translation - Abu Bakr Jumi (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:swahili_barawani',
      'السواحلية (البرواني)',
      'Kiswahili (Al-Barwani)',
      'sw',
      'Swahili Translation - Ali Mohsin Al-Barwani (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:swahili_rwwad',
      'السواحلية (مركز رواد)',
      'Kiswahili (Rowwad)',
      'sw',
      'Swahili Translation - Rowad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:portuguese_nasr',
      'البرتغالية',
      'Português',
      'pt',
      'Portuguese Translation - Helmi Nasr (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:chinese_makin',
      'الصينية (محمد مكين)',
      '中文 (马坚)',
      'zh',
      'Chinese Translation - Muhammad Makeen (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:chinese_suliman',
      'الصينية (محمد سليمان)',
      '中文 (Suleiman)',
      'zh',
      'Chinese Translation - Muhammad Suleiman (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:uzbek_mansour',
      'الأوزبكية (علاء الدين منصور)',
      'Oʻzbekcha (Mansour)',
      'uz',
      'Uzbek Translation - Alaauddin Mansour (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:uzbek_rwwad',
      'الأوزبكية (مركز رواد)',
      'Oʻzbekcha (Rowwad)',
      'uz',
      'Uzbek Translation - Rowwad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:pashto_rwwad',
      'البشتو',
      'پښتو',
      'ps',
      'Pashto Translation - Rowwad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:azeri_musayev',
      'الأذربيجانية',
      'Azərbaycanca',
      'az',
      'Azerbaijani Translation - Ali Khan Musayev (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:malayalam_kunhi',
      'المالايالامية',
      'മലയാളം',
      'ml',
      'Malayalam Translation - Abdul Hamid Haidar and Kunhi Muhammad (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:tamil_baqavi',
      'التاميلية (عبد الحميد الباقوي)',
      'தமிழ் (Baqavi)',
      'ta',
      'Tamil Translation - Abdulhamid Baqawi (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:tamil_omar',
      'التاميلية (عمر شريف)',
      'தமிழ் (Omar Sharif)',
      'ta',
      'Tamil Translation - Omar Sharif (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:albanian_nahi',
      'الألبانية (حسن ناهي)',
      'Shqip (Hassan Nahi)',
      'sq',
      'Albanian Translation - Hassan Nahi (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:albanian_rwwad',
      'الألبانية (مركز رواد)',
      'Shqip (Rowwad)',
      'sq',
      'Albanian Translation - Rowwad Translation Center (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:bosnian_mihanovich',
      'البوسنية (محمد مهانوفيتش)',
      'Bosanski (Mehanović)',
      'bs',
      'Bosnian Translation - Muhammad Mahanovic (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:bosnian_rwwad',
      'البوسنية (مركز رواد)',
      'Bosanski (Rowwad)',
      'bs',
      'Bosnian Translation - Rowwad Translation Centre (QuranEnc.com)',
    ),
    TextEdition(
      'qenc:italian_rwwad',
      'الإيطالية',
      'Italiano',
      'it',
      'Italian Translation - Rowwad Translation Center (QuranEnc.com)',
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
    // أحمد ١ ك٢ ٢٠٢٧ («رقم ٣ اذان الفجر»): أذان الفجر الأساسي. داخل التطبيق
    // من أول تنزيل (ينزل وقت البناء من تنزيلات المستودع adhan-licensed-v1)،
    // CC BY 3.0، مقصوص ومنظّف من Athaan.org. انشال من قائمة التنزيل حتى ما يتكرر.
    AdhanVoice(
      'fajr_iant',
      'أذان الفجر، مسجد IANT (أمريكا)',
      'Fajr adhan, IANT mosque (USA)',
      'adhan_fajr_iant',
    ),
    // أحمد ١ ك٢ ٢٠٢٧ («رقم ١»): التكبير الرسمي «الله أكبر الله أكبر» بس،
    // مقصوص من أول أذان محمد رياض الجبوري (بيات) لحد أول نَفَس، CC BY 3.0.
    // الملف بالمستودع نفسه (res/raw/adhan_takbeer.wav، ١٤٫٧ ثانية).
    // بدّل التكبير القديم اللي جان ينقص من «أذان هادئ» داخل الموبايل.
    AdhanVoice(
      'takbeer',
      'تكبير: الله أكبر الله أكبر (محمد رياض الجبوري، العراق)',
      'Takbeer: Allahu akbar, Allahu akbar (Mohammed Riyadh Al-Jubouri, Iraq)',
      'adhan_takbeer',
    ),
  ];

  /// الصوت الأساسي لكل واحد ينزّل التطبيق جديد (أحمد ١ ك٢ ٢٠٢٧): الفجر بأذان
  /// مسجد IANT، وباقي الصلوات التكبير الرسمي (الجبوري)، حسب كلامه «التكبير».
  /// نغمة الجرس و«أذان هادئ» صاروا اختياريين بس.
  /// (إذا الملف ما موجود بالنسخة: فجر الحرم، وبعدين صوت الجهاز.)
  static String defaultPrayerSound(String prayerKey) =>
      prayerKey == 'fajr' ? 'adhan_fajr_iant' : 'adhan_takbeer';

  // ---------------- أذانات تنزل بضغطة ----------------
  /// تسجيلات أذان تنزل من مصدرها مرة وحدة وتشتغل بعدها بدون نت.
  /// ما نخلي ملف الصوت بالمستودع: الموبايل ينزله من مصدره وقت يختاره.
  /// لإضافة أذان: سطر DownloadableAdhan بس بعد ما نتأكد من رخصته بصفحته،
  /// الاسم والبلد بس، بدون أي ذكر لمذهب.
  /// ١٨ كانون الأول ٢٠٢٦: تأكدنا من رخصة هذول بصفحة كل ملف بويكيميديا.
  /// ماكو أذان عراقي برخصة مفتوحة لحد هسه (ينتظر موافقة إسلام ويب أو
  /// مؤذن يوقّع موافقة).
  /// ١.١٥.١ (أحمد ٢٦ ك١: «شيلهم لاتخليهم خلي فقط تنزيل من الهاتف»):
  /// «أذان عاقب عزيز» و«أذان طويل» انشالوا، والقائمة فاضية لحد ما يجي أذان
  /// بإذن صاحبه ويسمعه أحمد. اللي نزّلهم من قبل ينمسحون من جهازه
  /// (removedDownloadIds) ويرجع اختياره للأذان الافتراضي.
  /// ٢٧ ك١ ٢٠٢٦: المهندس أحمد سمع العشرة واحد واحد وقال «اعتمده» لكل واحد،
  /// وبعدها الحادي عشر (مصطفى باش، الفجر).
  /// رخصتها CC BY 3.0 (تأكدنا من صفحة كل فيديو بيوتيوب)، والنسخة اللي سمعها
  /// هي نسخة Athaan.org (مقصوصة ومنظّفة). الملفات نفسها مرفوعة على صفحة
  /// تنزيلات المستودع (adhan-licensed-v1)، والموبايل ينزلها بس لما يختارها.
  /// أحمد خلف ونورين صديق ما يريدهم: لا تنضاف.
  static const List<DownloadableAdhan> downloadableAdhans = [
    DownloadableAdhan(
      id: 'jubouri_bayat',
      nameAr: 'محمد رياض الجبوري (بيات)',
      nameEn: 'Mohammed Riyadh Al-Jubouri (Bayat)',
      countryAr: 'العراق',
      countryEn: 'Iraq',
      url: '$_licensedAdhanBase/jubouri_bayat.mp3',
      sizeMb: 4.3,
      minutes: '3:46',
      credit:
          'Mohammed Riyadh Al-Jubouri, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=84G8m00HLzw',
    ),
    DownloadableAdhan(
      id: 'jubouri_saba',
      nameAr: 'محمد رياض الجبوري (صبا)',
      nameEn: 'Mohammed Riyadh Al-Jubouri (Saba)',
      countryAr: 'العراق',
      countryEn: 'Iraq',
      url: '$_licensedAdhanBase/jubouri_saba.mp3',
      sizeMb: 4.4,
      minutes: '3:51',
      credit:
          'Mohammed Riyadh Al-Jubouri, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=lYZ2ESQjrDA',
    ),
    DownloadableAdhan(
      id: 'jubouri_hijazi',
      nameAr: 'محمد رياض الجبوري (حجازي)',
      nameEn: 'Mohammed Riyadh Al-Jubouri (Hijazi)',
      countryAr: 'العراق',
      countryEn: 'Iraq',
      url: '$_licensedAdhanBase/jubouri_hijazi.mp3',
      sizeMb: 3.9,
      minutes: '3:27',
      credit:
          'Mohammed Riyadh Al-Jubouri, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=Jav8ZOoyMT8',
    ),
    DownloadableAdhan(
      id: 'amin_lami',
      nameAr: 'محمد أمين (لامي)',
      nameEn: 'Mohammed Amin (Lami)',
      countryAr: null,
      countryEn: null,
      url: '$_licensedAdhanBase/amin_lami.mp3',
      sizeMb: 3.2,
      minutes: '2:48',
      credit: 'Mohammed Amin, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=g0tZ3YJL694',
    ),
    DownloadableAdhan(
      id: 'amin_fajr',
      nameAr: 'محمد أمين (الفجر)',
      nameEn: 'Mohammed Amin (Fajr)',
      countryAr: null,
      countryEn: null,
      url: '$_licensedAdhanBase/amin_fajr.mp3',
      sizeMb: 3.2,
      minutes: '2:46',
      credit: 'Mohammed Amin, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=51Alg40pXgc',
    ),
    DownloadableAdhan(
      id: 'bellaha',
      nameAr: 'عمار بلحاحة',
      nameEn: 'Amar Bellaha',
      countryAr: 'المغرب',
      countryEn: 'Morocco',
      url: '$_licensedAdhanBase/bellaha.mp3',
      sizeMb: 2.9,
      minutes: '2:34',
      credit:
          'Amar Bellaha (MCC East Bay), edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=dbcCOtyKPQU',
    ),
    DownloadableAdhan(
      id: 'bajwa_fajr',
      nameAr: 'شاهد باجوا (الفجر)',
      nameEn: 'Shahid Bajwa (Fajr)',
      countryAr: 'أمريكا',
      countryEn: 'USA',
      url: '$_licensedAdhanBase/bajwa_fajr.mp3',
      sizeMb: 3.6,
      minutes: '3:08',
      credit: 'Shahid Bajwa, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=6TmruRy6YdM',
    ),
    DownloadableAdhan(
      id: 'djazuli_fajr',
      nameAr: 'جزولي (الفجر)',
      nameEn: 'Djazuli (Fajr)',
      countryAr: 'إندونيسيا',
      countryEn: 'Indonesia',
      url: '$_licensedAdhanBase/djazuli_fajr.mp3',
      sizeMb: 4.0,
      minutes: '3:29',
      credit:
          'Djazuli (filmed by Agung Ilmiawan), edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=OMNqU8jxpkU',
    ),
    DownloadableAdhan(
      id: 'izberbash',
      nameAr: 'مؤذن المسجد المركزي في إزبرباش',
      nameEn: 'Izberbash Central Mosque muezzin',
      countryAr: 'داغستان',
      countryEn: 'Dagestan',
      url: '$_licensedAdhanBase/izberbash.mp3',
      sizeMb: 3.0,
      minutes: '2:35',
      credit:
          'Izberbash Central Mosque, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=2Ap1oQU6DIg',
    ),
    DownloadableAdhan(
      id: 'bas_fajr',
      nameAr: 'مصطفى باش (الفجر)',
      nameEn: 'Mustafa Bas (Fajr)',
      countryAr: 'تركيا',
      countryEn: 'Turkey',
      url: '$_licensedAdhanBase/bas_fajr.mp3',
      sizeMb: 5.8,
      minutes: '5:04',
      credit: 'Mustafa Baş, edited (trimmed and cleaned) by Athaan.org',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=9Mky8PHCBi8',
    ),
    // ٢٧ ك١: أحمد طلبه وأرسل الملف بنفسه من القناة الرسمية الموثّقة.
    DownloadableAdhan(
      id: 'qatami',
      nameAr: 'ناصر القطامي',
      nameEn: 'Nasser Al-Qatami',
      countryAr: 'السعودية',
      countryEn: 'Saudi Arabia',
      url: '$_licensedAdhanBase/qatami.mp3',
      sizeMb: 3.3,
      minutes: '2:52',
      credit: 'Nasser Al-Qatami (official YouTube channel @Alqtami)',
      license: 'CC BY 3.0',
      sourcePage: 'https://www.youtube.com/watch?v=tANcNdcM2VE',
    ),
  ];

  static const _licensedAdhanBase =
      'https://github.com/ahmed-aljoudi/aljoudi-app/releases/download/adhan-licensed-v1';

  /// أذانات تنزيل انشالت: تنمسح نسختها من الجهاز مرة وحدة
  static const List<String> removedDownloadIds = [
    'dl_aaqib_azeez',
    'dl_azan_long',
    // صار داخل التطبيق (أذان الفجر الأساسي)، فنسخته المنزّلة تنمسح
    'dl_iant_fajr',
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
