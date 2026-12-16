/// تذكير الصلاة على النبي ﷺ: حساب أوقات التذكير (اختياري بالكامل).
///
/// التذكير يتكرر كل يوم بنفس الأوقات، ونسكت قرب أوقات الصلاة إذا اختار
/// المستخدم هذا (بالتقريب، لأن الأوقات تتحدث كل ما ينفتح التطبيق).
class SalawatPlan {
  /// دقائق اليوم (من نص الليل) للتذكير اليومي
  final List<int> daily;

  /// تذكيرات زيادة يوم الجمعة بس
  final List<int> friday;
  const SalawatPlan(this.daily, this.friday);
}

/// الفترات المسموحة (بالدقائق)
const List<int> kSalawatEvery = [15, 30, 60, 120, 180];

SalawatPlan salawatPlan({
  required int every,
  required int from,
  required int to,
  bool fridayMore = false,
  List<int> prayerMinutes = const [],
  bool quietAtPrayers = true,
  int maxSlots = 120,
}) {
  every = every.clamp(15, 720);
  bool quiet(int m) =>
      quietAtPrayers && prayerMinutes.any((p) => m >= p - 10 && m <= p + 25);
  // إذا البداية بعد النهاية (مثلاً من ٨ المسا لحد ٢ الفجر) نلف على نص الليل
  final end = to > from ? to : to + 1440;
  final daily = <int>[];
  for (var m = from; m <= end; m += every) {
    final d = m % 1440;
    if (!quiet(d)) daily.add(d);
  }
  final friday = <int>[];
  if (fridayMore && every >= 30) {
    for (var m = from + every ~/ 2; m <= end; m += every) {
      final d = m % 1440;
      if (!quiet(d)) friday.add(d);
    }
  }
  // حد أعلى حتى ما نتجاوز عدد التنبيهات المسموح بالنظام
  if (daily.length + friday.length > maxSlots) {
    final keepDaily = daily.length.clamp(0, maxSlots);
    return SalawatPlan(
      daily.take(keepDaily).toList(),
      friday.take(maxSlots - keepDaily).toList(),
    );
  }
  return SalawatPlan(daily, friday);
}

class SalawatText {
  final String ar;
  final String en;
  const SalawatText(this.ar, this.en);
}

/// نصوص التذكير، تتبدّل كل مرة. كل نص بمصدره.
const List<SalawatText> kSalawatTexts = [
  SalawatText(
    'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'O Allah, send prayers, peace and blessings upon our Prophet Muhammad.',
  ),
  SalawatText(
    'قال ﷺ: «مَنْ صَلَّى عَلَيَّ وَاحِدَةً صَلَّى اللَّهُ عَلَيْهِ عَشْرًا» (رواه مسلم)',
    'The Prophet ﷺ said: "Whoever sends one prayer upon me, Allah sends ten upon him." (Muslim)',
  ),
  SalawatText(
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ (رواه البخاري ومسلم)',
    'O Allah, send prayers upon Muhammad and the family of Muhammad, as You sent prayers upon Ibrahim and the family of Ibrahim; You are Praiseworthy, Glorious. (Bukhari, Muslim)',
  ),
  SalawatText(
    '﴿إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ۚ يَا أَيُّهَا الَّذِينَ آمَنُوا صَلُّوا عَلَيْهِ وَسَلِّمُوا تَسْلِيمًا﴾ (الأحزاب: ٥٦)',
    '"Allah and His angels send blessings upon the Prophet. O you who believe, send blessings upon him and greet him with peace." (Al-Ahzab 33:56)',
  ),
];

/// نص الجمعة
const SalawatText kSalawatFriday = SalawatText(
  'قال ﷺ: «إِنَّ مِنْ أَفْضَلِ أَيَّامِكُمْ يَوْمَ الْجُمُعَةِ … فَأَكْثِرُوا عَلَيَّ مِنَ الصَّلَاةِ فِيهِ، فَإِنَّ صَلَاتَكُمْ مَعْرُوضَةٌ عَلَيَّ» (رواه أبو داود)',
  'The Prophet ﷺ said: "Among the best of your days is Friday … so send many prayers upon me on it, for your prayers are presented to me." (Abu Dawud)',
);
