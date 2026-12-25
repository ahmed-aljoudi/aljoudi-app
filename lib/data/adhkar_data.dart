import 'chosen_duas.dart';
import 'adhkar_more.dart';
import 'daily_duas.dart';

/// ذكر واحد. إذا [quran] موجود، النص ينسحب من المصحف مباشرة.
class Dhikr {
  final String? text;
  final QuranRef? quran;
  final String? title; // عنوان قصير يظهر فوق الذكر (مثل: آية الكرسي)
  final String? titleEn; // نفس العنوان بالإنكليزي (للواجهة الإنكليزية)
  final String? prefix; // كلام قبل الآيات (مثل: أعوذ بالله من الشيطان الرجيم)
  final String? instruction; // طريقة الذكر (تنعرض كملاحظة)
  final int count;
  final String? virtue; // فضل الذكر
  final String? source; // المصدر

  /// تسجيل حقيقي لصوت إنسان (اسم ملف داخل assets/duas). إذا موجود يشتغل
  /// بدل صوت قارئ الموبايل، وإذا لا يبقى صوت الموبايل.
  final String? audio;
  const Dhikr({
    this.text,
    this.quran,
    this.title,
    this.titleEn,
    this.prefix,
    this.instruction,
    this.count = 1,
    this.virtue,
    this.source,
    this.audio,
  });

  /// مسار ملف التسجيل داخل التطبيق
  String? get audioAsset => audio == null ? null : 'assets/duas/$audio';

  /// العنوان حسب لغة الواجهة. نص الذكر نفسه يبقى عربي دائماً.
  String? titleFor(bool isAr) => isAr ? title : (titleEn ?? title);
}

/// مجموعات الأقسام بقائمة الأذكار
enum AdhkarGroup { day, prayer, life, duas }

class AdhkarCategory {
  final String id;
  final String title;
  final String subtitle;
  final List<Dhikr> items;
  final String titleEn; // اسم القسم بالإنكليزي
  final String subtitleEn; // الوصف بالإنكليزي

  /// فقرة "المزيد": أذكار صحيحة إضافية لنفس الوقت، تنعرض تحت الأساسية
  final List<Dhikr> more;
  final AdhkarGroup group;
  const AdhkarCategory(
    this.id,
    this.title,
    this.subtitle,
    this.items, {
    required this.titleEn,
    required this.subtitleEn,
    this.more = const [],
    this.group = AdhkarGroup.day,
  });

  String titleFor(bool isAr) => isAr ? title : titleEn;
  String subtitleFor(bool isAr) => isAr ? subtitle : subtitleEn;
}

const String _isti = 'أَعُوذُ بِاللَّهِ مِنَ الشَّيْطَانِ الرَّجِيمِ';
const String _basmala = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

// ============================================================
//  أذكار الصباح
// ============================================================
const List<Dhikr> _morning = [
  Dhikr(
    title: 'آية الكرسي',
    titleEn: 'Ayat al-Kursi',
    prefix: _isti,
    quran: QuranRef(2, 255),
    virtue: 'من قالها حين يصبح أُجير من الجن حتى يمسي.',
    source: 'رواه الحاكم والنسائي',
  ),
  Dhikr(
    title: 'سورة الإخلاص',
    titleEn: 'Surah Al-Ikhlas',
    prefix: _basmala,
    quran: QuranRef(112, 1, 4),
    count: 3,
    virtue:
        'من قالها مع المعوذتين حين يصبح وحين يمسي ثلاث مرات كفته من كل شيء.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    title: 'سورة الفلق',
    titleEn: 'Surah Al-Falaq',
    prefix: _basmala,
    quran: QuranRef(113, 1, 5),
    count: 3,
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    title: 'سورة الناس',
    titleEn: 'Surah An-Nas',
    prefix: _basmala,
    quran: QuranRef(114, 1, 6),
    count: 3,
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text:
        'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.',
    source: 'رواه الترمذي',
  ),
  Dhikr(
    title: 'سيد الاستغفار',
    titleEn: 'The best plea for forgiveness',
    text:
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
    virtue:
        'من قالها موقناً بها حين يصبح فمات من يومه دخل الجنة، ومن قالها حين يمسي فمات من ليلته دخل الجنة.',
    source: 'رواه البخاري',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.',
    count: 4,
    virtue: 'من قالها حين يصبح أو يمسي أربع مرات أعتقه الله من النار.',
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.',
    virtue: 'من قالها حين يصبح فقد أدّى شكر يومه.',
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.',
    count: 3,
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
    count: 7,
    virtue:
        'من قالها حين يصبح وحين يمسي سبع مرات كفاه الله ما أهمّه من أمر الدنيا والآخرة.',
    source: 'رواه أبو داود موقوفاً',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي، وَآمِنْ رَوْعَاتِي، اللَّهُمَّ احْفَظْنِي مِنْ بَيْنِ يَدَيَّ، وَمِنْ خَلْفِي، وَعَنْ يَمِينِي، وَعَنْ شِمَالِي، وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.',
    source: 'رواه أبو داود وابن ماجه',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.',
    source: 'رواه الترمذي وأبو داود',
  ),
  Dhikr(
    text:
        'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ، وَهُوَ السَّمِيعُ الْعَلِيمُ.',
    count: 3,
    virtue: 'من قالها ثلاثاً إذا أصبح وثلاثاً إذا أمسى لم يضرّه شيء.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text:
        'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
    count: 3,
    virtue:
        'من قالها حين يصبح وحين يمسي كان حقاً على الله أن يرضيه يوم القيامة.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text:
        'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
    source: 'رواه الحاكم',
  ),
  Dhikr(
    text:
        'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذَا الْيَوْمِ: فَتْحَهُ، وَنَصْرَهُ، وَنُورَهُ، وَبَرَكَتَهُ، وَهُدَاهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهِ وَشَرِّ مَا بَعْدَهُ.',
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'أَصْبَحْنَا عَلَى فِطْرَةِ الْإِسْلَامِ، وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ.',
    source: 'رواه أحمد',
  ),
  Dhikr(
    text:
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَزِنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ.',
    count: 3,
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.',
    source: 'رواه ابن ماجه',
  ),
  Dhikr(
    text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
    count: 100,
    virtue: 'حُطّت خطاياه وإن كانت مثل زبد البحر.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
    count: 10,
    source: 'رواه النسائي',
  ),
  Dhikr(
    text: 'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.',
    count: 100,
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    text: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
    count: 10,
    virtue:
        'من صلّى عليّ حين يصبح عشراً وحين يمسي عشراً أدركته شفاعتي يوم القيامة.',
    source: 'رواه الطبراني',
  ),
];

// ============================================================
//  أذكار المساء
// ============================================================
const List<Dhikr> _evening = [
  Dhikr(
    title: 'آية الكرسي',
    titleEn: 'Ayat al-Kursi',
    prefix: _isti,
    quran: QuranRef(2, 255),
    virtue: 'من قالها حين يمسي أُجير من الجن حتى يصبح.',
    source: 'رواه الحاكم والنسائي',
  ),
  Dhikr(
    title: 'خواتيم سورة البقرة',
    titleEn: 'The last verses of Surah Al-Baqarah',
    prefix: _isti,
    quran: QuranRef(2, 285, 286),
    virtue: 'من قرأ بالآيتين من آخر سورة البقرة في ليلة كفتاه.',
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    title: 'سورة الإخلاص',
    titleEn: 'Surah Al-Ikhlas',
    prefix: _basmala,
    quran: QuranRef(112, 1, 4),
    count: 3,
    virtue:
        'من قالها مع المعوذتين حين يصبح وحين يمسي ثلاث مرات كفته من كل شيء.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    title: 'سورة الفلق',
    titleEn: 'Surah Al-Falaq',
    prefix: _basmala,
    quran: QuranRef(113, 1, 5),
    count: 3,
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    title: 'سورة الناس',
    titleEn: 'Surah An-Nas',
    prefix: _basmala,
    quran: QuranRef(114, 1, 6),
    count: 3,
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text:
        'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.',
    source: 'رواه الترمذي',
  ),
  Dhikr(
    title: 'سيد الاستغفار',
    titleEn: 'The best plea for forgiveness',
    text:
        'اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
    virtue: 'من قالها موقناً بها حين يمسي فمات من ليلته دخل الجنة.',
    source: 'رواه البخاري',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.',
    count: 4,
    virtue: 'من قالها حين يصبح أو يمسي أربع مرات أعتقه الله من النار.',
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.',
    virtue: 'من قالها حين يمسي فقد أدّى شكر ليلته.',
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَهَ إِلَّا أَنْتَ. اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَهَ إِلَّا أَنْتَ.',
    count: 3,
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'حَسْبِيَ اللَّهُ لَا إِلَهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.',
    count: 7,
    virtue:
        'من قالها حين يصبح وحين يمسي سبع مرات كفاه الله ما أهمّه من أمر الدنيا والآخرة.',
    source: 'رواه أبو داود موقوفاً',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي، اللَّهُمَّ اسْتُرْ عَوْرَاتِي، وَآمِنْ رَوْعَاتِي، اللَّهُمَّ احْفَظْنِي مِنْ بَيْنِ يَدَيَّ، وَمِنْ خَلْفِي، وَعَنْ يَمِينِي، وَعَنْ شِمَالِي، وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.',
    source: 'رواه أبو داود وابن ماجه',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.',
    source: 'رواه الترمذي وأبو داود',
  ),
  Dhikr(
    text:
        'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ، وَهُوَ السَّمِيعُ الْعَلِيمُ.',
    count: 3,
    virtue: 'من قالها ثلاثاً إذا أصبح وثلاثاً إذا أمسى لم يضرّه شيء.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text:
        'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
    count: 3,
    virtue:
        'من قالها حين يصبح وحين يمسي كان حقاً على الله أن يرضيه يوم القيامة.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text:
        'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
    source: 'رواه الحاكم',
  ),
  Dhikr(
    text:
        'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذِهِ اللَّيْلَةِ: فَتْحَهَا، وَنَصْرَهَا، وَنُورَهَا، وَبَرَكَتَهَا، وَهُدَاهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهَا وَشَرِّ مَا بَعْدَهَا.',
    source: 'رواه أبو داود',
  ),
  Dhikr(
    text:
        'أَمْسَيْنَا عَلَى فِطْرَةِ الْإِسْلَامِ، وَعَلَى كَلِمَةِ الْإِخْلَاصِ، وَعَلَى دِينِ نَبِيِّنَا مُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ، وَعَلَى مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ.',
    source: 'رواه أحمد',
  ),
  Dhikr(
    text: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
    count: 3,
    virtue: 'من قالها حين يمسي لم تضرّه حُمَة تلك الليلة.',
    source: 'رواه مسلم والترمذي',
  ),
  Dhikr(
    text: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
    count: 100,
    virtue:
        'لم يأتِ أحد يوم القيامة بأفضل مما جاء به إلا أحد قال مثل ما قال أو زاد عليه.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
    count: 10,
    source: 'رواه النسائي',
  ),
  Dhikr(
    text: 'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
    count: 10,
    virtue:
        'من صلّى عليّ حين يصبح عشراً وحين يمسي عشراً أدركته شفاعتي يوم القيامة.',
    source: 'رواه الطبراني',
  ),
];

// ============================================================
//  أذكار بعد الصلاة
// ============================================================
/// الأذكار المشتركة بعد كل صلاة مفروضة (بترتيب حصن المسلم)
const List<Dhikr> _afterCoreStart = [
  Dhikr(
    text: 'أَسْتَغْفِرُ اللَّهَ.',
    count: 3,
    source: 'رواه مسلم عن ثوبان رضي الله عنه',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، اللَّهُمَّ لَا مَانِعَ لِمَا أَعْطَيْتَ، وَلَا مُعْطِيَ لِمَا مَنَعْتَ، وَلَا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ.',
    source: 'رواه البخاري ومسلم عن المغيرة رضي الله عنه',
  ),
  Dhikr(
    text:
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ، لَا إِلَهَ إِلَّا اللَّهُ، وَلَا نَعْبُدُ إِلَّا إِيَّاهُ، لَهُ النِّعْمَةُ وَلَهُ الْفَضْلُ وَلَهُ الثَّنَاءُ الْحَسَنُ، لَا إِلَهَ إِلَّا اللَّهُ مُخْلِصِينَ لَهُ الدِّينَ وَلَوْ كَرِهَ الْكَافِرُونَ.',
    source: 'رواه مسلم عن ابن الزبير رضي الله عنهما',
  ),
  Dhikr(text: 'سُبْحَانَ اللَّهِ.', count: 33, source: 'رواه مسلم'),
  Dhikr(text: 'الْحَمْدُ لِلَّهِ.', count: 33, source: 'رواه مسلم'),
  Dhikr(text: 'اللَّهُ أَكْبَرُ.', count: 33, source: 'رواه مسلم'),
  Dhikr(
    title: 'تمام المائة',
    titleEn: 'Completing the hundred',
    text:
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
    virtue: 'غُفرت خطاياه وإن كانت مثل زبد البحر.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    title: 'آية الكرسي',
    titleEn: 'Ayat al-Kursi',
    prefix: _isti,
    quran: QuranRef(2, 255),
    virtue: 'من قرأها دبر كل صلاة لم يمنعه من دخول الجنة إلا أن يموت.',
    source: 'رواه النسائي في الكبرى',
  ),
];

const String _muSource = 'رواه أبو داود والترمذي والنسائي عن عقبة بن عامر';

/// المعوذات: مرة بعد كل صلاة، وثلاث مرات بعد الفجر والمغرب
List<Dhikr> _mu(int n) => [
  Dhikr(
    title: 'سورة الإخلاص',
    titleEn: 'Surah Al-Ikhlas',
    prefix: _basmala,
    quran: const QuranRef(112, 1, 4),
    count: n,
    source: _muSource,
  ),
  Dhikr(
    title: 'سورة الفلق',
    titleEn: 'Surah Al-Falaq',
    prefix: _basmala,
    quran: const QuranRef(113, 1, 5),
    count: n,
    source: _muSource,
  ),
  Dhikr(
    title: 'سورة الناس',
    titleEn: 'Surah An-Nas',
    prefix: _basmala,
    quran: const QuranRef(114, 1, 6),
    count: n,
    source: _muSource,
  ),
];

const Dhikr _aeinni = Dhikr(
  text: 'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ، وَشُكْرِكَ، وَحُسْنِ عِبَادَتِكَ.',
  source: 'رواه أبو داود والنسائي عن معاذ رضي الله عنه',
);

const Dhikr _tahlil10 = Dhikr(
  title: 'خاص بالفجر والمغرب',
  titleEn: 'For Fajr and Maghrib',
  text:
      'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، يُحْيِي وَيُمِيتُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
  count: 10,
  instruction: 'قبل أن يتكلم، وهو جالس في مكانه.',
  source: 'رواه الترمذي وأحمد',
);

const Dhikr _ilmNafi = Dhikr(
  title: 'خاص بالفجر',
  titleEn: 'For Fajr',
  text:
      'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.',
  instruction: 'بعد أن يسلّم من صلاة الصبح.',
  source: 'رواه ابن ماجه عن أم سلمة رضي الله عنها',
);

/// أذكار بعد الظهر والعصر والعشاء (نفس الأذكار)
final List<Dhikr> _afterRegular = [..._afterCoreStart, ..._mu(1), _aeinni];
final List<Dhikr> _afterFajr = [
  ..._afterCoreStart,
  ..._mu(3),
  _aeinni,
  _tahlil10,
  _ilmNafi,
];
final List<Dhikr> _afterMaghrib = [
  ..._afterCoreStart,
  ..._mu(3),
  _aeinni,
  _tahlil10,
];

// ============================================================
//  أذكار النوم
// ============================================================
const List<Dhikr> _sleep = [
  Dhikr(
    title: 'سورة الإخلاص (مع النفث)',
    titleEn: 'Surah Al-Ikhlas (blowing into the palms)',
    prefix: _basmala,
    instruction:
        'يجمع كفّيه ثم ينفث فيهما فيقرأ الإخلاص والفلق والناس، ثم يمسح بهما ما استطاع من جسده، يبدأ برأسه ووجهه وما أقبل من جسده، يفعل ذلك ثلاث مرات.',
    quran: QuranRef(112, 1, 4),
    count: 3,
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    title: 'سورة الفلق',
    titleEn: 'Surah Al-Falaq',
    prefix: _basmala,
    quran: QuranRef(113, 1, 5),
    count: 3,
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    title: 'سورة الناس',
    titleEn: 'Surah An-Nas',
    prefix: _basmala,
    quran: QuranRef(114, 1, 6),
    count: 3,
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    title: 'آية الكرسي',
    titleEn: 'Ayat al-Kursi',
    prefix: _isti,
    quran: QuranRef(2, 255),
    virtue: 'لا يزال عليه من الله حافظ ولا يقربه شيطان حتى يصبح.',
    source: 'رواه البخاري',
  ),
  Dhikr(
    title: 'خواتيم سورة البقرة',
    titleEn: 'The last verses of Surah Al-Baqarah',
    prefix: _isti,
    quran: QuranRef(2, 285, 286),
    virtue: 'من قرأ بالآيتين من آخر سورة البقرة في ليلة كفتاه.',
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    text:
        'بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ.',
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ إِنَّكَ خَلَقْتَ نَفْسِي وَأَنْتَ تَوَفَّاهَا، لَكَ مَمَاتُهَا وَمَحْيَاهَا، إِنْ أَحْيَيْتَهَا فَاحْفَظْهَا، وَإِنْ أَمَتَّهَا فَاغْفِرْ لَهَا، اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَافِيَةَ.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text: 'اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.',
    count: 3,
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    text: 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.',
    source: 'رواه البخاري',
  ),
  Dhikr(text: 'سُبْحَانَ اللَّهِ.', count: 33, source: 'رواه البخاري ومسلم'),
  Dhikr(text: 'الْحَمْدُ لِلَّهِ.', count: 33, source: 'رواه البخاري ومسلم'),
  Dhikr(
    text: 'اللَّهُ أَكْبَرُ.',
    count: 34,
    virtue: 'فهو خير لكما من خادم.',
    source: 'رواه البخاري ومسلم',
  ),
  Dhikr(
    text:
        'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنَا وَسَقَانَا، وَكَفَانَا، وَآوَانَا، فَكَمْ مِمَّنْ لَا كَافِيَ لَهُ وَلَا مُؤْوِيَ.',
    source: 'رواه مسلم',
  ),
  Dhikr(
    text:
        'اللَّهُمَّ عَالِمَ الْغَيْبِ وَالشَّهَادَةِ، فَاطِرَ السَّمَاوَاتِ وَالْأَرْضِ، رَبَّ كُلِّ شَيْءٍ وَمَلِيكَهُ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا أَنْتَ، أَعُوذُ بِكَ مِنْ شَرِّ نَفْسِي، وَمِنْ شَرِّ الشَّيْطَانِ وَشِرْكِهِ، وَأَنْ أَقْتَرِفَ عَلَى نَفْسِي سُوءًا، أَوْ أَجُرَّهُ إِلَى مُسْلِمٍ.',
    source: 'رواه أبو داود والترمذي',
  ),
  Dhikr(
    title: 'آخر ما يقوله قبل النوم',
    titleEn: 'The last words before sleeping',
    text:
        'اللَّهُمَّ أَسْلَمْتُ نَفْسِي إِلَيْكَ، وَفَوَّضْتُ أَمْرِي إِلَيْكَ، وَوَجَّهْتُ وَجْهِي إِلَيْكَ، وَأَلْجَأْتُ ظَهْرِي إِلَيْكَ، رَغْبَةً وَرَهْبَةً إِلَيْكَ، لَا مَلْجَأَ وَلَا مَنْجَا مِنْكَ إِلَّا إِلَيْكَ، آمَنْتُ بِكِتَابِكَ الَّذِي أَنْزَلْتَ، وَبِنَبِيِّكَ الَّذِي أَرْسَلْتَ.',
    virtue: 'من قالها ثم مات من ليلته مات على الفطرة.',
    source: 'رواه البخاري ومسلم',
  ),
];

// ============================================================
//  أذكار الركوب والسفر
// ============================================================
const List<Dhikr> _travel = [
  Dhikr(
    title: 'دعاء الركوب',
    titleEn: 'When riding (car, bus, plane)',
    text:
        'بِسْمِ اللَّهِ، الْحَمْدُ لِلَّهِ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَٰذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ، وَإِنَّا إِلَىٰ رَبِّنَا لَمُنْقَلِبُونَ، الْحَمْدُ لِلَّهِ، الْحَمْدُ لِلَّهِ، الْحَمْدُ لِلَّهِ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَكَ إِنِّي ظَلَمْتُ نَفْسِي فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
    instruction: 'يقوله عندما يركب السيارة أو أي مركبة.',
    source: 'رواه أبو داود والترمذي عن علي رضي الله عنه',
  ),
  Dhikr(
    title: 'دعاء السفر',
    titleEn: 'Travel supplication',
    text:
        'اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَٰذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ، وَإِنَّا إِلَىٰ رَبِّنَا لَمُنْقَلِبُونَ، اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَٰذَا الْبِرَّ وَالتَّقْوَىٰ، وَمِنَ الْعَمَلِ مَا تَرْضَىٰ، اللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرَنَا هَٰذَا وَاطْوِ عَنَّا بُعْدَهُ، اللَّهُمَّ أَنْتَ الصَّاحِبُ فِي السَّفَرِ، وَالْخَلِيفَةُ فِي الْأَهْلِ، اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ وَعْثَاءِ السَّفَرِ، وَكَآبَةِ الْمَنْظَرِ، وَسُوءِ الْمُنْقَلَبِ فِي الْمَالِ وَالْأَهْلِ.',
    instruction: 'يقوله عندما يخرج مسافرًا وهو راكب.',
    source: 'رواه مسلم عن ابن عمر رضي الله عنهما',
  ),
  Dhikr(
    title: 'عند الرجوع من السفر',
    titleEn: 'On returning from travel',
    text: 'آيِبُونَ، تَائِبُونَ، عَابِدُونَ، لِرَبِّنَا حَامِدُونَ.',
    instruction: 'يقول دعاء السفر ويزيد عليه هذه الكلمات.',
    source: 'رواه مسلم عن ابن عمر رضي الله عنهما',
  ),
  Dhikr(
    title: 'عند النزول في مكان',
    titleEn: 'When stopping at a place',
    text: 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
    virtue: 'لم يضرّه شيء حتى يرتحل من منزله ذلك.',
    source: 'رواه مسلم عن خولة بنت حكيم رضي الله عنها',
  ),
  Dhikr(
    title: 'توديع المسافر',
    titleEn: 'Bidding farewell to a traveller',
    text: 'أَسْتَوْدِعُ اللَّهَ دِينَكَ، وَأَمَانَتَكَ، وَخَوَاتِيمَ عَمَلِكَ.',
    source: 'رواه أبو داود والترمذي عن ابن عمر رضي الله عنهما',
  ),
];

final List<AdhkarCategory> kAdhkar = [
  // ---------------- أذكار اليوم والليلة ----------------
  AdhkarCategory(
    'morning',
    'أذكار الصباح',
    'من بعد الفجر إلى طلوع الشمس',
    _morning,
    titleEn: 'Morning Adhkar',
    subtitleEn: 'From after Fajr until sunrise',
  ),
  AdhkarCategory(
    'evening',
    'أذكار المساء',
    'من بعد العصر إلى المغرب',
    _evening,
    titleEn: 'Evening Adhkar',
    subtitleEn: 'From after Asr until Maghrib',
  ),
  AdhkarCategory(
    'waking',
    'أذكار الاستيقاظ',
    'عند الاستيقاظ من النوم',
    kWaking,
    more: kWakingMore,
    titleEn: 'On Waking Up',
    subtitleEn: 'When you wake up',
  ),
  AdhkarCategory(
    'sleep',
    'أذكار النوم',
    'قبل النوم',
    _sleep,
    titleEn: 'Bedtime Adhkar',
    subtitleEn: 'Before going to sleep',
  ),
  // ---------------- الصلاة ----------------
  AdhkarCategory(
    'fajr',
    'صلاة الفجر',
    'فضلها العظيم وأذكارها',
    kFajr,
    group: AdhkarGroup.prayer,
    titleEn: 'The Fajr Prayer',
    subtitleEn: 'Its great reward and its adhkar',
  ),
  AdhkarCategory(
    'adhan',
    'الأذان',
    'ما يقال عند سماع الأذان وبعده',
    kAdhan,
    group: AdhkarGroup.prayer,
    titleEn: 'The Adhan',
    subtitleEn: 'What to say during and after the adhan',
  ),
  AdhkarCategory(
    'wudu',
    'الوضوء والخلاء',
    'قبل الوضوء وبعده',
    kWudu,
    more: kWuduMore,
    group: AdhkarGroup.prayer,
    titleEn: 'Wudu & Washroom',
    subtitleEn: 'Before and after wudu',
  ),
  AdhkarCategory(
    'mosque',
    'المسجد',
    'الطريق والدخول والخروج',
    kMosque,
    more: kMosqueMore,
    group: AdhkarGroup.prayer,
    titleEn: 'The Mosque',
    subtitleEn: 'Going, entering and leaving',
  ),
  AdhkarCategory(
    'in_prayer',
    'أذكار داخل الصلاة',
    'الاستفتاح والركوع والسجود والتشهد',
    kInPrayer,
    more: kInPrayerMore,
    group: AdhkarGroup.prayer,
    titleEn: 'Within the Prayer',
    subtitleEn: 'Opening, ruku, sujud and tashahhud',
  ),
  AdhkarCategory(
    'after_fajr',
    'أذكار بعد الفجر',
    'المعوذات ٣ مرات، والتهليل ١٠، ودعاء «علماً نافعاً»',
    _afterFajr,
    more: kAfterPrayerMore,
    group: AdhkarGroup.prayer,
    titleEn: 'After Fajr',
    subtitleEn:
        'Al-Mu\'awwidhat 3 times, tahlil 10, and the dua for beneficial knowledge',
  ),
  AdhkarCategory(
    'after_dhuhr',
    'أذكار بعد الظهر',
    'بعد السلام من صلاة الظهر',
    _afterRegular,
    more: kAfterPrayerMore,
    group: AdhkarGroup.prayer,
    titleEn: 'After Dhuhr',
    subtitleEn: 'After finishing the Dhuhr prayer',
  ),
  AdhkarCategory(
    'after_asr',
    'أذكار بعد العصر',
    'بعد السلام من صلاة العصر',
    _afterRegular,
    more: kAfterPrayerMore,
    group: AdhkarGroup.prayer,
    titleEn: 'After Asr',
    subtitleEn: 'After finishing the Asr prayer',
  ),
  AdhkarCategory(
    'after_maghrib',
    'أذكار بعد المغرب',
    'المعوذات ٣ مرات، والتهليل ١٠ مرات',
    _afterMaghrib,
    more: kAfterPrayerMore,
    group: AdhkarGroup.prayer,
    titleEn: 'After Maghrib',
    subtitleEn: 'Al-Mu\'awwidhat 3 times and tahlil 10 times',
  ),
  AdhkarCategory(
    'after_isha',
    'أذكار بعد العشاء',
    'بعد السلام من صلاة العشاء',
    _afterRegular,
    more: kAfterPrayerMore,
    group: AdhkarGroup.prayer,
    titleEn: 'After Isha',
    subtitleEn: 'After finishing the Isha prayer',
  ),
  AdhkarCategory(
    'duha',
    'صلاة الضحى',
    'من بعد الشروق إلى قبيل الظهر',
    kDuha,
    group: AdhkarGroup.prayer,
    titleEn: 'The Duha Prayer',
    subtitleEn: 'From after sunrise until before Dhuhr',
  ),
  AdhkarCategory(
    'night',
    'قيام الليل والثلث الأخير',
    'التهجد والوتر وأدعيتها',
    kNight,
    more: kNightMore,
    group: AdhkarGroup.prayer,
    titleEn: 'Night Prayer & Last Third',
    subtitleEn: 'Tahajjud, witr and their supplications',
  ),
  // ---------------- مناسبات اليوم ----------------
  AdhkarCategory(
    'travel',
    'أذكار الركوب والسفر',
    'عند ركوب السيارة أو السفر',
    _travel,
    group: AdhkarGroup.life,
    titleEn: 'Riding & Travel',
    subtitleEn: 'When you get in a car or set off on a journey',
  ),
  AdhkarCategory(
    'home',
    'البيت',
    'الخروج من البيت والدخول إليه',
    kHome,
    more: kHomeMore,
    group: AdhkarGroup.life,
    titleEn: 'Home',
    subtitleEn: 'Leaving and entering the home',
  ),
  AdhkarCategory(
    'food',
    'الطعام واللباس',
    'قبل الأكل وبعده، والإفطار، ولبس الثوب',
    kFood,
    more: kFoodMore,
    group: AdhkarGroup.life,
    titleEn: 'Food & Clothing',
    subtitleEn: 'Before and after eating, breaking the fast, dressing',
  ),
  AdhkarCategory(
    'weather',
    'المطر والريح والرعد',
    'أذكار الجو',
    kWeather,
    more: kWeatherMore,
    group: AdhkarGroup.life,
    titleEn: 'Rain, Wind & Thunder',
    subtitleEn: 'Weather adhkar',
  ),
  AdhkarCategory(
    'sick',
    'المريض والوجع والمصيبة',
    'زيارة المريض والرقية والصبر',
    kSick,
    more: kSickMore,
    group: AdhkarGroup.life,
    titleEn: 'Sickness, Pain & Hardship',
    subtitleEn: 'Visiting the sick, ruqyah and patience',
  ),
  AdhkarCategory(
    'occasions',
    'مناسبات اليوم',
    'الغضب والعطاس والمجلس والزواج والأولاد',
    kOccasions,
    more: kOccasionsMore,
    group: AdhkarGroup.life,
    titleEn: 'Daily Occasions',
    subtitleEn: 'Anger, sneezing, gatherings, marriage and children',
  ),
  // ---------------- أدعية وأذكار ----------------
  AdhkarCategory(
    'distress',
    'الهم والكرب',
    'أدعية تفرّج الهم والضيق',
    kDistress,
    more: kDistressMore,
    group: AdhkarGroup.duas,
    titleEn: 'Worry & Distress',
    subtitleEn: 'Supplications for relief',
  ),
  AdhkarCategory(
    'chosen_duas',
    'أدعية مختارة',
    'من القرآن والسنة، وكل دعاء بمصدره ودرجته',
    kChosenDuas,
    group: AdhkarGroup.duas,
    titleEn: 'Selected Supplications',
    subtitleEn: 'Each with its source and grade',
  ),
  AdhkarCategory(
    'istighfar',
    'الاستغفار والتوبة',
    'في كل وقت',
    kIstighfar,
    more: kIstighfarMore,
    group: AdhkarGroup.duas,
    titleEn: 'Seeking Forgiveness',
    subtitleEn: 'At any time',
  ),
  AdhkarCategory(
    'tasbih',
    'فضل التسبيح والتهليل',
    'أذكار عظيمة الأجر',
    kTasbih,
    more: kTasbihMore,
    group: AdhkarGroup.duas,
    titleEn: 'Tasbih & Tahlil',
    subtitleEn: 'Dhikr with great reward',
  ),
  AdhkarCategory(
    'great_counts',
    'أذكار بأعداد عظيمة',
    'الصيغ التي ثبتت بلفظها فقط',
    kGreatCounts,
    group: AdhkarGroup.duas,
    titleEn: 'Dhikr of Immense Number',
    subtitleEn: 'Only wordings authentically reported',
  ),
  AdhkarCategory(
    'salawat',
    'الصلاة على النبي ﷺ',
    'صيغها وفضلها',
    kSalawat,
    more: kSalawatMore,
    group: AdhkarGroup.duas,
    titleEn: 'Blessings on the Prophet ﷺ',
    subtitleEn: 'Its wordings and reward',
  ),
  AdhkarCategory(
    'istikhara',
    'الاستخارة',
    'عند الحيرة في أمر',
    kIstikhara,
    group: AdhkarGroup.duas,
    titleEn: 'Istikhara',
    subtitleEn: 'When you need to decide',
  ),
];

/// أذكار بعد كل صلاة بالترتيب: الفجر، الظهر، العصر، المغرب، العشاء
const List<String> kAfterPrayerIds = [
  'after_fajr',
  'after_dhuhr',
  'after_asr',
  'after_maghrib',
  'after_isha',
];

/// يلكى القسم بمعرّفه. المعرّفات القديمة (قبل تقسيم أذكار الصلاة)
/// تتحول للقسم الجديد حتى الإشعارات والاختيارات المحفوظة تبقى تشتغل.
AdhkarCategory? adhkarById(String id, {DateTime? now}) {
  var key = id;
  if (id == 'after_prayer') key = 'after_dhuhr';
  if (id == 'after_fajr_maghrib') {
    key = (now ?? DateTime.now()).hour < 12 ? 'after_fajr' : 'after_maghrib';
  }
  for (final c in kAdhkar) {
    if (c.id == key) return c;
  }
  return null;
}

/// كم دعاء إله تسجيل حقيقي بصوت إنسان داخل التطبيق
int recordedDuaCount() {
  final seen = <String>{};
  for (final c in kAdhkar) {
    for (final d in [...c.items, ...c.more]) {
      final a = d.audio;
      if (a != null) seen.add(a);
    }
  }
  return seen.length;
}
