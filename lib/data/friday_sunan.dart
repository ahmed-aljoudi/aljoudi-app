import 'package:material_ui/material_ui.dart';

/// وقت السنّة بالجمعة، بالترتيب من مغرب الخميس لمغرب الجمعة
enum FridayPhase {
  /// من مغرب الخميس لمغرب الجمعة كله
  allDay,

  /// الفجر (من الفجر للشروق)
  fajr,

  /// الصبح لحد الظهر: التجهّز والتبكير
  morning,

  /// الخطبة والصلاة وبعدها (من الظهر للعصر)
  jumuah,

  /// من العصر لحد المغرب: ساعة الإجابة
  afterAsr,
}

/// دليل السنّة: نص الحديث أو الآية ومصدره ودرجته
class FridayProof {
  final String text;
  final String source;
  const FridayProof(this.text, this.source);
}

/// سنّة من سنن الجمعة. اسمها ووصفها القصير بملفات اللغات:
/// `fri_<id>` و`fri_<id>_d`. الأدلة بالعربي دائماً.
class FridaySunnah {
  final String id;
  final FridayPhase phase;
  final IconData icon;
  final List<FridayProof> proofs;

  /// زر يفتح الشي المناسب: 'kahf' سورة الكهف، 'salawat' الصلاة على النبي،
  /// 'duas' الأدعية المختارة
  final String? action;
  const FridaySunnah(
    this.id,
    this.phase,
    this.icon,
    this.proofs, {
    this.action,
  });
  String get titleKey => 'fri_$id';
  String get descKey => 'fri_${id}_d';
}

/// «خير يوم طلعت عليه الشمس»: تنعرض فوك الصفحة
const FridayProof kFridayVirtue = FridayProof(
  'خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ، فِيهِ خُلِقَ آدَمُ، وَفِيهِ أُدْخِلَ الْجَنَّةَ، وَفِيهِ أُخْرِجَ مِنْهَا، وَلَا تَقُومُ السَّاعَةُ إِلَّا فِي يَوْمِ الْجُمُعَةِ.',
  'رواه مسلم (٨٥٤) عن أبي هريرة',
);

/// تنبيه بآخر الصفحة (مو علامة صح)
const FridayProof kFridayCaution = FridayProof(
  'لَا تَخْتَصُّوا لَيْلَةَ الْجُمُعَةِ بِقِيَامٍ مِنْ بَيْنِ اللَّيَالِي، وَلَا تَخُصُّوا يَوْمَ الْجُمُعَةِ بِصِيَامٍ مِنْ بَيْنِ الْأَيَّامِ، إِلَّا أَنْ يَكُونَ فِي صَوْمٍ يَصُومُهُ أَحَدُكُمْ.',
  'رواه مسلم (١١٤٤) عن أبي هريرة',
);

/// سنن الجمعة بترتيب وقتها. كلها من الصحيحين أو صحّحها أهل الحديث.
const List<FridaySunnah> kFridaySunan = [
  FridaySunnah('salawat', FridayPhase.allDay, Icons.favorite_rounded, [
    FridayProof(
      'إِنَّ مِنْ أَفْضَلِ أَيَّامِكُمْ يَوْمَ الْجُمُعَةِ، فَأَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ فِيهِ، فَإِنَّ صَلَاتَكُمْ مَعْرُوضَةٌ عَلَيَّ.',
      'رواه أبو داود (١٠٤٧) والنسائي وابن ماجه عن أوس بن أوس — صححه الألباني',
    ),
    FridayProof(
      'أَكْثِرُوا الصَّلَاةَ عَلَيَّ يَوْمَ الْجُمُعَةِ وَلَيْلَةَ الْجُمُعَةِ، فَمَنْ صَلَّى عَلَيَّ صَلَاةً صَلَّى اللَّهُ عَلَيْهِ عَشْرًا.',
      'رواه البيهقي عن أنس — حسّنه الألباني (السلسلة الصحيحة ١٤٠٧)',
    ),
  ], action: 'salawat'),
  FridaySunnah('kahf', FridayPhase.allDay, Icons.menu_book_rounded, [
    FridayProof(
      'مَنْ قَرَأَ سُورَةَ الْكَهْفِ فِي يَوْمِ الْجُمُعَةِ أَضَاءَ لَهُ مِنَ النُّورِ مَا بَيْنَ الْجُمُعَتَيْنِ.',
      'رواه الحاكم والبيهقي عن أبي سعيد الخدري — صححه الألباني (صحيح الترغيب ٧٣٦)',
    ),
  ], action: 'kahf'),
  FridaySunnah('fajr_jamaa', FridayPhase.fajr, Icons.wb_twilight_rounded, [
    FridayProof(
      'أَفْضَلُ الصَّلَوَاتِ عِنْدَ اللَّهِ صَلَاةُ الصُّبْحِ يَوْمَ الْجُمُعَةِ فِي جَمَاعَةٍ.',
      'رواه البيهقي في شعب الإيمان عن ابن عمر — صححه الألباني (السلسلة الصحيحة ١٥٦٦)',
    ),
  ]),
  FridaySunnah('sajda_insan', FridayPhase.fajr, Icons.auto_stories_rounded, [
    FridayProof(
      'كَانَ النَّبِيُّ ﷺ يَقْرَأُ فِي الْجُمُعَةِ فِي صَلَاةِ الْفَجْرِ: الم تَنْزِيلُ السَّجْدَةَ، وَهَلْ أَتَى عَلَى الْإِنْسَانِ.',
      'رواه البخاري (٨٩١) ومسلم (٨٨٠) عن أبي هريرة',
    ),
  ]),
  FridaySunnah('ghusl', FridayPhase.morning, Icons.shower_rounded, [
    FridayProof(
      'إِذَا جَاءَ أَحَدُكُمُ الْجُمُعَةَ فَلْيَغْتَسِلْ.',
      'رواه البخاري (٨٧٧) ومسلم (٨٤٤) عن ابن عمر',
    ),
  ]),
  FridaySunnah('siwak_tib', FridayPhase.morning, Icons.spa_rounded, [
    FridayProof(
      'غُسْلُ يَوْمِ الْجُمُعَةِ عَلَى كُلِّ مُحْتَلِمٍ، وَسِوَاكٌ، وَيَمَسُّ مِنَ الطِّيبِ مَا قَدَرَ عَلَيْهِ.',
      'رواه مسلم (٨٤٦) عن أبي سعيد الخدري',
    ),
  ]),
  FridaySunnah('clothes', FridayPhase.morning, Icons.checkroom_rounded, [
    FridayProof(
      'مَا عَلَى أَحَدِكُمْ إِنْ وَجَدَ أَنْ يَتَّخِذَ ثَوْبَيْنِ لِيَوْمِ الْجُمُعَةِ سِوَى ثَوْبَيْ مِهْنَتِهِ.',
      'رواه أبو داود (١٠٧٨) وابن ماجه عن عبد الله بن سلام — صححه الألباني',
    ),
  ]),
  FridaySunnah('early', FridayPhase.morning, Icons.directions_walk_rounded, [
    FridayProof(
      'مَنِ اغْتَسَلَ يَوْمَ الْجُمُعَةِ غُسْلَ الْجَنَابَةِ ثُمَّ رَاحَ فَكَأَنَّمَا قَرَّبَ بَدَنَةً، وَمَنْ رَاحَ فِي السَّاعَةِ الثَّانِيَةِ فَكَأَنَّمَا قَرَّبَ بَقَرَةً، وَمَنْ رَاحَ فِي السَّاعَةِ الثَّالِثَةِ فَكَأَنَّمَا قَرَّبَ كَبْشًا أَقْرَنَ، وَمَنْ رَاحَ فِي السَّاعَةِ الرَّابِعَةِ فَكَأَنَّمَا قَرَّبَ دَجَاجَةً، وَمَنْ رَاحَ فِي السَّاعَةِ الْخَامِسَةِ فَكَأَنَّمَا قَرَّبَ بَيْضَةً، فَإِذَا خَرَجَ الْإِمَامُ حَضَرَتِ الْمَلَائِكَةُ يَسْتَمِعُونَ الذِّكْرَ.',
      'رواه البخاري (٨٨١) ومسلم (٨٥٠) عن أبي هريرة',
    ),
  ]),
  FridaySunnah('walk_near', FridayPhase.morning, Icons.mosque_rounded, [
    FridayProof(
      'مَنْ غَسَّلَ يَوْمَ الْجُمُعَةِ وَاغْتَسَلَ، ثُمَّ بَكَّرَ وَابْتَكَرَ، وَمَشَى وَلَمْ يَرْكَبْ، وَدَنَا مِنَ الْإِمَامِ فَاسْتَمَعَ وَلَمْ يَلْغُ، كَانَ لَهُ بِكُلِّ خُطْوَةٍ عَمَلُ سَنَةٍ، أَجْرُ صِيَامِهَا وَقِيَامِهَا.',
      'رواه أبو داود (٣٤٥) والترمذي (٤٩٦) والنسائي وابن ماجه عن أوس بن أوس — صححه الألباني',
    ),
  ]),
  FridaySunnah('pray_before', FridayPhase.morning, Icons.self_improvement_rounded, [
    FridayProof(
      'لَا يَغْتَسِلُ رَجُلٌ يَوْمَ الْجُمُعَةِ، وَيَتَطَهَّرُ مَا اسْتَطَاعَ مِنْ طُهْرٍ، وَيَدَّهِنُ مِنْ دُهْنِهِ، أَوْ يَمَسُّ مِنْ طِيبِ بَيْتِهِ، ثُمَّ يَخْرُجُ فَلَا يُفَرِّقُ بَيْنَ اثْنَيْنِ، ثُمَّ يُصَلِّي مَا كُتِبَ لَهُ، ثُمَّ يُنْصِتُ إِذَا تَكَلَّمَ الْإِمَامُ، إِلَّا غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ الْأُخْرَى.',
      'رواه البخاري (٨٨٣) عن سلمان الفارسي',
    ),
    FridayProof(
      'إِذَا جَاءَ أَحَدُكُمْ يَوْمَ الْجُمُعَةِ وَالْإِمَامُ يَخْطُبُ فَلْيَرْكَعْ رَكْعَتَيْنِ، وَلْيَتَجَوَّزْ فِيهِمَا.',
      'رواه مسلم (٨٧٥) عن جابر بن عبد الله',
    ),
  ]),
  FridaySunnah('listen', FridayPhase.jumuah, Icons.hearing_rounded, [
    FridayProof(
      'إِذَا قُلْتَ لِصَاحِبِكَ يَوْمَ الْجُمُعَةِ: أَنْصِتْ، وَالْإِمَامُ يَخْطُبُ، فَقَدْ لَغَوْتَ.',
      'رواه البخاري (٩٣٤) ومسلم (٨٥١) عن أبي هريرة',
    ),
  ]),
  FridaySunnah('jumuah', FridayPhase.jumuah, Icons.groups_rounded, [
    FridayProof(
      'يَا أَيُّهَا الَّذِينَ آمَنُوا إِذَا نُودِيَ لِلصَّلَاةِ مِنْ يَوْمِ الْجُمُعَةِ فَاسْعَوْا إِلَىٰ ذِكْرِ اللَّهِ وَذَرُوا الْبَيْعَ ۚ ذَٰلِكُمْ خَيْرٌ لَكُمْ إِنْ كُنْتُمْ تَعْلَمُونَ',
      'سورة الجمعة: ٩',
    ),
  ]),
  FridaySunnah('after', FridayPhase.jumuah, Icons.repeat_rounded, [
    FridayProof(
      'إِذَا صَلَّى أَحَدُكُمُ الْجُمُعَةَ فَلْيُصَلِّ بَعْدَهَا أَرْبَعًا.',
      'رواه مسلم (٨٨١) عن أبي هريرة',
    ),
    FridayProof(
      'كَانَ ﷺ لَا يُصَلِّي بَعْدَ الْجُمُعَةِ حَتَّى يَنْصَرِفَ، فَيُصَلِّي رَكْعَتَيْنِ فِي بَيْتِهِ.',
      'رواه البخاري (٩٣٧) ومسلم (٨٨٢) عن ابن عمر',
    ),
  ]),
  FridaySunnah('dua_hour', FridayPhase.afterAsr, Icons.back_hand_rounded, [
    FridayProof(
      'فِيهِ سَاعَةٌ لَا يُوَافِقُهَا عَبْدٌ مُسْلِمٌ وَهُوَ قَائِمٌ يُصَلِّي، يَسْأَلُ اللَّهَ تَعَالَى شَيْئًا إِلَّا أَعْطَاهُ إِيَّاهُ.',
      'رواه البخاري (٩٣٥) ومسلم (٨٥٢) عن أبي هريرة',
    ),
    FridayProof(
      'يَوْمُ الْجُمُعَةِ ثِنْتَا عَشْرَةَ سَاعَةً، لَا يُوجَدُ مُسْلِمٌ يَسْأَلُ اللَّهَ شَيْئًا إِلَّا آتَاهُ إِيَّاهُ، فَالْتَمِسُوهَا آخِرَ سَاعَةٍ بَعْدَ الْعَصْرِ.',
      'رواه أبو داود (١٠٤٨) والنسائي عن جابر بن عبد الله — صححه الألباني',
    ),
  ], action: 'duas'),
];

/// ليلة ويوم الجمعة: من مغرب الخميس لمغرب الجمعة
class FridayWindow {
  /// تاريخ يوم الجمعة (بدون وقت)
  final DateTime friday;

  /// هسه احنا داخل وقت الجمعة؟
  final bool active;
  final DateTime start;
  final DateTime end;
  const FridayWindow(this.friday, this.active, this.start, this.end);

  /// مفتاح حفظ العلامات: تاريخ الجمعة، فتتصفّر كل جمعة جديدة
  String get key =>
      '${friday.year}-${friday.month.toString().padLeft(2, '0')}-${friday.day.toString().padLeft(2, '0')}';

  /// يحسب الجمعة الحالية (إذا احنا بوقتها) أو الجاية.
  /// [maghribOf] يرجّع وقت المغرب ليوم معيّن.
  static FridayWindow of(
    DateTime now,
    DateTime Function(DateTime day) maghribOf,
  ) {
    final d = DateTime(now.year, now.month, now.day);
    DateTime friday;
    var active = false;
    if (d.weekday == DateTime.thursday && !now.isBefore(maghribOf(d))) {
      friday = DateTime(d.year, d.month, d.day + 1);
      active = true;
    } else if (d.weekday == DateTime.friday && now.isBefore(maghribOf(d))) {
      friday = d;
      active = true;
    } else {
      var add = (DateTime.friday - d.weekday + 7) % 7;
      if (add == 0) add = 7;
      friday = DateTime(d.year, d.month, d.day + add);
    }
    final thursday = DateTime(friday.year, friday.month, friday.day - 1);
    return FridayWindow(friday, active, maghribOf(thursday), maghribOf(friday));
  }
}
