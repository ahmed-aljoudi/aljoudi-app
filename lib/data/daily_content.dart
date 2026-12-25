/// حديث اليوم ونصيحة اليوم.
/// الأحاديث كلها صحيحة (من صحيح البخاري ومسلم)، ومكتوب مصدر كل واحد.
/// المعنى بالإنكليزي ترجمة تقريبية للمعنى وليس للنص.
/// حتى تضيف حديث: أضف سطر بنفس الشكل. حديث اليوم يتبدّل كل يوم بالترتيب.
library;

class DailyHadith {
  final String text;
  final String source;
  final String sourceEn;
  final String meaningEn;
  const DailyHadith(this.text, this.source, this.sourceEn, this.meaningEn);
}

const List<DailyHadith> kDailyHadiths = [
  DailyHadith(
    'إِنَّمَا الْأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى',
    'رواه البخاري (١) ومسلم (١٩٠٧)',
    'Bukhari 1, Muslim 1907',
    'Actions are judged by intentions, and everyone gets what they intended.',
  ),
  DailyHadith(
    'رَكْعَتَا الْفَجْرِ خَيْرٌ مِنَ الدُّنْيَا وَمَا فِيهَا',
    'رواه مسلم (٧٢٥)',
    'Muslim 725',
    'The two sunnah prayers before Fajr are better than this world and all it holds.',
  ),
  DailyHadith(
    'مَنْ صَلَّى الصُّبْحَ فَهُوَ فِي ذِمَّةِ اللَّهِ',
    'رواه مسلم (٦٥٧)',
    'Muslim 657',
    'Whoever prays Fajr is under the protection of Allah.',
  ),
  DailyHadith(
    'مَنْ صَلَّى الْبَرْدَيْنِ دَخَلَ الْجَنَّةَ',
    'رواه البخاري (٥٧٤) ومسلم (٦٣٥)',
    'Bukhari 574, Muslim 635',
    'Whoever prays the two cool prayers (Fajr and Asr) will enter Paradise.',
  ),
  DailyHadith(
    'يَنْزِلُ رَبُّنَا تَبَارَكَ وَتَعَالَى كُلَّ لَيْلَةٍ إِلَى السَّمَاءِ الدُّنْيَا حِينَ يَبْقَى ثُلُثُ اللَّيْلِ الْآخِرُ يَقُولُ: مَنْ يَدْعُونِي فَأَسْتَجِيبَ لَهُ، مَنْ يَسْأَلُنِي فَأُعْطِيَهُ، مَنْ يَسْتَغْفِرُنِي فَأَغْفِرَ لَهُ',
    'رواه البخاري (١١٤٥) ومسلم (٧٥٨)',
    'Bukhari 1145, Muslim 758',
    'In the last third of every night Allah calls: who will ask Me so I answer, who will seek forgiveness so I forgive?',
  ),
  DailyHadith(
    'أَفْضَلُ الصَّلَاةِ بَعْدَ الْفَرِيضَةِ صَلَاةُ اللَّيْلِ',
    'رواه مسلم (١١٦٣)',
    'Muslim 1163',
    'The best prayer after the obligatory prayers is the night prayer.',
  ),
  DailyHadith(
    'أَوْصَانِي خَلِيلِي بِثَلَاثٍ: صِيَامِ ثَلَاثَةِ أَيَّامٍ مِنْ كُلِّ شَهْرٍ، وَرَكْعَتَيِ الضُّحَى، وَأَنْ أُوتِرَ قَبْلَ أَنْ أَنَامَ',
    'رواه البخاري (١٩٨١) ومسلم (٧٢١)',
    'Bukhari 1981, Muslim 721',
    'Fast three days each month, pray two rak\'ahs of Duha, and pray Witr before sleeping.',
  ),
  DailyHadith(
    'كَلِمَتَانِ خَفِيفَتَانِ عَلَى اللِّسَانِ، ثَقِيلَتَانِ فِي الْمِيزَانِ، حَبِيبَتَانِ إِلَى الرَّحْمَنِ: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'رواه البخاري (٦٤٠٦) ومسلم (٢٦٩٤)',
    'Bukhari 6406, Muslim 2694',
    'Two phrases light on the tongue, heavy on the scale, beloved to the Most Merciful: SubhanAllahi wa bihamdihi, SubhanAllahil-Azeem.',
  ),
  DailyHadith(
    'لَا يُؤْمِنُ أَحَدُكُمْ حَتَّى يُحِبَّ لِأَخِيهِ مَا يُحِبُّ لِنَفْسِهِ',
    'رواه البخاري (١٣) ومسلم (٤٥)',
    'Bukhari 13, Muslim 45',
    'None of you truly believes until he loves for his brother what he loves for himself.',
  ),
  DailyHadith(
    'مَنْ كَانَ يُؤْمِنُ بِاللَّهِ وَالْيَوْمِ الْآخِرِ فَلْيَقُلْ خَيْرًا أَوْ لِيَصْمُتْ',
    'رواه البخاري (٦٠١٨) ومسلم (٤٧)',
    'Bukhari 6018, Muslim 47',
    'Whoever believes in Allah and the Last Day, let him speak good or stay silent.',
  ),
  DailyHadith(
    'الْمُسْلِمُ مَنْ سَلِمَ الْمُسْلِمُونَ مِنْ لِسَانِهِ وَيَدِهِ',
    'رواه البخاري (١٠) ومسلم (٤٠)',
    'Bukhari 10, Muslim 40',
    'A Muslim is one from whose tongue and hand people are safe.',
  ),
  DailyHadith(
    'خَيْرُكُمْ مَنْ تَعَلَّمَ الْقُرْآنَ وَعَلَّمَهُ',
    'رواه البخاري (٥٠٢٧)',
    'Bukhari 5027',
    'The best of you are those who learn the Quran and teach it.',
  ),
  DailyHadith(
    'إِذَا مَاتَ الْإِنْسَانُ انْقَطَعَ عَنْهُ عَمَلُهُ إِلَّا مِنْ ثَلَاثَةٍ: إِلَّا مِنْ صَدَقَةٍ جَارِيَةٍ، أَوْ عِلْمٍ يُنْتَفَعُ بِهِ، أَوْ وَلَدٍ صَالِحٍ يَدْعُو لَهُ',
    'رواه مسلم (١٦٣١)',
    'Muslim 1631',
    'When a person dies, their deeds end except three: ongoing charity, beneficial knowledge, or a righteous child who prays for them.',
  ),
  DailyHadith(
    'مَنْ دَلَّ عَلَى خَيْرٍ فَلَهُ مِثْلُ أَجْرِ فَاعِلِهِ',
    'رواه مسلم (١٨٩٣)',
    'Muslim 1893',
    'Whoever guides someone to good gets a reward like the one who does it.',
  ),
  DailyHadith(
    'لَا تَحْقِرَنَّ مِنَ الْمَعْرُوفِ شَيْئًا، وَلَوْ أَنْ تَلْقَى أَخَاكَ بِوَجْهٍ طَلْقٍ',
    'رواه مسلم (٢٦٢٦)',
    'Muslim 2626',
    'Do not belittle any good deed, even meeting your brother with a cheerful face.',
  ),
  DailyHadith(
    'إِنَّ اللَّهَ لَا يَنْظُرُ إِلَى صُوَرِكُمْ وَأَمْوَالِكُمْ، وَلَكِنْ يَنْظُرُ إِلَى قُلُوبِكُمْ وَأَعْمَالِكُمْ',
    'رواه مسلم (٢٥٦٤)',
    'Muslim 2564',
    'Allah does not look at your appearance or wealth, but at your hearts and deeds.',
  ),
  DailyHadith(
    'الدِّينُ النَّصِيحَةُ',
    'رواه مسلم (٥٥)',
    'Muslim 55',
    'The religion is sincere advice and goodwill.',
  ),
  DailyHadith(
    'لَا تَغْضَبْ',
    'رواه البخاري (٦١١٦)',
    'Bukhari 6116',
    'Do not get angry.',
  ),
  DailyHadith(
    'الطُّهُورُ شَطْرُ الْإِيمَانِ',
    'رواه مسلم (٢٢٣)',
    'Muslim 223',
    'Purity is half of faith.',
  ),
  DailyHadith(
    'أَحَبُّ الْأَعْمَالِ إِلَى اللَّهِ أَدْوَمُهَا وَإِنْ قَلَّ',
    'رواه البخاري (٦٤٦٤) ومسلم (٧٨٣)',
    'Bukhari 6464, Muslim 783',
    'The deeds most loved by Allah are the most regular ones, even if small.',
  ),
  DailyHadith(
    'صَلَاةُ الْجَمَاعَةِ أَفْضَلُ مِنْ صَلَاةِ الْفَذِّ بِسَبْعٍ وَعِشْرِينَ دَرَجَةً',
    'رواه البخاري (٦٤٥) ومسلم (٦٥٠)',
    'Bukhari 645, Muslim 650',
    'Praying in congregation is twenty-seven times better than praying alone.',
  ),
  DailyHadith(
    'الْكَلِمَةُ الطَّيِّبَةُ صَدَقَةٌ',
    'رواه البخاري (٢٩٨٩) ومسلم (١٠٠٩)',
    'Bukhari 2989, Muslim 1009',
    'A good word is charity.',
  ),
  DailyHadith(
    'مَنْ سَلَكَ طَرِيقًا يَلْتَمِسُ فِيهِ عِلْمًا سَهَّلَ اللَّهُ لَهُ بِهِ طَرِيقًا إِلَى الْجَنَّةِ',
    'رواه مسلم (٢٦٩٩)',
    'Muslim 2699',
    'Whoever takes a path seeking knowledge, Allah makes easy for him a path to Paradise.',
  ),
  DailyHadith(
    'مَثَلُ الْمُؤْمِنِينَ فِي تَوَادِّهِمْ وَتَرَاحُمِهِمْ وَتَعَاطُفِهِمْ مَثَلُ الْجَسَدِ، إِذَا اشْتَكَى مِنْهُ عُضْوٌ تَدَاعَى لَهُ سَائِرُ الْجَسَدِ بِالسَّهَرِ وَالْحُمَّى',
    'رواه البخاري (٦٠١١) ومسلم (٢٥٨٦)',
    'Bukhari 6011, Muslim 2586',
    'The believers in their love and mercy are like one body: when one part hurts, the whole body responds.',
  ),
  DailyHadith(
    'مَنْ قَامَ رَمَضَانَ إِيمَانًا وَاحْتِسَابًا غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ',
    'رواه البخاري (٣٧) ومسلم (٧٥٩)',
    'Bukhari 37, Muslim 759',
    'Whoever prays at night in Ramadan with faith and hope of reward is forgiven his past sins.',
  ),
  DailyHadith(
    'يُصْبِحُ عَلَى كُلِّ سُلَامَى مِنْ أَحَدِكُمْ صَدَقَةٌ ... وَيُجْزِئُ مِنْ ذَلِكَ رَكْعَتَانِ يَرْكَعُهُمَا مِنَ الضُّحَى',
    'رواه مسلم (٧٢٠)',
    'Muslim 720',
    'Every joint of yours owes a charity each morning, and two rak\'ahs of Duha are enough for all of it.',
  ),
];

/// نصيحة اليوم: كلام بسيط ومفيد (مو فتوى)
class DailyTip {
  final String ar;
  final String en;
  const DailyTip(this.ar, this.en);
}

const List<DailyTip> kDailyTips = [
  DailyTip(
    'نَم مبكرًا واجعل منبّه الفجر بعيدًا عن فراشك، لتقوم وتصلي في وقتها.',
    'Sleep early and keep the Fajr alarm away from your bed so you get up for it.',
  ),
  DailyTip(
    'اقرأ ولو صفحة واحدة من القرآن كل يوم، فالقليل الدائم خير من الكثير المنقطع.',
    'Read even one page of Quran every day. A little done regularly beats a lot done once.',
  ),
  DailyTip(
    'قل أذكار الصباح بعد الفجر، لتبدأ يومك بطمأنينة.',
    'Say the morning adhkar after Fajr and start your day with peace of mind.',
  ),
  DailyTip(
    'اتصل اليوم بأحد أهلك أو أقاربك وسلّم عليه.',
    'Call a relative today, just to check on them.',
  ),
  DailyTip(
    'تبسّم في وجوه الناس، فالكلمة الطيبة والوجه البشوش صدقة.',
    'Smile at people. A kind word and a cheerful face are charity.',
  ),
  DailyTip(
    'استغفر الله وأنت في الطريق أو في السيارة، لتستثمر الوقت في الخير.',
    'Make istighfar while walking or driving and fill the time with good.',
  ),
  DailyTip(
    'تصدّق ولو بشيء قليل، فما نقص مال من صدقة.',
    'Give charity, even a little. Charity never decreases wealth.',
  ),
  DailyTip(
    'صلِّ ركعتي الضحى بعد أن ترتفع الشمس، فوقتها طويل وتكفيها دقائق.',
    'Pray two rak\'ahs of Duha after the sun rises. It takes only a few minutes.',
  ),
  DailyTip(
    'قبل النوم سامح كل من أخطأ في حقك، ونَم وقلبك صافٍ.',
    'Before sleeping, forgive anyone who wronged you and sleep with a clear heart.',
  ),
  DailyTip(
    'علّم أطفالك ذكرًا أو آية جديدة اليوم.',
    'Teach your children a new dhikr or verse today.',
  ),
  DailyTip(
    'ادعُ لوالديك في كل صلاة، أحياءً كانوا أو أمواتًا.',
    'Pray for your parents in every prayer, living or passed away.',
  ),
  DailyTip(
    'شارك التطبيق مع غيرك، فالدال على الخير كفاعله.',
    'Share the app with others. Guiding to good earns the same reward.',
  ),
  DailyTip(
    'اجعل الوتر آخر صلاتك في الليل، ولو ركعة واحدة.',
    'Make Witr your last prayer of the night, even one rak\'ah.',
  ),
  DailyTip(
    'قلّل من استخدام الهاتف قبل النوم واقرأ أذكار النوم.',
    'Put the phone down before bed and read the sleep adhkar.',
  ),
];

/// رقم اليوم بالسنة (حتى نختار حديث ونصيحة تتبدّل كل يوم)
int dayIndex(DateTime d) =>
    d.difference(DateTime(d.year, 1, 1)).inDays + d.year * 366;

DailyHadith hadithOfDay(DateTime d) =>
    kDailyHadiths[dayIndex(d) % kDailyHadiths.length];

DailyTip tipOfDay(DateTime d) => kDailyTips[dayIndex(d) % kDailyTips.length];
