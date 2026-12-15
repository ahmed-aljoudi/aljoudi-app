import '../l10n/lang_base.dart';

/// قرّاء التلاوة آية بآية (حتى تسمع آية وحدة أو مقطع وتكرره للحفظ).
/// المصدر: خدمة alquran.cloud / cdn.islamic.network المفتوحة للتطبيقات.
/// الاسم والبلد بس، بدون أي شي ثاني.
class AyahReciter {
  final String id; // معرّف النسخة بالخدمة
  final String nameAr, nameEn, countryAr, countryEn;
  final int high; // أعلى جودة متوفرة (kbps)
  final int? low; // جودة أقل توفّر النت
  const AyahReciter(
    this.id,
    this.nameAr,
    this.nameEn,
    this.countryAr,
    this.countryEn,
    this.high, [
    this.low,
  ]);

  String name(String lang) => isArabicBase(lang) ? nameAr : nameEn;
  String country(String lang) => isArabicBase(lang) ? countryAr : countryEn;

  int bitrate(bool saveData) => saveData ? (low ?? high) : high;

  /// [global] رقم الآية من ١ إلى ٦٢٣٦
  String url(int global, {bool saveData = false}) =>
      'https://cdn.islamic.network/quran/audio/${bitrate(saveData)}/$id/$global.mp3';
}

const kAyahSource = 'alquran.cloud (cdn.islamic.network)';

const List<AyahReciter> kAyahReciters = [
  AyahReciter(
    'ar.alafasy',
    'مشاري العفاسي',
    'Mishary Alafasy',
    'الكويت',
    'Kuwait',
    128,
    64,
  ),
  AyahReciter(
    'ar.husary',
    'محمود خليل الحصري',
    'Mahmoud Khalil Al-Husary',
    'مصر',
    'Egypt',
    128,
    64,
  ),
  AyahReciter(
    'ar.husarymujawwad',
    'الحصري (مجوّد)',
    'Al-Husary (Mujawwad)',
    'مصر',
    'Egypt',
    128,
    64,
  ),
  AyahReciter(
    'ar.abdulsamad',
    'عبد الباسط عبد الصمد',
    'Abdul Basit Abdul Samad',
    'مصر',
    'Egypt',
    64,
  ),
  AyahReciter(
    'ar.muhammadjibreel',
    'محمد جبريل',
    'Muhammad Jibreel',
    'مصر',
    'Egypt',
    128,
  ),
  AyahReciter(
    'ar.mahermuaiqly',
    'ماهر المعيقلي',
    'Maher Al-Muaiqly',
    'السعودية',
    'Saudi Arabia',
    128,
    64,
  ),
  AyahReciter(
    'ar.abdurrahmaansudais',
    'عبد الرحمن السديس',
    'Abdul Rahman Al-Sudais',
    'السعودية',
    'Saudi Arabia',
    192,
    64,
  ),
  AyahReciter(
    'ar.saoodshuraym',
    'سعود الشريم',
    'Saud Al-Shuraim',
    'السعودية',
    'Saudi Arabia',
    64,
  ),
  AyahReciter(
    'ar.ahmedajamy',
    'أحمد العجمي',
    'Ahmed Al-Ajamy',
    'السعودية',
    'Saudi Arabia',
    128,
    64,
  ),
  AyahReciter(
    'ar.muhammadayyoub',
    'محمد أيوب',
    'Muhammad Ayyoub',
    'السعودية',
    'Saudi Arabia',
    128,
  ),
  AyahReciter(
    'ar.hudhaify',
    'علي الحذيفي',
    'Ali Al-Hudhaify',
    'السعودية',
    'Saudi Arabia',
    128,
    32,
  ),
  AyahReciter(
    'ar.shaatree',
    'أبو بكر الشاطري',
    'Abu Bakr Al-Shatri',
    'السعودية',
    'Saudi Arabia',
    128,
    64,
  ),
  AyahReciter(
    'ar.abdullahbasfar',
    'عبد الله بصفر',
    'Abdullah Basfar',
    'السعودية',
    'Saudi Arabia',
    192,
    32,
  ),
  AyahReciter(
    'ar.hanirifai',
    'هاني الرفاعي',
    'Hani Ar-Rifai',
    'السعودية',
    'Saudi Arabia',
    192,
    64,
  ),
  AyahReciter(
    'ar.aymanswoaid',
    'أيمن سويد (للتعليم)',
    'Ayman Suwaid (teaching)',
    'سوريا',
    'Syria',
    64,
  ),
];

AyahReciter ayahReciterById(String id) => kAyahReciters.firstWhere(
  (r) => r.id == id,
  orElse: () => kAyahReciters.first,
);
