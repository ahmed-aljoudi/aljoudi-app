import 'package:material_ui/material_ui.dart';

/// «ركن الأطفال»: محتوى بسيط وملوّن للصغار، كله اختياري.
/// النصوص المترجمة بملفات اللغات بمفاتيح `kid_...`، والأذكار والأدعية
/// والآيات تبقى بالعربي دائماً. كل شي بيه مصدر.

/// دليل: نص ومصدر
class KidProof {
  final String text;
  final String source;

  /// يتحط بين «» (لا إذا النص وصف مو لفظ)
  final bool quote;
  const KidProof(this.text, this.source, {this.quote = true});
}

/// خطوة (بالوضوء أو الصلاة). الشرح بالمفتاح `kid_<id>`،
/// و[say] اللي يكوله الطفل بالعربي (إذا اكو).
class KidStep {
  final String id;
  final IconData icon;
  final String? say;
  const KidStep(this.id, this.icon, {this.say});
  String get key => 'kid_$id';
}

/// ألوان هادئة مفرحة للأطفال (تشتغل بالفاتح والغامق)
const List<Color> kKidColors = [
  Color(0xFF5DADE2), // سماوي
  Color(0xFF58D68D), // أخضر
  Color(0xFFF5B041), // برتقالي فاتح
  Color(0xFFAF7AC5), // بنفسجي
  Color(0xFFEC7063), // وردي محمر
  Color(0xFF48C9B0), // فيروزي
  Color(0xFFF4D03F), // أصفر
];

// ───────────── الوضوء ─────────────

const List<KidStep> kWuduSteps = [
  KidStep('wudu_niyya', Icons.favorite_rounded),
  KidStep('wudu_hands', Icons.back_hand_rounded),
  KidStep('wudu_mouth', Icons.water_drop_rounded),
  KidStep('wudu_face', Icons.face_rounded),
  KidStep('wudu_arms', Icons.front_hand_rounded),
  KidStep('wudu_head', Icons.face_retouching_natural_rounded),
  KidStep('wudu_feet', Icons.directions_walk_rounded),
  KidStep(
    'wudu_dua',
    Icons.auto_awesome_rounded,
    say:
        'أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
  ),
];

const List<KidProof> kWuduProofs = [
  KidProof(
    'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ',
    'رواه البخاري (١) ومسلم (١٩٠٧) عن عمر بن الخطاب',
  ),
  KidProof(
    'دَعَا بِإِنَاءٍ فَأَفْرَغَ عَلَى كَفَّيْهِ ثَلَاثَ مِرَارٍ فَغَسَلَهُمَا، ثُمَّ أَدْخَلَ يَمِينَهُ فِي الْإِنَاءِ فَمَضْمَضَ وَاسْتَنْشَقَ وَاسْتَنْثَرَ، ثُمَّ غَسَلَ وَجْهَهُ ثَلَاثًا، وَيَدَيْهِ إِلَى الْمِرْفَقَيْنِ ثَلَاثَ مِرَارٍ، ثُمَّ مَسَحَ بِرَأْسِهِ، ثُمَّ غَسَلَ رِجْلَيْهِ ثَلَاثَ مِرَارٍ إِلَى الْكَعْبَيْنِ',
    'وصف عثمان بن عفان لوضوء النبي ﷺ — رواه البخاري (١٥٩) ومسلم (٢٢٦)',
  ),
  KidProof(
    'كَانَ النَّبِيُّ ﷺ يُعْجِبُهُ التَّيَمُّنُ فِي تَنَعُّلِهِ وَتَرَجُّلِهِ وَطُهُورِهِ، وَفِي شَأْنِهِ كُلِّهِ',
    'رواه البخاري (١٦٨) ومسلم (٢٦٨) عن عائشة',
  ),
  KidProof(
    'مَسَحَ بِرَأْسِهِ وَأُذُنَيْهِ، ظَاهِرِهِمَا وَبَاطِنِهِمَا',
    'رواه الترمذي (٣٦) عن ابن عباس — وقال: حسن صحيح',
  ),
  KidProof(
    'مَا مِنْكُمْ مِنْ أَحَدٍ يَتَوَضَّأُ فَيُبْلِغُ الْوُضُوءَ ثُمَّ يَقُولُ: أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَنَّ مُحَمَّدًا عَبْدُ اللَّهِ وَرَسُولُهُ، إِلَّا فُتِحَتْ لَهُ أَبْوَابُ الْجَنَّةِ الثَّمَانِيَةُ يَدْخُلُ مِنْ أَيِّهَا شَاءَ',
    'رواه مسلم (٢٣٤) عن عمر بن الخطاب',
  ),
];

// ───────────── الصلاة ─────────────

const List<KidStep> kPrayerSteps = [
  KidStep('pr_ready', Icons.explore_rounded),
  KidStep('pr_niyya', Icons.favorite_rounded),
  KidStep('pr_takbir', Icons.front_hand_rounded, say: 'اللَّهُ أَكْبَرُ'),
  KidStep('pr_fatiha', Icons.menu_book_rounded),
  KidStep(
    'pr_ruku',
    Icons.accessibility_new_rounded,
    say: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
  ),
  KidStep(
    'pr_rise',
    Icons.person_rounded,
    say: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ، رَبَّنَا وَلَكَ الْحَمْدُ',
  ),
  KidStep(
    'pr_sujud',
    Icons.self_improvement_rounded,
    say: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
  ),
  KidStep('pr_sit', Icons.event_seat_rounded, say: 'رَبِّ اغْفِرْ لِي'),
  KidStep(
    'pr_sujud2',
    Icons.self_improvement_rounded,
    say: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
  ),
  KidStep(
    'pr_tashahhud',
    Icons.chat_bubble_rounded,
    say:
        'التَّحِيَّاتُ لِلَّهِ وَالصَّلَوَاتُ وَالطَّيِّبَاتُ، السَّلَامُ عَلَيْكَ أَيُّهَا النَّبِيُّ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ، السَّلَامُ عَلَيْنَا وَعَلَى عِبَادِ اللَّهِ الصَّالِحِينَ، أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ، وَأَشْهَدُ أَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ',
  ),
  KidStep(
    'pr_salawat',
    Icons.favorite_border_rounded,
    say:
        'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ',
  ),
  KidStep(
    'pr_salam',
    Icons.waving_hand_rounded,
    say: 'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ',
  ),
];

const List<KidProof> kPrayerProofs = [
  KidProof(
    'صَلُّوا كَمَا رَأَيْتُمُونِي أُصَلِّي',
    'رواه البخاري (٦٣١) عن مالك بن الحويرث',
  ),
  KidProof(
    'إِذَا قُمْتَ إِلَى الصَّلَاةِ فَكَبِّرْ، ثُمَّ اقْرَأْ مَا تَيَسَّرَ مَعَكَ مِنَ الْقُرْآنِ، ثُمَّ ارْكَعْ حَتَّى تَطْمَئِنَّ رَاكِعًا، ثُمَّ ارْفَعْ حَتَّى تَعْتَدِلَ قَائِمًا، ثُمَّ اسْجُدْ حَتَّى تَطْمَئِنَّ سَاجِدًا، ثُمَّ ارْفَعْ حَتَّى تَطْمَئِنَّ جَالِسًا، ثُمَّ اسْجُدْ حَتَّى تَطْمَئِنَّ سَاجِدًا، ثُمَّ افْعَلْ ذَلِكَ فِي صَلَاتِكَ كُلِّهَا',
    'رواه البخاري (٧٥٧) ومسلم (٣٩٧) عن أبي هريرة',
  ),
  KidProof(
    'كَانَ النَّبِيُّ ﷺ يَقْرَأُ فِي الرَّكْعَتَيْنِ الْأُولَيَيْنِ مِنْ صَلَاةِ الظُّهْرِ بِفَاتِحَةِ الْكِتَابِ وَسُورَتَيْنِ',
    'رواه البخاري (٧٥٩) ومسلم (٤٥١) عن أبي قتادة',
  ),
  KidProof(
    'أُمِرْتُ أَنْ أَسْجُدَ عَلَى سَبْعَةِ أَعْظُمٍ: عَلَى الْجَبْهَةِ — وَأَشَارَ بِيَدِهِ عَلَى أَنْفِهِ — وَالْيَدَيْنِ، وَالرُّكْبَتَيْنِ، وَأَطْرَافِ الْقَدَمَيْنِ',
    'رواه البخاري (٨١٢) ومسلم (٤٩٠) عن ابن عباس',
  ),
  KidProof(
    'لَا صَلَاةَ لِمَنْ لَمْ يَقْرَأْ بِفَاتِحَةِ الْكِتَابِ',
    'رواه البخاري (٧٥٦) ومسلم (٣٩٤) عن عبادة بن الصامت',
  ),
  KidProof(
    'فَكَانَ يَقُولُ فِي رُكُوعِهِ: سُبْحَانَ رَبِّيَ الْعَظِيمِ، وَفِي سُجُودِهِ: سُبْحَانَ رَبِّيَ الْأَعْلَى',
    'رواه مسلم (٧٧٢) عن حذيفة',
  ),
  KidProof(
    'إِذَا قَالَ الْإِمَامُ: سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ، فَقُولُوا: رَبَّنَا وَلَكَ الْحَمْدُ',
    'رواه البخاري (٧٣٢) ومسلم (٤١١) عن أنس',
  ),
  KidProof(
    'كَانَ يَقُولُ بَيْنَ السَّجْدَتَيْنِ: رَبِّ اغْفِرْ لِي، رَبِّ اغْفِرْ لِي',
    'رواه أبو داود (٨٧٤) والنسائي (١١٤٥) وابن ماجه (٨٩٧) عن حذيفة — صححه الألباني',
  ),
  KidProof(
    'التشهد: «التَّحِيَّاتُ لِلَّهِ…»',
    'رواه البخاري (٨٣١) ومسلم (٤٠٢) عن ابن مسعود',
    quote: false,
  ),
  KidProof(
    'الصلاة على النبي ﷺ: «اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ…»',
    'رواه البخاري (٣٣٧٠) ومسلم (٤٠٦) عن كعب بن عجرة',
    quote: false,
  ),
  KidProof(
    'كُنْتُ أَرَى رَسُولَ اللَّهِ ﷺ يُسَلِّمُ عَنْ يَمِينِهِ وَعَنْ يَسَارِهِ',
    'رواه مسلم (٥٨٢) عن سعد بن أبي وقاص',
  ),
];

/// عدد ركعات الفرائض: (مفتاح اسم الصلاة، عدد الركعات)
const List<(String, int)> kRakaat = [
  ('fajr', 2),
  ('dhuhr', 4),
  ('asr', 4),
  ('maghrib', 3),
  ('isha', 4),
];

// ───────────── سور قصيرة ─────────────

/// السور القصيرة للحفظ، بترتيب سهولتها للطفل
const List<int> kKidSurahs = [
  1,
  112,
  113,
  114,
  108,
  103,
  110,
  109,
  111,
  106,
  107,
  105,
];

// ───────────── الأركان ─────────────

/// أركان الإسلام الخمسة: (المفتاح، الأيقونة)
const List<(String, IconData)> kIslamPillars = [
  ('kid_p_shahada', Icons.wb_sunny_rounded),
  ('kid_p_salah', Icons.self_improvement_rounded),
  ('kid_p_zakah', Icons.volunteer_activism_rounded),
  ('kid_p_sawm', Icons.nights_stay_rounded),
  ('kid_p_hajj', Icons.mosque_rounded),
];

const KidProof kIslamProof = KidProof(
  'بُنِيَ الْإِسْلَامُ عَلَى خَمْسٍ: شَهَادَةِ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَأَنَّ مُحَمَّدًا رَسُولُ اللَّهِ، وَإِقَامِ الصَّلَاةِ، وَإِيتَاءِ الزَّكَاةِ، وَالْحَجِّ، وَصَوْمِ رَمَضَانَ',
  'رواه البخاري (٨) ومسلم (١٦) عن ابن عمر',
);

/// أركان الإيمان الستة
const List<(String, IconData)> kImanPillars = [
  ('kid_i_allah', Icons.favorite_rounded),
  ('kid_i_angels', Icons.flutter_dash_rounded),
  ('kid_i_books', Icons.menu_book_rounded),
  ('kid_i_messengers', Icons.groups_rounded),
  ('kid_i_lastday', Icons.wb_twilight_rounded),
  ('kid_i_qadar', Icons.auto_awesome_rounded),
];

const KidProof kImanProof = KidProof(
  'أَنْ تُؤْمِنَ بِاللَّهِ، وَمَلَائِكَتِهِ، وَكُتُبِهِ، وَرُسُلِهِ، وَالْيَوْمِ الْآخِرِ، وَتُؤْمِنَ بِالْقَدَرِ خَيْرِهِ وَشَرِّهِ',
  'رواه مسلم (٨) عن عمر بن الخطاب',
);

// ───────────── أدعية يومية ─────────────

/// دعاء يومي للطفل: متى يكوله (`kid_d_<id>`) والنص والمصدر
class KidDua {
  final String id;
  final IconData icon;
  final String text;
  final String source;

  /// رد أو تكملة (مثل رد العطاس)
  final String? extra;
  const KidDua(this.id, this.icon, this.text, this.source, {this.extra});
  String get key => 'kid_d_$id';
}

const List<KidDua> kKidDuas = [
  KidDua(
    'eat',
    Icons.restaurant_rounded,
    'بِسْمِ اللَّهِ',
    'قال النبي ﷺ لعمر بن أبي سلمة وهو صغير: «يَا غُلَامُ، سَمِّ اللَّهَ، وَكُلْ بِيَمِينِكَ، وَكُلْ مِمَّا يَلِيكَ» — رواه البخاري (٥٣٧٦) ومسلم (٢٠٢٢)',
  ),
  KidDua(
    'after_eat',
    Icons.emoji_food_beverage_rounded,
    'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي هَذَا، وَرَزَقَنِيهِ مِنْ غَيْرِ حَوْلٍ مِنِّي وَلَا قُوَّةٍ',
    'رواه أبو داود (٤٠٢٣) والترمذي (٣٤٥٨) عن معاذ بن أنس — حسنه الألباني',
  ),
  KidDua(
    'sleep',
    Icons.bedtime_rounded,
    'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
    'رواه البخاري (٦٣٢٤) عن حذيفة',
  ),
  KidDua(
    'wake',
    Icons.wb_sunny_rounded,
    'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا، وَإِلَيْهِ النُّشُورُ',
    'رواه البخاري (٦٣٢٤) عن حذيفة',
  ),
  KidDua(
    'toilet_in',
    Icons.door_front_door_rounded,
    'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ وَالْخَبَائِثِ',
    'رواه البخاري (١٤٢) ومسلم (٣٧٥) عن أنس',
  ),
  KidDua(
    'toilet_out',
    Icons.door_back_door_rounded,
    'غُفْرَانَكَ',
    'رواه أبو داود (٣٠) والترمذي (٧) عن عائشة — صححه الألباني',
  ),
  KidDua(
    'go_out',
    Icons.directions_walk_rounded,
    'بِسْمِ اللَّهِ، تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'رواه أبو داود (٥٠٩٥) والترمذي (٣٤٢٦) عن أنس — صححه الألباني',
  ),
  KidDua(
    'sneeze',
    Icons.sentiment_satisfied_rounded,
    'الْحَمْدُ لِلَّهِ',
    'رواه البخاري (٦٢٢٤) عن أبي هريرة',
    extra:
        'يكول له اللي يسمعه: يَرْحَمُكَ اللَّهُ — ويرد هو: يَهْدِيكُمُ اللَّهُ وَيُصْلِحُ بَالَكُمْ',
  ),
  KidDua(
    'parents',
    Icons.family_restroom_rounded,
    'رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا',
    'سورة الإسراء، الآية ٢٤',
  ),
  KidDua(
    'knowledge',
    Icons.school_rounded,
    'رَبِّ زِدْنِي عِلْمًا',
    'سورة طه، الآية ١١٤',
  ),
];

// ───────────── الأنبياء ─────────────

/// الأنبياء والرسل المذكورين بأسمائهم بالقرآن (٢٥):
/// (العربي، الإنكليزي، التركي)
const List<(String, String, String)> kProphets = [
  ('آدم', 'Adam', 'Âdem'),
  ('إدريس', 'Idris', 'İdris'),
  ('نوح', 'Nuh (Noah)', 'Nûh'),
  ('هود', 'Hud', 'Hûd'),
  ('صالح', 'Salih', 'Sâlih'),
  ('إبراهيم', 'Ibrahim (Abraham)', 'İbrâhim'),
  ('لوط', 'Lut (Lot)', 'Lût'),
  ('إسماعيل', 'Ismail (Ishmael)', 'İsmâil'),
  ('إسحاق', 'Ishaq (Isaac)', 'İshak'),
  ('يعقوب', 'Yaqub (Jacob)', 'Yakub'),
  ('يوسف', 'Yusuf (Joseph)', 'Yûsuf'),
  ('أيوب', 'Ayyub (Job)', 'Eyyûb'),
  ('شعيب', 'Shuayb', 'Şuayb'),
  ('موسى', 'Musa (Moses)', 'Mûsâ'),
  ('هارون', 'Harun (Aaron)', 'Hârûn'),
  ('ذو الكفل', 'Dhul-Kifl', 'Zülkifl'),
  ('داود', 'Dawud (David)', 'Dâvûd'),
  ('سليمان', 'Sulayman (Solomon)', 'Süleyman'),
  ('إلياس', 'Ilyas (Elijah)', 'İlyas'),
  ('اليسع', "Al-Yasa' (Elisha)", 'Elyesa'),
  ('يونس', 'Yunus (Jonah)', 'Yûnus'),
  ('زكريا', 'Zakariya', 'Zekeriyya'),
  ('يحيى', 'Yahya (John)', 'Yahya'),
  ('عيسى', 'Isa (Jesus)', 'Îsâ'),
  ('محمد ﷺ', 'Muhammad ﷺ', 'Muhammed ﷺ'),
];

/// من وين جات الأسماء
const String kProphetsSource =
    'ثمانية عشر منهم بسورة الأنعام (الآيات ٨٣–٨٦)، والباقون: آدم (آل عمران ٣٣)، '
    'إدريس (مريم ٥٦)، هود (هود ٥٠)، صالح (هود ٦١)، شعيب (هود ٨٤)، '
    'ذو الكفل (الأنبياء ٨٥)، محمد ﷺ (الأحزاب ٤٠)';

// ───────────── نجومي اليوم ─────────────

/// أعمال حلوة يأشّر عليها الطفل كل يوم (`kid_s_<id>`)
const List<(String, IconData)> kKidStars = [
  ('prayed', Icons.self_improvement_rounded),
  ('quran', Icons.menu_book_rounded),
  ('bismillah', Icons.restaurant_rounded),
  ('parents', Icons.family_restroom_rounded),
  ('kind', Icons.sentiment_very_satisfied_rounded),
  ('truth', Icons.verified_rounded),
  ('share', Icons.volunteer_activism_rounded),
];

/// مفتاح اليوم للنجوم (يرجع فارغ كل يوم جديد)
String kidsDayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
