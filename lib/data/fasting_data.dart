import 'package:hijri/hijri_calendar.dart';
import '../l10n/lang_base.dart';

/// ============================================================
///  الصيام المستحب ورمضان
/// ============================================================
/// كل مناسبة ويا حديثها الصحيح ومصدره. التذكير يجي بالليلة اللي قبل.
/// حتى تضيف مناسبة جديدة: أضفها بالقائمة [kFastOccasions] ويا شرط اليوم.

class FastHadith {
  final String ar;
  final String en;
  final String sourceAr;
  final String sourceEn;
  const FastHadith(this.ar, this.en, this.sourceAr, this.sourceEn);
}

class FastOccasion {
  final String key;
  final String nameAr;
  final String nameEn;
  final String whenAr;
  final String whenEn;
  final List<FastHadith> hadiths;

  /// true: معلومة بس بدون تذكير (مثل صيام داود)
  final bool infoOnly;

  /// هل اليوم هذا من أيام هاي المناسبة؟ [weekday] من DateTime.monday
  final bool Function(HijriCalendar h, int weekday) matches;

  /// نص التذكير بالليلة اللي قبل
  final String remindAr;
  final String remindEn;

  const FastOccasion({
    required this.key,
    required this.nameAr,
    required this.nameEn,
    required this.whenAr,
    required this.whenEn,
    required this.hadiths,
    required this.matches,
    required this.remindAr,
    required this.remindEn,
    this.infoOnly = false,
  });

  String name(String lang) => isArabicBase(lang) ? nameAr : nameEn;
  String when(String lang) => isArabicBase(lang) ? whenAr : whenEn;
  String remind(String lang) => isArabicBase(lang) ? remindAr : remindEn;
}

bool _never(HijriCalendar h, int w) => false;

final List<FastOccasion> kFastOccasions = [
  FastOccasion(
    key: 'mon_thu',
    nameAr: 'صيام الاثنين والخميس',
    nameEn: 'Fasting Mondays and Thursdays',
    whenAr: 'كل أسبوع',
    whenEn: 'Every week',
    remindAr: 'غدًا يوم يُستحب صيامه (الاثنين أو الخميس)',
    remindEn: 'Tomorrow is a recommended fasting day (Monday or Thursday)',
    matches: (h, w) => w == DateTime.monday || w == DateTime.thursday,
    hadiths: const [
      FastHadith(
        'تُعرَضُ الأعمالُ يومَ الاثنينِ والخميسِ، فأُحِبُّ أن يُعرَضَ عملي وأنا صائمٌ',
        'Deeds are presented on Monday and Thursday, and I love that my deeds be presented while I am fasting.',
        'رواه الترمذي (747)',
        'At-Tirmidhi 747',
      ),
    ],
  ),
  FastOccasion(
    key: 'white_days',
    nameAr: 'الأيام البيض',
    nameEn: 'The White Days',
    whenAr: '١٣ و١٤ و١٥ من كل شهر هجري',
    whenEn: '13th, 14th and 15th of each Hijri month',
    remindAr: 'غدًا من الأيام البيض (١٣ و١٤ و١٥ من الشهر الهجري)',
    remindEn:
        'Tomorrow is one of the White Days (13th-15th of the Hijri month)',
    matches: (h, w) => h.hDay >= 13 && h.hDay <= 15,
    hadiths: const [
      FastHadith(
        'يا أبا ذرٍّ، إذا صُمتَ من الشهرِ ثلاثةَ أيامٍ فصُم ثلاثَ عشرةَ، وأربعَ عشرةَ، وخمسَ عشرةَ',
        'O Abu Dharr, if you fast three days of the month, fast the 13th, 14th and 15th.',
        'رواه الترمذي (761)',
        'At-Tirmidhi 761',
      ),
    ],
  ),
  FastOccasion(
    key: 'dhul_hijjah',
    nameAr: 'العشر الأوائل من ذي الحجة',
    nameEn: 'First days of Dhul Hijjah',
    whenAr: 'من ١ إلى ٩ ذي الحجة',
    whenEn: '1st to 9th of Dhul Hijjah',
    remindAr: 'غدًا من العشر الأوائل من ذي الحجة، والعمل الصالح فيها عظيم',
    remindEn:
        'Tomorrow is one of the first ten days of Dhul Hijjah, the best days for good deeds',
    matches: (h, w) => h.hMonth == 12 && h.hDay >= 1 && h.hDay <= 8,
    hadiths: const [
      FastHadith(
        'ما من أيامٍ العملُ الصالحُ فيهنَّ أحبُّ إلى اللهِ من هذه الأيامِ العشرِ',
        'There are no days in which good deeds are more beloved to Allah than these ten days.',
        'رواه أبو داود (2438) والترمذي (757)، وأصله في البخاري (969)',
        'Abu Dawud 2438, At-Tirmidhi 757; its origin is in Al-Bukhari 969',
      ),
    ],
  ),
  FastOccasion(
    key: 'arafah',
    nameAr: 'يوم عرفة',
    nameEn: 'The Day of Arafah',
    whenAr: '٩ ذي الحجة',
    whenEn: '9th of Dhul Hijjah',
    remindAr: 'غدًا يوم عرفة، وصيامه يكفّر سنتين',
    remindEn: 'Tomorrow is the Day of Arafah; fasting it expiates two years',
    matches: (h, w) => h.hMonth == 12 && h.hDay == 9,
    hadiths: const [
      FastHadith(
        'صيامُ يومِ عرفةَ، أحتسبُ على اللهِ أن يُكفِّرَ السنةَ التي قبلَه والسنةَ التي بعدَه',
        'Fasting the Day of Arafah, I hope from Allah, expiates the year before it and the year after it.',
        'رواه مسلم (1162)',
        'Muslim 1162',
      ),
    ],
  ),
  FastOccasion(
    key: 'muharram',
    nameAr: 'شهر الله المحرّم',
    nameEn: 'The month of Muharram',
    whenAr: 'الإكثار من الصيام في شهر محرّم',
    whenEn: 'Fasting often in Muharram',
    remindAr: 'غدًا يبدأ شهر الله المحرّم، ويُستحب الإكثار من الصيام فيه',
    remindEn:
        "Tomorrow begins Allah's month of Muharram; fasting often in it is recommended",
    matches: (h, w) => h.hMonth == 1 && h.hDay == 1,
    hadiths: const [
      FastHadith(
        'أفضلُ الصيامِ بعدَ رمضانَ شهرُ اللهِ المحرَّمُ',
        "The best fasting after Ramadan is in Allah's month, al-Muharram.",
        'رواه مسلم (1163)',
        'Muslim 1163',
      ),
    ],
  ),
  FastOccasion(
    key: 'ashura',
    nameAr: 'يوم عاشوراء',
    nameEn: 'The Day of Ashura',
    whenAr: '١٠ محرّم، ويُستحب صيام ٩ معه',
    whenEn: '10th of Muharram, with the 9th as well',
    remindAr: 'غدًا من صيام عاشوراء (٩ و١٠ محرّم)',
    remindEn: 'Tomorrow is a day of the Ashura fast (9th and 10th of Muharram)',
    matches: (h, w) => h.hMonth == 1 && (h.hDay == 9 || h.hDay == 10),
    hadiths: const [
      FastHadith(
        'وصيامُ يومِ عاشوراءَ، أحتسبُ على اللهِ أن يُكفِّرَ السنةَ التي قبلَه',
        'Fasting the Day of Ashura, I hope from Allah, expiates the year before it.',
        'رواه مسلم (1162)',
        'Muslim 1162',
      ),
      FastHadith(
        'لئن بقيتُ إلى قابلٍ لأصومنَّ التاسعَ',
        'If I live until next year, I will fast the ninth (as well).',
        'رواه مسلم (1134)',
        'Muslim 1134',
      ),
    ],
  ),
  FastOccasion(
    key: 'shaban',
    nameAr: 'شهر شعبان',
    nameEn: "The month of Sha'ban",
    whenAr: 'الإكثار من الصيام في شهر شعبان',
    whenEn: "Fasting often in Sha'ban",
    remindAr: 'غدًا يبدأ شهر شعبان، وكان النبي ﷺ يكثر من الصيام فيه',
    remindEn: "Tomorrow begins Sha'ban; the Prophet ﷺ fasted much in it",
    matches: (h, w) => h.hMonth == 8 && h.hDay == 1,
    hadiths: const [
      FastHadith(
        'عن عائشة رضي الله عنها قالت: وما رأيتُه أكثرَ صيامًا منه في شعبانَ',
        'Aisha said: I never saw him fast more in any month than in Sha‘ban.',
        'رواه البخاري (1969) ومسلم (1156)',
        'Al-Bukhari 1969, Muslim 1156',
      ),
    ],
  ),
  FastOccasion(
    key: 'shawwal',
    nameAr: 'الست من شوال',
    nameEn: 'Six days of Shawwal',
    whenAr: 'ستة أيام في شهر شوال بعد العيد',
    whenEn: 'Six days in Shawwal after Eid',
    remindAr: 'من الغد يمكنك أن تبدأ صيام الست من شوال',
    remindEn: 'From tomorrow you can start fasting the six days of Shawwal',
    matches: (h, w) => h.hMonth == 10 && h.hDay == 2,
    hadiths: const [
      FastHadith(
        'من صامَ رمضانَ ثمَّ أتبعَه ستًّا من شوالٍ كان كصيامِ الدهرِ',
        'Whoever fasts Ramadan then follows it with six days of Shawwal, it is as if he fasted for a lifetime.',
        'رواه مسلم (1164)',
        'Muslim 1164',
      ),
    ],
  ),
  FastOccasion(
    key: 'dawud',
    nameAr: 'صيام داود عليه السلام',
    nameEn: 'The fast of Dawud (peace be upon him)',
    whenAr: 'يوم صيام ويوم إفطار، لمن يقدر عليه',
    whenEn: 'Fasting one day and not the next, for whoever is able',
    remindAr: '',
    remindEn: '',
    infoOnly: true,
    matches: _never,
    hadiths: const [
      FastHadith(
        'أحبُّ الصيامِ إلى اللهِ صيامُ داودَ، كان يصومُ يومًا ويُفطرُ يومًا',
        'The most beloved fasting to Allah is the fasting of Dawud: he fasted one day and did not fast the next.',
        'رواه البخاري (1131) ومسلم (1159)',
        'Al-Bukhari 1131, Muslim 1159',
      ),
    ],
  ),
];

/// أحاديث رمضان
const List<FastHadith> kRamadanHadiths = [
  FastHadith(
    'من صامَ رمضانَ إيمانًا واحتسابًا غُفِرَ له ما تقدَّمَ من ذنبِه',
    'Whoever fasts Ramadan out of faith and seeking reward, his past sins are forgiven.',
    'رواه البخاري (38) ومسلم (760)',
    'Al-Bukhari 38, Muslim 760',
  ),
  FastHadith(
    'تسحَّروا فإنَّ في السَّحورِ بركةً',
    'Take suhoor, for in suhoor there is blessing.',
    'رواه البخاري (1923) ومسلم (1095)',
    'Al-Bukhari 1923, Muslim 1095',
  ),
  FastHadith(
    'لا يزالُ الناسُ بخيرٍ ما عجَّلوا الفطرَ',
    'People will remain in goodness as long as they hasten to break the fast.',
    'رواه البخاري (1957) ومسلم (1098)',
    'Al-Bukhari 1957, Muslim 1098',
  ),
  FastHadith(
    'تحرَّوا ليلةَ القدرِ في الوترِ من العشرِ الأواخرِ من رمضانَ',
    'Seek Laylat al-Qadr in the odd nights of the last ten of Ramadan.',
    'رواه البخاري (2017)',
    'Al-Bukhari 2017',
  ),
];

/// دعاء الإفطار
const FastHadith kIftarDua = FastHadith(
  'ذهبَ الظمأُ، وابتلَّتِ العروقُ، وثبتَ الأجرُ إن شاءَ اللهُ',
  'The thirst is gone, the veins are moistened, and the reward is certain, if Allah wills.',
  'رواه أبو داود (2357)',
  'Abu Dawud 2357',
);

/// دعاء ليلة القدر
const FastHadith kQadrDua = FastHadith(
  'اللهمَّ إنكَ عفوٌّ تحبُّ العفوَ فاعفُ عني',
  'O Allah, You are Pardoning and love to pardon, so pardon me.',
  'رواه الترمذي (3513)',
  'At-Tirmidhi 3513',
);

/// دعاء رؤية الهلال
const FastHadith kHilalDua = FastHadith(
  'اللهمَّ أهْلِلْهُ علينا باليُمنِ والإيمانِ، والسلامةِ والإسلامِ، ربي وربُّكَ اللهُ',
  'O Allah, bring it over us with blessing and faith, safety and Islam. My Lord and your Lord is Allah.',
  'رواه الترمذي (3451)',
  'At-Tirmidhi 3451',
);

/// حسابات التاريخ الهجري للصيام
class Fasting {
  Fasting._();

  /// التاريخ الهجري لليوم، ويا تعديل المستخدم (-٢ لحد +٢)
  static HijriCalendar? hijri(DateTime day, int offset) {
    try {
      return HijriCalendar.fromDate(
        DateTime(day.year, day.month, day.day).add(Duration(days: offset)),
      );
    } catch (_) {
      return null; // خارج مدى التقويم
    }
  }

  /// أيام ما يجوز صيامها تطوعاً: العيدين وأيام التشريق
  static bool forbidden(HijriCalendar h) =>
      (h.hMonth == 10 && h.hDay == 1) ||
      (h.hMonth == 12 && h.hDay >= 10 && h.hDay <= 13);

  static bool isRamadan(DateTime day, int offset) =>
      hijri(day, offset)?.hMonth == 9;

  /// مناسبات الصيام المستحب اللي تصادف [day]
  static List<FastOccasion> occasionsOn(
    DateTime day,
    int offset, {
    Set<String>? only,
  }) {
    final h = hijri(day, offset);
    if (h == null || h.hMonth == 9 || forbidden(h)) return const [];
    return [
      for (final o in kFastOccasions)
        if (!o.infoOnly &&
            (only == null || only.contains(o.key)) &&
            o.matches(h, day.weekday))
          o,
    ];
  }

  /// أول يوم من رمضان القادم (أو الحالي) خلال سنة
  static DateTime? ramadanStart(DateTime today, int offset) {
    final base = DateTime(today.year, today.month, today.day);
    final h = hijri(base, offset);
    if (h == null) return null;
    if (h.hMonth == 9) return base.subtract(Duration(days: h.hDay - 1));
    for (var i = 1; i <= 360; i++) {
      final d = base.add(Duration(days: i));
      final hd = hijri(d, offset);
      if (hd != null && hd.hMonth == 9 && hd.hDay == 1) return d;
    }
    return null;
  }

  /// «وضع رمضان»: من قبل رمضان بيومين لحد آخر يوم منه. يرجّع أول يوم
  /// برمضان، أو null إذا اليوم برا هالفترة (بعد العيد يرجع كل شي مثل قبل)
  static DateTime? ramadanSeason(DateTime today, int offset) {
    final base = DateTime(today.year, today.month, today.day);
    final h = hijri(base, offset);
    if (h == null) return null;
    if (h.hMonth == 9) return base.subtract(Duration(days: h.hDay - 1));
    for (var i = 1; i <= 2; i++) {
      final d = base.add(Duration(days: i));
      final hd = hijri(d, offset);
      if (hd != null && hd.hMonth == 9 && hd.hDay == 1) return d;
    }
    return null;
  }

  /// أيام رمضان (من أوله لحد آخر يوم منه)
  static List<DateTime> ramadanDays(DateTime start, int offset) {
    final out = <DateTime>[];
    for (var i = 0; i < 31; i++) {
      final d = start.add(Duration(days: i));
      if (hijri(d, offset)?.hMonth != 9) break;
      out.add(d);
    }
    return out;
  }

  /// أقرب الأيام القادمة لكل مناسبة (خلال سنة)، للعرض بالشاشة
  static DateTime? nextDate(FastOccasion o, DateTime today, int offset) {
    final base = DateTime(today.year, today.month, today.day);
    for (var i = 0; i <= 360; i++) {
      final d = base.add(Duration(days: i));
      final h = hijri(d, offset);
      if (h == null || h.hMonth == 9 || forbidden(h)) continue;
      if (o.matches(h, d.weekday)) return d;
    }
    return null;
  }
}
