import 'media_config.dart';

/// المكتبة: كتب السيرة والحديث والتفاسير الإضافية.
/// كلها نصوص قديمة مسموح نشرها (مؤلفينها متوفين من زمان)،
/// وتنجاب من النت لما تفتحها وتنحفظ على الموبايل.
/// لإضافة كتاب: أضف سطر بنفس الشكل.
class LibraryConfig {
  LibraryConfig._();

  // ---------------- الكتب (من ويكي مصدر) ----------------
  static const String wikiApi = 'https://ar.wikisource.org/w/api.php';
  static const String wikiCredit =
      'ويكي مصدر (Wikisource) — نصوص الملكية العامة، رخصة CC BY-SA';

  static const List<LibraryBook> seerah = [
    LibraryBook(
      id: 'ibn_hisham',
      nameAr: 'السيرة النبوية (سيرة ابن هشام)',
      nameEn: 'The Prophetic Biography (Ibn Hisham)',
      authorAr: 'ابن هشام (ت ٢١٨ هـ)',
      authorEn: 'Ibn Hisham (d. 218 AH)',
      prefix: 'سيرة ابن هشام',
      start: ['سيرة ابن هشام', 'سيرة ابن هشام/المجلد الأول'],
    ),
    LibraryBook(
      id: 'zad_almaad',
      nameAr: 'زاد المعاد في هدي خير العباد',
      nameEn: 'Zad al-Maad',
      authorAr: 'ابن قيم الجوزية (ت ٧٥١ هـ)',
      authorEn: 'Ibn al-Qayyim (d. 751 AH)',
      prefix: 'زاد المعاد',
      start: ['زاد المعاد/فهرس', 'زاد المعاد في هدي خير العباد'],
    ),
    LibraryBook(
      id: 'bidaya',
      nameAr: 'البداية والنهاية',
      nameEn: 'Al-Bidaya wa al-Nihaya',
      authorAr: 'ابن كثير (ت ٧٧٤ هـ)',
      authorEn: 'Ibn Kathir (d. 774 AH)',
      prefix: 'البداية والنهاية',
      start: ['البداية والنهاية', 'البداية والنهاية/الجزء الأول'],
    ),
  ];

  static const List<LibraryBook> books = [
    LibraryBook(
      id: 'riyad',
      nameAr: 'رياض الصالحين',
      nameEn: 'Riyad as-Salihin',
      authorAr: 'النووي (ت ٦٧٦ هـ)',
      authorEn: 'An-Nawawi (d. 676 AH)',
      prefix: 'رياض الصالحين',
      start: ['رياض الصالحين', 'رياض الصالحين/الصفحة الأولى'],
    ),
    LibraryBook(
      id: 'bukhari',
      nameAr: 'صحيح البخاري',
      nameEn: 'Sahih al-Bukhari',
      authorAr: 'البخاري (ت ٢٥٦ هـ)',
      authorEn: 'Al-Bukhari (d. 256 AH)',
      prefix: 'صحيح البخاري',
      start: ['صحيح البخاري'],
    ),
    LibraryBook(
      id: 'daa_dawaa',
      nameAr: 'الداء والدواء (الجواب الكافي)',
      nameEn: 'Al-Daa wal-Dawaa (Al-Jawab al-Kafi)',
      authorAr: 'ابن قيم الجوزية (ت ٧٥١ هـ)',
      authorEn: 'Ibn al-Qayyim (d. 751 AH)',
      prefix: 'الجواب الكافي لمن سأل عن الدواء الشافي',
      start: ['الجواب الكافي لمن سأل عن الدواء الشافي'],
    ),
    LibraryBook(
      id: 'hisn',
      nameAr: 'حصن المسلم',
      nameEn: 'Fortress of the Muslim',
      authorAr: 'سعيد بن علي بن وهف القحطاني',
      authorEn: "Sa'id al-Qahtani",
      prefix: 'حصن المسلم',
      start: ['حصن المسلم'],
    ),
  ];

  static List<LibraryBook> get allBooks => [...seerah, ...books];

  // ---------------- التفاسير الإضافية ----------------
  /// مصدر النص: مشروع tafsir_api (رخصة MIT) المأخوذ من مكتبة QUL.
  static const String tafsirApi =
      'https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir';
  static const String tafsirPrefix = 'lib:';

  /// التفاسير الكبيرة: تنزل سورة سورة لما تفتحها
  static const Set<String> bigTafsirs = {
    'lib:ar-tafsir-al-tabari',
    'lib:ar-tafseer-al-qurtubi',
    'lib:ar-tafsir-ibn-kathir',
    'lib:tafsir-al-razi',
    'lib:tafsir-al-alusi',
    'lib:al-bahr-al-muhit',
    'lib:al-durr-al-manthur',
    'lib:tafsir-ibn-abi-hatim',
    'lib:nazam-al-durar-al-biqa-i',
    'lib:al-lubab-fi-ulum-al-kitab',
  };

  static TextEdition _t(String slug, String ar, String en, String author) =>
      TextEdition('$tafsirPrefix$slug', ar, en, 'ar', author);

  // ---------------- QuranEnc.com (موسوعة القرآن الكريم) ----------------
  /// يسمحون بالنشر بالتطبيقات بدون إذن مسبق بشروط: بدون تعديل، ونذكر المصدر
  /// ورقم الإصدار، ونحدّث لآخر إصدار، وبدون إعلانات غير لائقة.
  static const String qencApi = 'https://quranenc.com/api/v1';
  static const String qencPrefix = 'qenc:';

  /// سطر المصدر بالضبط مثل ما طلب مركز تفسير بموافقته (٢٤ ك١ 2026):
  /// النص بدون أي تغيير، ويا اسم المركز ورقم الإصدار، ونتبع تحديثاتهم
  static const String mukhtasarCredit =
      'المختصر في تفسير القرآن الكريم – مركز تفسير للدراسات القرآنية '
      '(عبر QuranEnc.com)';

  static const TextEdition mukhtasar = TextEdition(
    '${qencPrefix}arabic_mokhtasar',
    'المختصر في تفسير القرآن الكريم',
    'Al-Mukhtasar (Concise Tafsir)',
    'ar',
    mukhtasarCredit,
  );

  /// التفاسير المشهورة أول شي، بعدين النادرة
  static final List<TextEdition> tafsirs = [
    mukhtasar,
    _t(
      'ar-tafsir-ibn-kathir',
      'تفسير ابن كثير',
      'Tafsir Ibn Kathir',
      'ابن كثير (ت ٧٧٤ هـ)',
    ),
    _t(
      'ar-tafseer-al-saddi',
      'تفسير السعدي',
      'Tafsir As-Saadi',
      'عبد الرحمن السعدي (ت ١٣٧٦ هـ)',
    ),
    _t(
      'ar-tafsir-al-tabari',
      'تفسير الطبري',
      'Tafsir al-Tabari',
      'ابن جرير الطبري (ت ٣١٠ هـ)',
    ),
    _t(
      'ar-tafseer-al-qurtubi',
      'تفسير القرطبي',
      'Tafsir al-Qurtubi',
      'القرطبي (ت ٦٧١ هـ)',
    ),
    _t(
      'ar-tafsir-al-baghawi',
      'تفسير البغوي',
      'Tafsir al-Baghawi',
      'البغوي (ت ٥١٦ هـ)',
    ),
    _t(
      'tafsir-al-baydawi',
      'تفسير البيضاوي',
      'Tafsir al-Baydawi',
      'البيضاوي (ت ٦٨٥ هـ)',
    ),
    _t(
      'tafsir-al-nasafi',
      'تفسير النسفي',
      'Tafsir al-Nasafi',
      'النسفي (ت ٧١٠ هـ)',
    ),
    _t(
      'tafsir-ibn-juzay',
      'التسهيل لعلوم التنزيل (ابن جزي)',
      'Tafsir Ibn Juzay',
      'ابن جزي الكلبي (ت ٧٤١ هـ)',
    ),
    _t(
      'fath-al-qadir-al-shawkani',
      'فتح القدير',
      'Fath al-Qadir',
      'الشوكاني (ت ١٢٥٠ هـ)',
    ),
    _t(
      'tafsir-al-razi',
      'مفاتيح الغيب (تفسير الرازي)',
      'Tafsir al-Razi',
      'فخر الدين الرازي (ت ٦٠٦ هـ)',
    ),
    _t(
      'tafsir-al-alusi',
      'روح المعاني (تفسير الألوسي)',
      'Tafsir al-Alusi',
      'الألوسي (ت ١٢٧٠ هـ)',
    ),
    _t(
      'tafsir-ibn-al-jawzi',
      'زاد المسير',
      'Zad al-Masir',
      'ابن الجوزي (ت ٥٩٧ هـ)',
    ),
    _t(
      'al-muharrar-al-wajiz-ibn-atiyyah',
      'المحرر الوجيز (ابن عطية)',
      'Al-Muharrar al-Wajiz',
      'ابن عطية (ت ٥٤٢ هـ)',
    ),
    _t(
      'tafsir-ibn-al-qayyim',
      'تفسير ابن القيم',
      'Tafsir Ibn al-Qayyim',
      'ابن قيم الجوزية (ت ٧٥١ هـ)',
    ),
    _t(
      'al-wajiz-wahidi',
      'الوجيز (الواحدي)',
      'Al-Wajiz (al-Wahidi)',
      'الواحدي (ت ٤٦٨ هـ)',
    ),
    _t(
      'tafsir-al-samarqandi',
      'بحر العلوم (السمرقندي)',
      'Tafsir al-Samarqandi',
      'أبو الليث السمرقندي (ت ٣٧٣ هـ)',
    ),
    _t(
      'tafsir-al-sam-ani',
      'تفسير السمعاني',
      'Tafsir al-Samani',
      'السمعاني (ت ٤٨٩ هـ)',
    ),
    _t(
      'tafsir-ibn-abi-zamanin',
      'تفسير ابن أبي زمنين',
      'Tafsir Ibn Abi Zamanin',
      'ابن أبي زمنين (ت ٣٩٩ هـ)',
    ),
    _t(
      'tafsir-al-mawardi',
      'النكت والعيون (الماوردي)',
      'Tafsir al-Mawardi',
      'الماوردي (ت ٤٥٠ هـ)',
    ),
    _t(
      'tafsir-makhi',
      'الهداية إلى بلوغ النهاية (مكي)',
      'Tafsir Makki',
      'مكي بن أبي طالب (ت ٤٣٧ هـ)',
    ),
    _t(
      'tafsir-abi-al-su-ood',
      'تفسير أبي السعود',
      'Tafsir Abi al-Suud',
      'أبو السعود (ت ٩٨٢ هـ)',
    ),
    _t(
      'ar-tafsir-al-tha-alibi',
      'الجواهر الحسان (الثعالبي)',
      "Tafsir al-Tha'alibi",
      'الثعالبي (ت ٨٧٥ هـ)',
    ),
    _t(
      'al-bahr-al-muhit',
      'البحر المحيط',
      'Al-Bahr al-Muhit',
      'أبو حيان الأندلسي (ت ٧٤٥ هـ)',
    ),
    _t(
      'al-durr-al-manthur',
      'الدر المنثور',
      'Al-Durr al-Manthur',
      'السيوطي (ت ٩١١ هـ)',
    ),
    _t(
      'tafsir-ibn-abi-hatim',
      'تفسير ابن أبي حاتم',
      'Tafsir Ibn Abi Hatim',
      'ابن أبي حاتم (ت ٣٢٧ هـ)',
    ),
    _t(
      'nazam-al-durar-al-biqa-i',
      'نظم الدرر (البقاعي)',
      'Nazm al-Durar',
      'البقاعي (ت ٨٨٥ هـ)',
    ),
    _t(
      'al-lubab-fi-ulum-al-kitab',
      'اللباب في علوم الكتاب',
      'Al-Lubab',
      'ابن عادل (ت ٧٧٥ هـ)',
    ),
    _t(
      'mahasin-al-ta-wil-al-qasimi',
      'محاسن التأويل (القاسمي)',
      'Mahasin al-Tawil',
      'جمال الدين القاسمي (ت ١٣٣٢ هـ)',
    ),
    _t(
      'ar-tafseer-tanwir-al-miqbas',
      'تنوير المقباس',
      'Tanwir al-Miqbas',
      'الفيروزآبادي (ت ٨١٧ هـ)',
    ),
  ];
}

class LibraryBook {
  final String id;
  final String nameAr;
  final String nameEn;
  final String authorAr;
  final String authorEn;

  /// بداية عنوان صفحات الكتاب بويكي مصدر (الفصول تحته بـ /)
  final String prefix;

  /// الصفحة الأولى، ولو ما لگاها يجرب اللي بعدها
  final List<String> start;
  const LibraryBook({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.authorAr,
    required this.authorEn,
    required this.prefix,
    required this.start,
  });
}
