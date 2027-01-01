import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../config/media_config.dart';
import '../theme/app_theme.dart';
import '../models/city.dart';
import '../data/adhkar_data.dart';
import '../l10n/strings.dart';
import 'player_service.dart';
import 'alert_sounds.dart';
import 'day_summary.dart';
import 'journal_file.dart';
import 'quran_service.dart';
import 'salawat.dart' show nearestDhikrEvery;
import 'system_service.dart';
import 'tajweed.dart';
import 'tarteel_log.dart';

/// طرق حساب مواقيت الصلاة المتاحة بالإعدادات
class CalcMethodOption {
  final String key;
  final String name;
  const CalcMethodOption(this.key, this.name);
}

const List<CalcMethodOption> kCalcMethods = [
  CalcMethodOption('iraq', 'التقويم الرسمي بالعراق'),
  CalcMethodOption('mwl', 'رابطة العالم الإسلامي'),
  CalcMethodOption('jafari', 'معهد ليفا - قم'),
  CalcMethodOption('umm_al_qura', 'أم القرى (مكة المكرمة)'),
  CalcMethodOption('egyptian', 'الهيئة المصرية العامة للمساحة'),
  CalcMethodOption('karachi', 'جامعة العلوم الإسلامية - كراتشي'),
  CalcMethodOption('kuwait', 'الكويت'),
  CalcMethodOption('qatar', 'قطر'),
  CalcMethodOption('dubai', 'دبي'),
  CalcMethodOption('turkiye', 'تركيا (ديانت)'),
  CalcMethodOption('tehran', 'معهد الجيوفيزياء - طهران'),
  CalcMethodOption('isna', 'أمريكا الشمالية (ISNA)'),
  CalcMethodOption('moonsighting', 'لجنة رؤية الهلال (Moonsighting)'),
  CalcMethodOption('singapore', 'سنغافورة وماليزيا وبروناي'),
  CalcMethodOption('indonesia', 'إندونيسيا (كمنتريان أغاما)'),
  CalcMethodOption('france', 'فرنسا (UOIF)'),
  CalcMethodOption('russia', 'روسيا'),
  CalcMethodOption('jordan', 'الأردن'),
  CalcMethodOption('algeria', 'الجزائر'),
  CalcMethodOption('morocco', 'المغرب'),
  CalcMethodOption('tunisia', 'تونس'),
  CalcMethodOption('gulf', 'منطقة الخليج'),
];

/// طريقة الحساب المناسبة لكل دولة (تنختار تلقائياً لما يختار مكان جديد،
/// ويقدر يغيّرها بعدين). الدول اللي مو موجودة هنا: رابطة العالم الإسلامي.
const Map<String, String> kCountryMethods = {
  'IQ': 'iraq',
  'SA': 'umm_al_qura',
  'YE': 'umm_al_qura',
  'EG': 'egyptian',
  'SD': 'egyptian',
  'LY': 'egyptian',
  'SY': 'egyptian',
  'LB': 'egyptian',
  'PS': 'egyptian',
  'SO': 'egyptian',
  'PK': 'karachi',
  'IN': 'karachi',
  'BD': 'karachi',
  'AF': 'karachi',
  'KW': 'kuwait',
  'QA': 'qatar',
  'AE': 'dubai',
  'BH': 'gulf',
  'OM': 'gulf',
  'TR': 'turkiye',
  'AZ': 'turkiye',
  'IR': 'tehran',
  'US': 'isna',
  'CA': 'isna',
  'GB': 'moonsighting',
  'IE': 'moonsighting',
  'MY': 'singapore',
  'SG': 'singapore',
  'BN': 'singapore',
  'ID': 'indonesia',
  'FR': 'france',
  'RU': 'russia',
  'JO': 'jordan',
  'DZ': 'algeria',
  'MA': 'morocco',
  'TN': 'tunisia',
};

/// أسماء الأوقات المحفوظة بالتعديلات اليدوية
const List<String> kPrayerKeys = [
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

/// وقت الإقامة الافتراضي (دقائق بعد الأذان). يقدر المستخدم يغيّره لكل صلاة.
const Map<String, int> kIqamaDefaults = {
  'fajr': 20,
  'dhuhr': 15,
  'asr': 15,
  'maghrib': 10,
  'isha': 15,
};

/// الصامت التلقائي: كم دقيقة يبقى هزاز بعد الإقامة (الفجر أطول)
const Map<String, int> kSilentAfterIqamaDefaults = {
  'fajr': 30,
  'dhuhr': 10,
  'asr': 10,
  'maghrib': 10,
  'isha': 10,
};

/// كل إعدادات التطبيق ومحفوظاته بمكان واحد.
/// تنحفظ على الجهاز نفسه فقط، وما تطلع لأي مكان.
/// الأهداف اللي تنختار أول مرة (يكدر يغيّرها)
const List<String> kDefaultGoals = [
  'five_prayers',
  'morning_adhkar',
  'evening_adhkar',
  'quran_page',
  'salawat',
];

class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;

  /// للنسخة الاحتياطية بس
  SharedPreferences get prefs => _prefs;

  /// بعد استرجاع نسخة احتياطية: يقرا كل شي من جديد
  void reloadAll() {
    _load();
    tarteel.reload();
    notifyListeners();
  }

  int cityIndex = 0;
  City?
  customPlace; // مكان من البحث أو من موقع الجهاز (null = مدينة عراقية من القائمة)
  String methodKey = 'mwl';
  bool hanafiAsr = false;
  Map<String, int> offsets = {for (final k in kPrayerKeys) k: 0};
  bool notifyBefore = true;
  bool notifyAtAdhan = true;
  int minutesBefore = 10;
  double textScale = 1.0;
  double quranFontSize = 28;
  String quranFontId = 'madinah3'; // خط المصحف (مصحف المدينة ٣٫٠ افتراضي)
  int lastQuranPage = 0; // 0 = بعد ما قرى
  int lastQuranSurah = 0; // آخر آية وقف عندها (0 = ما اكو)
  int lastQuranAyah = 0;
  // أهدافي اليوم: الأهداف اللي اختارها، وشنو خلّص منها اليوم
  List<String> goalsSelected = List.of(kDefaultGoals);
  String goalsDay = '';
  List<String> goalsDone = [];
  List<String> goalsFullDays = []; // الأيام اللي كمّل بيها كل أهدافه
  List<String> goalsExcuseDays =
      []; // أيام العذر (مرض، سفر...): ما تكسر السلسلة
  String fridayKey = ''; // تاريخ الجمعة اللي علاماته محفوظة
  List<String> fridayDone = []; // سنن الجمعة اللي أشّر عليها
  String kidsKey = ''; // يوم نجوم ركن الأطفال
  List<String> kidsDone = []; // النجوم اللي أخذها الطفل اليوم
  int autoTurnSecs = 60; // التصفح التلقائي للمصحف: كل كم ثانية يقلب صفحة
  int stopSurah = 0; // علامة التوقف اللي يختارها هو بنفسه (0 = ما اكو)
  int stopAyah = 0;
  int lastHeardSurah = 0; // آخر آية سمعها بالتلاوة آية بآية
  int lastHeardAyah = 0;
  String ayahReciter = 'ar.alafasy';
  bool ayahSaveData = false; // جودة أقل حتى يوفّر النت
  // الآيات اللي يسمعها تنحفظ بالتلفون وهي تشتغل: المرة الجاية من الجهاز
  // بدون نت وبدون تقطيع (أحمد ٢٥ ك١: «كان ينزل ويصير بجهاز»)
  bool ayahKeep = true;
  bool followAudio = true; // المصحف يقلب الصفحة ويا الآية اللي تنقرى
  Map<String, int> tasbeeh = {};

  /// اهتزاز السبحة والأذكار: off / light / medium
  String tasbeehHaptic = 'light';

  /// طقّة حبّة خفيفة ويا كل عدّة (مطفية من الأساس)
  bool tasbeehClick = false;

  /// الهدف: نبضة أقوى كل ما يوصله (٣٣ أو ٩٩ أو ١٠٠ أو ١٠٠٠)
  int tasbeehTarget = 33;

  /// العدّ بأزرار الصوت داخل وضع العدّ بدون نظر
  bool tasbeehVolumeKeys = false;

  /// تسبيحات يكتبها المستخدم بنفسه، كل وحدة بهدفها (اختياري بالكامل)
  List<CustomTasbeeh> tasbeehCustom = [];
  bool onboardingDone = false;
  // بطاقة "خلي الأذان يرن دائماً" بالرئيسية: ما تطلع قبل هذا الوقت (0 = تطلع، -1 = أبداً)
  int reliabilityNudgeAfter = 0;

  // ---------- اللغة ----------
  String language = 'ar';

  // ---------- الاستماع ----------
  int? reciterId; // القارئ المختار لتلاوة المصحف
  int? moshafId;
  String reciterName = '';

  // ---------- المصحف ----------
  int mushafColor = kDefaultMushafColor; // رقم لون صفحة المصحف من kMushafColors
  bool nightMode = false;

  /// شكل التطبيق: 'system' يتبع الموبايل، 'light' نهاري، 'dark' ليلي
  String appTheme = 'system';

  /// «شاشة الجودي» فوق قفل الموبايل (اختيارية، مطفأة بالأصل): ساعة كبيرة
  /// للصلاة القادمة والمسبحة، تطلع كل ما يشتغل الموبايل.
  bool get lockScreenOn =>
      AppConfig.lockScreenFeature && (_prefs.getBool('lockScreenOn') ?? false);

  /// كانت شغّالة بنسخة قديمة وهسه مؤجلة: نطفيها بهدوء
  Future<void> dropLockScreenIfOff() async {
    if (AppConfig.lockScreenFeature) return;
    if (_prefs.getBool('lockScreenOn') ?? false) {
      await _prefs.setBool('lockScreenOn', false);
    }
  }

  /// إشعار الأوقات العادي بقفل الشاشة: يختفي لما «شاشة الجودي» شغالة،
  /// لأن إشعارها الكبير يبين نفس الأوقات (حتى ما يطلعون مرتين)
  bool get lockTimesShown => lockTimesOn && !lockScreenOn;
  String get lockScreenFace => _prefs.getString('lockScreenFace') ?? 'dial';
  String get lockScreenColor => _prefs.getString('lockScreenColor') ?? 'red';

  /// تصميم «شاشة الجودي»: الأصلي، شبابي، رجالي، نسائي (lib/lock/lock_screen.dart)
  String get lockScreenStyle =>
      _prefs.getString('lockScreenStyle') ?? 'classic';
  Future<void> setLockScreen({
    bool? on,
    String? face,
    String? color,
    String? style,
  }) async {
    if (on != null) await _prefs.setBool('lockScreenOn', on);
    if (style != null) await _prefs.setString('lockScreenStyle', style);
    if (face != null) await _prefs.setString('lockScreenFace', face);
    if (color != null) await _prefs.setString('lockScreenColor', color);
    notifyListeners();
  }

  /// صوت طقّة الخرزة لمسبحة شاشة القفل (مشغّل من الأساس، ويطفّى من زر بنفس الشاشة).
  /// النوع نفسه اللي اختاره بالإعدادات، وإذا مطفي هناك: خشب.
  bool get lockTasbeehSound => _prefs.getBool('lockTasbeehSound') ?? true;
  String get lockTasbeehBead =>
      !lockTasbeehSound ? 'off' : (beadSound == 'off' ? 'wood' : beadSound);
  Future<void> setLockTasbeehSound(bool v) async {
    await _prefs.setBool('lockTasbeehSound', v);
    notifyListeners();
  }

  /// الاستماع: «ويا المصحف» (الصفحة تقلب) لو «صوت بس». الأساس ويا المصحف
  bool get listenWithMushaf => _prefs.getBool('listenWithMushaf') ?? true;
  Future<void> setListenWithMushaf(bool v) async {
    await _prefs.setBool('listenWithMushaf', v);
    notifyListeners();
  }

  /// قسم أحكام التجويد: قارئ الأمثلة (الحصري افتراضيًا، تلاوته واضحة للتعليم)
  String get tajweedReciter =>
      _prefs.getString('tajweedReciter') ?? 'ar.husary';
  Future<void> setTajweedReciter(String id) async {
    await _prefs.setString('tajweedReciter', id);
    notifyListeners();
  }

  /// قسم التفسير: أي تفسير صوتي اختار (null = المختصر إذا موجود)
  int? get tafsirAudioId => _prefs.getInt('tafsirAudioId');
  Future<void> setTafsirAudioId(int id) async {
    await _prefs.setInt('tafsirAudioId', id);
    notifyListeners();
  }

  /// الاستماع ثلاث أقسام، كل واحد وحده (أحمد ٢٥ ك١: «اعزل كل واحد وحد»):
  /// 'mushaf' تلاوة ويا المصحف، 'tafsir' التفسير الصوتي، 'audio' صوت فقط
  String get listenMode =>
      _prefs.getString('listenMode') ?? (listenWithMushaf ? 'mushaf' : 'audio');
  Future<void> setListenMode(String v) async {
    await _prefs.setString('listenMode', v);
    if (v != 'tafsir') await _prefs.setBool('listenWithMushaf', v == 'mushaf');
    notifyListeners();
  }

  /// الأذكار: من يخلص عدد ذكر، الشاشة تنزل للذكر اللي بعده (مشغّل من الأساس)
  bool get adhkarAutoNext => _prefs.getBool('adhkarAutoNext') ?? true;
  Future<void> setAdhkarAutoNext(bool v) async {
    await _prefs.setBool('adhkarAutoNext', v);
    notifyListeners();
  }

  /// سألناه مرة وحدة ينزّل المصحف المطبوع لو لا (حتى ما نعيد السؤال)
  /// سألناه مرة وحدة يسمح بالتوقيت الدقيق للأذان (حتى ما نعيد السؤال)
  bool get exactAsked => _prefs.getBool('exactAsked') ?? false;
  Future<void> setExactAsked() => _prefs.setBool('exactAsked', true);

  bool get printedOffered => _prefs.getBool('printedOffered') ?? false;
  Future<void> setPrintedOffered() => _prefs.setBool('printedOffered', true);

  /// المصحف المطبوع: صفحات مصحف المدينة من مجمع الملك فهد بدل الخط
  /// (اختياري، والصفحات تنزل بس لمن يختارها)
  /// تكبير صفحة المصحف المطبوع من أزرار الشريط فوق (١ = حجم الصفحة)
  double get printedZoom =>
      (_prefs.getDouble('printedZoom') ?? 1.0).clamp(1.0, 2.5).toDouble();
  Future<void> setPrintedZoom(double v) async {
    await _prefs.setDouble('printedZoom', v.clamp(1.0, 2.5).toDouble());
    notifyListeners();
  }

  bool get printedMushaf => _prefs.getBool('printedMushaf') ?? false;
  Future<void> setPrintedMushaf(bool v) async {
    await _prefs.setBool('printedMushaf', v);
    notifyListeners();
  }

  /// ليلي أسود كامل بدل الليلي الملوّن (اختياري، لشاشات AMOLED)
  bool get blackNight => _prefs.getBool('blackNight') ?? false;
  Future<void> setBlackNight(bool v) async {
    await _prefs.setBool('blackNight', v);
    notifyListeners();
  }

  /// مجموعة ألوان التطبيق (kPalettes)، الافتراضية الدافئة
  String colorTheme = 'teal'; // أول تنصيب: ألوان هادئة

  /// درجة الألوان: light فاتح، mid وسط (الافتراضي)، deep غامق
  String colorShade = 'mid';

  /// "لونك الخاص" من دائرة قوس قزح (ARGB)، 0 = ما اختار بعد
  int customColor = 0;

  /// لون صفحة المصحف الخاص (ARGB)، 0 = ما اختار. يشتغل لما
  /// [mushafColor] يساوي عدد الألوان الجاهزة.
  int mushafCustomColor = 0;

  /// شكل الواجهة: flat مسطّح (الافتراضي)، 3d مجسّم، soft ناعم بارز
  String uiStyle = 'flat';

  /// خلفية بطاقة الصلاة بالرئيسية (مشهد جامع مرسوم)، none بدون
  String homeScene = 'none';

  /// مسار صورة الخلفية اللي اختارها المستخدم من موبايله ('' = ماكو)
  String userBgPath = '';
  bool tajweedColors = false; // تلوين أحكام التجويد بالمصحف
  bool tajweedCalm = true; // ألوان التجويد هادئة (أو زاهية)
  /// علامة «سجدة تلاوة» أسفل صفحة المصحف اللي بيها سجدة (اختياري، مطفي)
  bool sajdahReminder = false;
  int quranGoalMin = 5; // هدف القراءة اليومي بالدقائق (0 = مطفي)
  String quranReadDay = '';
  int quranReadSecs = 0; // كم ثانية قرى اليوم
  String lastAdhkarId = ''; // آخر قسم أذكار فتحه
  bool adhkarCards = true; // شكل صفحة الأذكار: بطاقات بصور أو قائمة
  String ayahMarker =
      'frame'; // شكل رقم الآية: frame / maroon / bronze / classic
  bool quranLargePrint = false; // خط كبير وكلمات أقل بالسطر
  bool keepScreenOn = true;

  /// اتجاه شاشة المصحف: auto (يدور ويا الموبايل)، portrait، landscape
  String quranOrientation = 'auto';

  /// السورة تنفتح لوحدها من قائمة السور (بدون السور اللي وياها بنفس الصفحة)
  bool quranSurahAlone = true;

  /// المصحف ياخذ الشاشة كلها، والأزرار تطلع بدكّة على الشاشة
  bool quranFullScreen = true;

  /// دكّة على رقم الآية تحط علامة «وصلت هنا» (أو تشيلها)
  bool quranTapNumberStop = true;

  /// القراءة بالتمرير العمودي بدل قلب الصفحات
  bool quranScroll = false;

  /// الآيات المفضلة (كل آية لوحدها)
  List<QuranBookmark> favAyahs = [];

  /// «ملاحظتي» على الآيات المحفوظة: 'سورة:آية' → النص. على الجهاز فقط
  /// وتدخل بالنسخة الاحتياطية.
  Map<String, String> ayahNotes = {};

  /// «مذكراتي» بـ«محفوظاتي»: كتابات يكتبها لنفسه، على الجهاز فقط.
  /// ما تدخل بالنسخة الاحتياطية إلا إذا شغّل journalInBackup.
  List<JournalEntry> journal = [];
  bool journalInBackup = false;
  bool showTranslation = false;
  String translationId = 'qenc:english_saheeh';
  String tafsirId = 'qenc:arabic_mokhtasar';
  List<QuranBookmark> bookmarks = [];

  // ---------- الآيات المفضلة ----------
  bool isFavAyah(int surah, int ayah) =>
      favAyahs.any((b) => b.surah == surah && b.ayah == ayah);

  Future<void> _saveFavAyahs() async {
    await _prefs.setString(
      'favAyahs',
      jsonEncode(favAyahs.map((b) => b.toJson()).toList()),
    );
    notifyListeners();
  }

  /// يضيف الآية للمفضلة أو يشيلها؛ يرجّع true إذا صارت مفضلة
  Future<bool> toggleFavAyah(int surah, int ayah, {int page = 1}) async {
    if (isFavAyah(surah, ayah)) {
      await removeFavAyah(surah, ayah);
      return false;
    }
    favAyahs.insert(0, QuranBookmark(page, surah, ayah, DateTime.now()));
    await _saveFavAyahs();
    return true;
  }

  Future<void> _saveJournal() async {
    final text = jsonEncode([for (final e in journal) e.toJson()]);
    // بملف لحالها (ما تدخل بنسخة Google)؛ وإذا ما نعرف المجلد، ويا الإعدادات
    if (JournalFile.ready && JournalFile.write(text)) {
      if (_prefs.containsKey('journal')) await _prefs.remove('journal');
    } else {
      await _prefs.setString('journal', text);
    }
    notifyListeners();
  }

  /// يضيف مذكرة جديدة أو يعدّل الموجودة (بنفس id)؛ النص الفارغ ما ينحفظ
  Future<void> saveJournalEntry(JournalEntry e) async {
    final t = e.text.trim();
    if (t.isEmpty) return;
    final x = JournalEntry(
      e.id,
      e.date,
      t.length > 5000 ? t.substring(0, 5000) : t,
    );
    final i = journal.indexWhere((j) => j.id == e.id);
    journal = [...journal];
    if (i >= 0) {
      journal[i] = x;
    } else {
      journal.insert(0, x);
    }
    await _saveJournal();
  }

  Future<void> removeJournalEntry(String id) async {
    journal = journal.where((j) => j.id != id).toList();
    await _saveJournal();
  }

  Future<void> setJournalInBackup(bool on) async {
    journalInBackup = on;
    await _prefs.setBool('journalInBackup', on);
    notifyListeners();
  }

  String? ayahNote(int surah, int ayah) => ayahNotes['$surah:$ayah'];

  /// يحفظ الملاحظة؛ النص الفارغ يمسحها
  Future<void> setAyahNote(int surah, int ayah, String text) async {
    final t = text.trim();
    ayahNotes = {...ayahNotes};
    if (t.isEmpty) {
      ayahNotes.remove('$surah:$ayah');
    } else {
      ayahNotes['$surah:$ayah'] = t.length > 2000 ? t.substring(0, 2000) : t;
    }
    await _prefs.setString('ayahNotes', jsonEncode(ayahNotes));
    notifyListeners();
  }

  Future<void> removeFavAyah(int surah, int ayah) async {
    favAyahs.removeWhere((b) => b.surah == surah && b.ayah == ayah);
    await _saveFavAyahs();
  }

  Future<void> setQuranTapNumberStop(bool v) async {
    quranTapNumberStop = v;
    await _prefs.setBool('quranTapNumberStop', v);
    notifyListeners();
  }

  Future<void> setWidgetTheme(String key) async {
    await pinLockDial();
    widgetTheme = key;
    await _prefs.setString('widgetTheme', key);
    notifyListeners();
  }

  /// حجم كتابة الويدجت وساعة الصلاة (وصورة قفل الشاشة)
  static const widgetSizes = ['normal', 'large', 'xl'];

  Future<void> setWidgetSize(String key) async {
    if (!widgetSizes.contains(key)) return;
    await pinLockDial();
    widgetSize = key;
    await _prefs.setString('widgetSize', key);
    notifyListeners();
  }

  Future<void> setReciteEngine(String engine, {String? model}) async {
    reciteEngine = engine == 'tarteel' ? 'tarteel' : 'google';
    await _prefs.setString('reciteEngine', reciteEngine);
    if (model != null) {
      tarteelModel = 'asr';
      await _prefs.setString('tarteelModel', tarteelModel);
    }
    notifyListeners();
  }

  Future<void> setAzkarVoice(String v) async {
    if (!const ['device', 'jumah', 'afasy'].contains(v)) return;
    azkarVoice = v;
    await _prefs.setString('azkarVoice', v);
    notifyListeners();
  }

  Future<void> setDhikrTts({
    String? voice,
    double? pitch,
    bool? recordings,
  }) async {
    if (recordings != null) {
      dhikrRecordings = recordings;
      await _prefs.setBool('dhikrRecordings', recordings);
    }
    if (voice != null) {
      dhikrTtsVoice = voice;
      await _prefs.setString('dhikrTtsVoice', voice);
    }
    if (pitch != null) {
      dhikrTtsPitch = pitch.clamp(0.5, 1.5);
      await _prefs.setDouble('dhikrTtsPitch', dhikrTtsPitch);
    }
    notifyListeners();
  }

  Future<void> setAdhkarAudio(bool v) async {
    adhkarAudioOn = v;
    await _prefs.setBool('adhkarAudioOn', v);
    notifyListeners();
  }

  Future<void> setAfterPrayerMinutes(int v) async {
    if (!kAfterPrayerMinutes.contains(v)) return;
    afterPrayerMinutes = v;
    await _prefs.setInt('afterPrayerMinutes', v);
    notifyListeners();
  }

  Future<void> setAfterOthers(bool v) async {
    afterOthersOn = v;
    await _prefs.setBool('afterOthersOn', v);
    notifyListeners();
  }

  Future<void> setQuranScroll(bool v) async {
    quranScroll = v;
    await _prefs.setBool('quranScroll', v);
    notifyListeners();
  }

  // ---------- الختمة ----------
  DateTime? khatmaStart; // null = ماكو ختمة
  int khatmaDays = 30;
  int khatmaPage = 0; // أبعد صفحة وصلها بالختمة

  // ---------- أصوات التنبيه ----------
  /// صوت تنبيه كل صلاة: default / silent / tone_soft / tone_bell / tone_short / adhan_xxx
  Map<String, String> prayerSounds = {};
  bool loudAlerts =
      true; // التنبيه على صوت المنبّه (عالي حتى لو صوت الوسائط واطي)

  // ---------- تنبيه الإقامة (اختياري) ----------
  bool iqamaOn = false;

  /// كم دقيقة بعد الأذان تكون الإقامة، لكل صلاة
  Map<String, int> iqamaMinutes = Map.of(kIqamaDefaults);
  String iqamaSound = 'tone_short';

  /// أصوات أذان اختارها المستخدم من ملفات بموبايله: id و name و uri
  List<Map<String, String>> customSounds = [];

  // ---------- الصامت التلقائي وقت الصلاة (اختياري، أندرويد) ----------
  bool silentOn = false;
  Set<String> silentPrayers = {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'};

  /// يبدي وية الأذان، ويبقى لحد ما تمر هاي الدقايق بعد الإقامة (لكل صلاة)
  Map<String, int> silentAfterIqama = Map.of(kSilentAfterIqamaDefaults);

  /// 'vibrate' اهتزاز، أو 'silent' صامت تام (يحتاج إذن "عدم الإزعاج")
  String silentMode = 'vibrate';

  // ---------- تنبيهات الأذكار ----------
  bool morningAdhkarOn = true;
  int morningAdhkarMinute = 7 * 60; // ٧ الصبح
  bool eveningAdhkarOn = true;
  int eveningAdhkarMinute = 17 * 60; // ٥ العصر
  bool sleepAdhkarOn = false;
  int sleepAdhkarMinute = 22 * 60; // ١٠ بالليل
  String adhkarSound = 'tone_soft';

  // ---------- تذكير الاستغفار والذكر ----------
  bool dhikrReminderOn = false;

  /// تذكير الصلاة على النبي ﷺ (مطفي من الأساس)
  bool salawatOn = false;
  int salawatEvery = 60; // بالدقائق
  int salawatFrom = 8 * 60;
  int salawatTo = 22 * 60;
  bool salawatQuietPrayers = true; // يسكت قرب أوقات الصلاة
  bool salawatFriday = true; // أكثر يوم الجمعة
  String salawatSound = 'tone_soft';

  /// كل كم دقيقة تذكير الاستغفار والذكر (من kDhikrEvery)
  int dhikrEvery = 180;
  String dhikrSound = 'tone_short';

  // ---------- وقت النوم: تسكت التذكيرات الدورية ----------
  /// الصلاة على النبي ﷺ والاستغفار يسكتون من [sleepFrom] لحد ما تمر
  /// [sleepAfterFajr] دقيقة بعد إقامة الفجر (أو لحد [sleepTo] إذا
  /// [sleepUntilFajr] مطفي). الأذان وتنبيهات الصلاة ما يتأثرون.
  bool sleepQuietOn = true;
  int sleepFrom = 22 * 60;
  bool sleepUntilFajr = true;
  int sleepAfterFajr = 30;
  int sleepTo = 6 * 60;

  // ---------- الصلوات المستحبة والتذكيرات الإضافية ----------
  bool fajrWakeOn = false; // منبّه قبل الفجر
  int fajrWakeMinutes = 30; // كم دقيقة قبل الفجر
  bool tahajjudOn = false; // قيام الليل بالثلث الأخير
  bool duhaOn = false; // صلاة الضحى
  bool sunriseOn = false; // تنبيه قبل الشروق (آخر وقت الفجر)
  int sunriseMinutes = 15; // كم دقيقة قبل الشروق
  bool forbiddenOn = false; // أوقات النهي عن النافلة بصفحة المواقيت (اختياري)
  bool witrOn = false; // الوتر
  int witrMinute = 22 * 60 + 30;
  bool rawatibOn = false; // تذكير بالسنن الرواتب ويا تنبيه الأذان
  bool afterFajrMaghribOn = true; // أذكار بعد صلاة الفجر والمغرب
  bool afterOthersOn = false; // أذكار بعد الظهر والعصر والعشاء (اختياري)

  /// بعد كم دقيقة من الأذان يجي تذكير أذكار بعد الصلاة (أحمد ٣١ ك١:
  /// «ضيف اختيار الدقايق»). الأصل ٢٠ مثل ما چان.
  int afterPrayerMinutes = 20;
  static const List<int> kAfterPrayerMinutes = [10, 15, 20, 30];
  bool adhkarAudioOn = true; // زر الصوت جنب كل ذكر
  /// صوت قارئ الأذكار (من أصوات الموبايل). فارغ = صوت الموبايل الافتراضي
  String dhikrTtsVoice = '';

  /// طبقة الصوت: ١ عادية، أقل = أعمق
  double dhikrTtsPitch = 1.0;

  /// صوت الأذكار المسجّل (أحمد ٣١ ك١: «الاثنين»): device صوت الهاتف (كما هو)،
  /// jumah محمد جمعة لكل ذكر، afasy مشاري العفاسي للصباح والمساء كاملة
  String azkarVoice = 'device';

  /// الدعاء اللي إله تسجيل حقيقي يشتغل بالتسجيل بدل صوت الموبايل
  bool dhikrRecordings = true;

  /// التسميع بالصوت: 'google' خدمة الموبايل (الأساس)، أو 'tarteel' نموذج
  /// ترتيل على الجهاز بدون نت (إذا نزّله)
  String reciteEngine = 'google';

  /// نموذج ترتيل المختار: 'tiny' أخف، 'base' أدق
  /// نموذج الترتيل: من ١.١٥.٠ واحد بس ('asr' = quran-asr-tiny)
  String tarteelModel = 'asr';
  bool dailyHadithOn = false; // حديث ونصيحة اليوم
  int dailyHadithMinute = 9 * 60;
  // طلب التقييم: مرة وحدة بس، بعد استعمال حقيقي (مو أول ما يفتح التطبيق)
  Set<String> usedDays = {};
  bool reviewAsked = false;

  /// ينبهه إذا نزل تحديث بالمتجر (اختياري، مشغّل بالبداية)
  bool updatePromptOn = true;
  int updateCheckedAt = 0;
  bool kahfOn = false; // تذكير سورة الكهف صباح الجمعة
  bool lockTimesOn = false; // أوقات الصلاة بقفل الشاشة (إشعار هادئ)
  bool lockCountdown = true; // عدّاد الوقت الباقي للصلاة الجاية
  bool lockClock = false; // ساعة كبيرة بإشعار قفل الشاشة بدل الأرقام

  /// ألوان الويدجت وساعة الصلاة (المفاتيح بملف widget_themes.dart)
  String widgetTheme = 'warm';

  /// حجم الويدجت والساعة: عادي، كبير (الافتراضي حتى يقرون بسهولة)، كبير جداً
  String widgetSize = 'large';
  bool duaForUsOn =
      true; // تذكير أسبوعي بالدعاء لصاحب التطبيق (الجمعة بعد العصر)
  int kahfMinute = 9 * 60;
  bool khatmaRemindOn = false; // تذكير الورد اليومي للختمة
  int khatmaRemindMinute = 20 * 60;

  // ---------- الصيام ورمضان ----------
  /// تعديل التاريخ الهجري بالأيام (-٢ لحد +٢) حسب إعلان بلدك
  int hijriOffset = 0;

  /// تصحيح يدوي اختياري للبوصلة بالدرجات (صفر = بدون تصحيح).
  double qiblaOffset = 0;

  /// اهتزاز خفيف لما يصير الموبايل باتجاه القبلة (اختياري)
  bool qiblaVibrate = true;

  /// شكل البوصلة: 0 كلاسيكي، 1 أخضر هادئ، 2 ليلي
  int qiblaStyle = 0;

  /// وحدة المسافة إلى الكعبة: km أو mi أو both
  String qiblaUnit = 'both';

  /// تذكير دعاء الركوب لما يرتبط بلوتوث السيارة (مطفي بالأساس)
  bool carDuaOn = false;

  /// تذكير لما ينزل من السيارة (ينقطع البلوتوث)
  bool carOffOn = false;

  /// عناوين أجهزة السيارة اللي اختارها (فاضي = أي جهاز يبين سيارة)
  List<String> carDevices = [];

  /// ترتيب أقسام الرئيسية (فاضي = الترتيب الأصلي)
  List<String> homeOrder = [];

  /// الأقسام والبطاقات اللي أخفاها من الرئيسية
  Set<String> homeHidden = {};

  /// زر «كيف حال قلبك اليوم؟» بالرئيسية فوق «دعاء اليوم». أحمد ٣١ ك١:
  /// «كلهم يطلعون»: ظاهر بالأصل، واللي ما يريده يشيله من قلم الرئيسية
  bool heartOn = true;

  /// كم مربع بالسطر بالرئيسية (٢ أو ٣ أو ٤)
  int homeCols = 3;

  /// قارئ الشاشة يقرأ عدد التسبيح واتجاه القبلة بالصوت (مطفأ بالأصل)
  bool get speakA11y => _prefs.getBool('speakA11y') ?? false;
  Future<void> setSpeakA11y(bool v) async {
    await _prefs.setBool('speakA11y', v);
    notifyListeners();
  }

  /// لون العدّ التنازلي بالرئيسية: 'current' الحالي، 'white' أبيض،
  /// 'strip' أبيض على شريط غامق (أحمد فكرة ٩: «موافق»، الأصلي ما يتغير)
  /// رسوم بطاقات أذكار بعد الصلاة: 'times' رسوم أوقات الصلاة (الأساس من ١.١٥.٠،
  /// أحمد ٢٦ ك١: «تمام حلوات»)، 'classic' الرسوم السابقة
  String get prayerArt => _prefs.getString('prayerArt') ?? 'times';
  Future<void> setPrayerArt(String v) async {
    await _prefs.setString('prayerArt', v);
    notifyListeners();
  }

  /// شكل ركن الأطفال: 'icons' كما هو (الأساس)، 'day' رسوم دافئة،
  /// 'night' رسوم ليلية (أحمد ٣٠ ك١: صور لجود داخل التطبيق، كلها اختيارية)
  String get kidsLook {
    final v = _prefs.getString('kidsLook');
    return const ['icons', 'day', 'night'].contains(v) ? v! : 'icons';
  }

  Future<void> setKidsLook(String v) async {
    await _prefs.setString('kidsLook', v);
    notifyListeners();
  }

  String get countdownLook => _prefs.getString('countdownLook') ?? 'current';
  Future<void> setCountdownLook(String v) async {
    await _prefs.setString('countdownLook', v);
    notifyListeners();
  }

  /// اختار عدد المربعات بنفسه؟ (إذا لا، والخط كبير، نخليها مربعين)
  bool get homeColsSet => _prefs.containsKey('homeCols');

  /// الأقسام اللي اختارها تبين بالرئيسية (null = الأصلية kHomeMainDefault)
  List<String>? homeMain;

  /// شرحنا للمستخدم ليش نحتاج الموقع قبل طلب الإذن
  bool locationExplained = false;

  /// أيام الصيام المستحبة اللي يجي تذكيرها بالليلة اللي قبلها
  /// (المفاتيح من kFastOccasions بملف fasting_data.dart)
  /// سجل الصيام: يوم (yyyy-mm-dd) ← 'v' تطوع أو 'q' قضاء. على الموبايل بس.
  Map<String, String> fastLog = {};

  /// أيام القضاء الباقية اللي الشخص كتبها بنفسه
  int qadaOwed = 0;

  /// عدّاد قضاء الصلوات بـ«إنجاز اليوم». أحمد ٣١ ك١: «كلهم يطلعون»:
  /// ظاهر بالأصل، ويتشال بزر الإخفاء ويرجع بزر الإضافة.
  bool prayerQadaOn = true;
  int prayerQada = 0;

  /// عاشوراء تذكيرها اختياري: يشغّله بنفسه من الصيام (أحمد فكرة ٦: «موافق»)
  Set<String> fastReminders = {
    'arafah',
    'dhul_hijjah',
    'shawwal',
    'muharram',
    'shaban',
  };
  int fastRemindMinute = 21 * 60; // وقت تذكير الصيام بالليلة اللي قبل
  bool suhoorOn = true; // تذكير السحور برمضان
  int suhoorMinutes = 45; // قبل الفجر بكم دقيقة
  bool iftarOn = true; // تذكير الإفطار برمضان
  bool qadrOn = false; // تذكير ليالي العشر الأواخر

  City get city =>
      customPlace ?? kCities[cityIndex.clamp(0, kCities.length - 1)];

  String get methodName => kCalcMethods
      .firstWhere((m) => m.key == methodKey, orElse: () => kCalcMethods.first)
      .name;

  void _load() {
    cityIndex = _prefs.getInt('cityIndex') ?? 0;
    final cp = _prefs.getString('customPlace');
    // ١ ك٢ ٢٠٢٧: قيمة تالفة كانت توقف فتح التطبيق؛ هسه نرجع للمدينة المختارة
    try {
      customPlace = cp == null
          ? null
          : City.fromJson(Map<String, dynamic>.from(jsonDecode(cp) as Map));
    } catch (_) {
      customPlace = null;
    }
    currentTimeZone = city.timeZone;
    methodKey = _prefs.getString('methodKey') ?? defaultMethodFor(customPlace);
    hanafiAsr = _prefs.getBool('hanafiAsr') ?? false;
    final off = _prefs.getString('offsets');
    if (off != null) {
      try {
        final m = Map<String, dynamic>.from(jsonDecode(off) as Map);
        for (final k in kPrayerKeys) {
          offsets[k] = (m[k] as num?)?.toInt() ?? 0;
        }
      } catch (_) {
        for (final k in kPrayerKeys) {
          offsets[k] = 0;
        }
      }
    }
    notifyBefore = _prefs.getBool('notifyBefore') ?? true;
    notifyAtAdhan = _prefs.getBool('notifyAtAdhan') ?? true;
    minutesBefore = _prefs.getInt('minutesBefore') ?? 10;
    textScale = _prefs.getDouble('textScale') ?? 1.0;
    quranFontSize = _prefs.getDouble('quranFontSize') ?? 28;
    quranFontId =
        _prefs.getString('quranFontId') ?? AppTheme.defaultQuranFontId;
    // ٢٠ ك١ ٢٠٢٦: خط «أميري قرآن» يرسم الحركات بعيد عن حروفها، فالمصحف صار
    // يفتح بخط مصحف المدينة. مرة وحدة نحوّل اللي جان على الخط القديم
    // (هو كان الافتراضي)، وبعدها يكدر يرجع له من الإعدادات إذا يريد.
    if (!(_prefs.getBool('quranFontV2') ?? false)) {
      if (quranFontId == 'amiri_quran') {
        quranFontId = AppTheme.madinahFontId;
        _prefs.setString('quranFontId', quranFontId);
      }
      _prefs.setBool('quranFontV2', true);
    }
    lastQuranPage = _prefs.getInt('lastQuranPage') ?? 0;
    lastQuranSurah = _prefs.getInt('lastQuranSurah') ?? 0;
    lastQuranAyah = _prefs.getInt('lastQuranAyah') ?? 0;
    goalsSelected =
        _prefs.getStringList('goalsSelected') ?? List.of(kDefaultGoals);
    goalsDay = _prefs.getString('goalsDay') ?? '';
    goalsDone = _prefs.getStringList('goalsDone') ?? [];
    goalsFullDays = _prefs.getStringList('goalsFullDays') ?? [];
    goalsExcuseDays = _prefs.getStringList('goalsExcuseDays') ?? [];
    fridayKey = _prefs.getString('fridayKey') ?? '';
    fridayDone = _prefs.getStringList('fridayDone') ?? [];
    kidsKey = _prefs.getString('kidsKey') ?? '';
    kidsDone = _prefs.getStringList('kidsDone') ?? [];
    autoTurnSecs = _prefs.getInt('autoTurnSecs') ?? 60;
    stopSurah = _prefs.getInt('stopSurah') ?? 0;
    stopAyah = _prefs.getInt('stopAyah') ?? 0;
    lastHeardSurah = _prefs.getInt('lastHeardSurah') ?? 0;
    lastHeardAyah = _prefs.getInt('lastHeardAyah') ?? 0;
    ayahReciter = _prefs.getString('ayahReciter') ?? 'ar.alafasy';
    ayahSaveData = _prefs.getBool('ayahSaveData') ?? false;
    ayahKeep = _prefs.getBool('ayahKeep') ?? true;
    PlayerService.keepAyat = ayahKeep;
    followAudio = _prefs.getBool('followAudio') ?? true;
    tasbeehHaptic = _prefs.getString('tasbeehHaptic') ?? 'light';
    tasbeehClick = _prefs.getBool('tasbeehClick') ?? false;
    tasbeehTarget = _prefs.getInt('tasbeehTarget') ?? 33;
    tasbeehVolumeKeys = _prefs.getBool('tasbeehVolumeKeys') ?? false;
    tasbeehCustom = CustomTasbeeh.decode(_prefs.getString('tasbeehCustom'));
    final t = _prefs.getString('tasbeeh');
    if (t != null) {
      tasbeeh = Map<String, dynamic>.from(
        jsonDecode(t) as Map,
      ).map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    onboardingDone = _prefs.getBool('onboardingDone') ?? false;
    reliabilityNudgeAfter = _prefs.getInt('reliabilityNudgeAfter') ?? 0;

    language = _prefs.getString('language') ?? _deviceLanguage();
    reciterId = _prefs.getInt('reciterId');
    moshafId = _prefs.getInt('moshafId');
    reciterName = _prefs.getString('reciterName') ?? '';
    mushafColor = _prefs.getInt('mushafColor') ?? kDefaultMushafColor;
    nightMode = _prefs.getBool('nightMode') ?? false;
    appTheme = _prefs.getString('appTheme') ?? 'system';
    colorTheme = _prefs.getString('colorTheme') ?? 'teal';
    colorShade = _prefs.getString('colorShade') ?? 'mid';
    customColor = _prefs.getInt('customColor') ?? 0;
    mushafCustomColor = _prefs.getInt('mushafCustomColor') ?? 0;
    if (colorTheme == kCustomPaletteId && customColor == 0) {
      colorTheme = kDefaultPaletteId;
    }
    uiStyle = _prefs.getString('uiStyle') ?? 'flat';
    homeScene = _prefs.getString('homeScene') ?? 'none';
    userBgPath = _prefs.getString('userBgPath') ?? '';
    tajweedColors = _prefs.getBool('tajweedColors') ?? false;
    tajweedCalm = _prefs.getBool('tajweedCalm') ?? true;
    sajdahReminder = _prefs.getBool('sajdahReminder') ?? false;
    quranGoalMin = _prefs.getInt('quranGoalMin') ?? 5;
    quranReadDay = _prefs.getString('quranReadDay') ?? '';
    quranReadSecs = _prefs.getInt('quranReadSecs') ?? 0;
    lastAdhkarId = _prefs.getString('lastAdhkarId') ?? '';
    adhkarCards = _prefs.getBool('adhkarCards') ?? true;
    Tajweed.calm = tajweedCalm;
    ayahMarker = _prefs.getString('ayahMarker') ?? 'frame';
    quranLargePrint = _prefs.getBool('quranLargePrint') ?? false;
    keepScreenOn = _prefs.getBool('keepScreenOn') ?? true;
    quranOrientation = _prefs.getString('quranOrientation') ?? 'auto';
    quranSurahAlone = _prefs.getBool('quranSurahAlone') ?? true;
    quranFullScreen = _prefs.getBool('quranFullScreen') ?? true;
    quranTapNumberStop = _prefs.getBool('quranTapNumberStop') ?? true;
    quranScroll = _prefs.getBool('quranScroll') ?? false;
    showTranslation = _prefs.getBool('showTranslation') ?? false;
    translationId = migrateTranslation(
      _prefs.getString('translationId'),
      language,
    );
    tafsirId = migrateTafsir(_prefs.getString('tafsirId'));
    final b = _prefs.getString('bookmarks');
    if (b != null) {
      bookmarks = (jsonDecode(b) as List)
          .map(
            (e) => QuranBookmark.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    }
    journalInBackup = _prefs.getBool('journalInBackup') ?? false;
    final old = _prefs.getString('journal');
    var jr = JournalFile.ready ? JournalFile.read() : null;
    if (old != null && JournalFile.ready) {
      // نقل مرة وحدة من الإعدادات للملف (وإذا الملف ما انكتب تبقى مثل ما هي)
      if (jr == null && JournalFile.write(old)) jr = old;
      if (jr != null) _prefs.remove('journal');
    }
    jr ??= old;
    if (jr != null) {
      try {
        journal = [
          for (final m in jsonDecode(jr) as List)
            JournalEntry.fromJson(m as Map<String, dynamic>),
        ];
      } catch (_) {
        journal = [];
      }
    }
    final an = _prefs.getString('ayahNotes');
    if (an != null) {
      try {
        ayahNotes = (jsonDecode(an) as Map).map((k, v) => MapEntry('$k', '$v'));
      } catch (_) {
        ayahNotes = {};
      }
    }
    final fa = _prefs.getString('favAyahs');
    if (fa != null) {
      try {
        favAyahs = (jsonDecode(fa) as List)
            .map(
              (e) =>
                  QuranBookmark.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      } catch (_) {
        favAyahs = [];
      }
    }
    final ks = _prefs.getString('khatmaStart');
    khatmaStart = ks == null ? null : DateTime.tryParse(ks);
    khatmaDays = _prefs.getInt('khatmaDays') ?? 30;
    khatmaPage = _prefs.getInt('khatmaPage') ?? 0;
    final ps = _prefs.getString('prayerSounds');
    if (ps != null) {
      prayerSounds = Map<String, dynamic>.from(
        jsonDecode(ps) as Map,
      ).map((k, v) => MapEntry(k, v as String));
    }
    loudAlerts = _prefs.getBool('loudAlerts') ?? true;
    iqamaOn = _prefs.getBool('iqamaOn') ?? false;
    silentOn = _prefs.getBool('silentOn') ?? false;
    silentPrayers =
        (_prefs.getStringList('silentPrayers') ?? silentPrayers.toList())
            .toSet();
    final sa = _prefs.getString('silentAfterIqama');
    if (sa != null) {
      final m = Map<String, dynamic>.from(jsonDecode(sa) as Map);
      for (final k in kSilentAfterIqamaDefaults.keys) {
        silentAfterIqama[k] =
            (m[k] as num?)?.toInt() ?? kSilentAfterIqamaDefaults[k]!;
      }
    }
    silentMode = _prefs.getString('silentMode') ?? 'vibrate';
    iqamaSound = _prefs.getString('iqamaSound') ?? 'tone_short';
    try {
      customSounds = [
        for (final m
            in jsonDecode(_prefs.getString('customSounds') ?? '[]') as List)
          Map<String, String>.from(m as Map),
      ];
    } catch (_) {
      customSounds = [];
    }
    _syncCustomSounds();
    AlertSounds.hidden = hiddenSounds;
    _resetSoundsOnce();
    final iq = _prefs.getString('iqamaMinutes');
    if (iq != null) {
      final m = Map<String, dynamic>.from(jsonDecode(iq) as Map);
      for (final k in kIqamaDefaults.keys) {
        iqamaMinutes[k] = (m[k] as num?)?.toInt() ?? kIqamaDefaults[k]!;
      }
    }
    morningAdhkarOn = _prefs.getBool('morningAdhkarOn') ?? true;
    morningAdhkarMinute = _prefs.getInt('morningAdhkarMinute') ?? 7 * 60;
    eveningAdhkarOn = _prefs.getBool('eveningAdhkarOn') ?? true;
    eveningAdhkarMinute = _prefs.getInt('eveningAdhkarMinute') ?? 17 * 60;
    sleepAdhkarOn = _prefs.getBool('sleepAdhkarOn') ?? false;
    sleepAdhkarMinute = _prefs.getInt('sleepAdhkarMinute') ?? 22 * 60;
    adhkarSound = _prefs.getString('adhkarSound') ?? 'tone_soft';
    dhikrReminderOn = _prefs.getBool('dhikrReminderOn') ?? false;
    salawatOn = _prefs.getBool('salawatOn') ?? false;
    salawatEvery = _prefs.getInt('salawatEvery') ?? 60;
    salawatFrom = _prefs.getInt('salawatFrom') ?? 8 * 60;
    salawatTo = _prefs.getInt('salawatTo') ?? 22 * 60;
    salawatQuietPrayers = _prefs.getBool('salawatQuietPrayers') ?? true;
    salawatFriday = _prefs.getBool('salawatFriday') ?? true;
    salawatSound = _prefs.getString('salawatSound') ?? 'tone_soft';
    // كانت بالساعات قبل، هسه بالدقائق (٣٠ دقيقة لحد ٤ ساعات)
    final oldHours = _prefs.getInt('dhikrEveryHours');
    dhikrEvery = nearestDhikrEvery(
      _prefs.getInt('dhikrEveryMin') ?? (oldHours ?? 3) * 60,
    );
    sleepQuietOn = _prefs.getBool('sleepQuietOn') ?? true;
    sleepFrom = _prefs.getInt('sleepFrom') ?? 22 * 60;
    sleepUntilFajr = _prefs.getBool('sleepUntilFajr') ?? true;
    sleepAfterFajr = _prefs.getInt('sleepAfterFajr') ?? 30;
    sleepTo = _prefs.getInt('sleepTo') ?? 6 * 60;
    dhikrSound = _prefs.getString('dhikrSound') ?? 'tone_short';
    fajrWakeOn = _prefs.getBool('fajrWakeOn') ?? false;
    fajrWakeMinutes = _prefs.getInt('fajrWakeMinutes') ?? 30;
    tahajjudOn = _prefs.getBool('tahajjudOn') ?? false;
    duhaOn = _prefs.getBool('duhaOn') ?? false;
    sunriseOn = _prefs.getBool('sunriseOn') ?? false;
    sunriseMinutes = _prefs.getInt('sunriseMinutes') ?? 15;
    forbiddenOn = _prefs.getBool('forbiddenOn') ?? false;
    witrOn = _prefs.getBool('witrOn') ?? false;
    witrMinute = _prefs.getInt('witrMinute') ?? 22 * 60 + 30;
    rawatibOn = _prefs.getBool('rawatibOn') ?? false;
    afterFajrMaghribOn = _prefs.getBool('afterFajrMaghribOn') ?? true;
    afterOthersOn = _prefs.getBool('afterOthersOn') ?? false;
    final apm = _prefs.getInt('afterPrayerMinutes') ?? 20;
    afterPrayerMinutes = kAfterPrayerMinutes.contains(apm) ? apm : 20;
    adhkarAudioOn = _prefs.getBool('adhkarAudioOn') ?? true;
    dhikrTtsVoice = _prefs.getString('dhikrTtsVoice') ?? '';
    reciteEngine = _prefs.getString('reciteEngine') ?? 'google';
    tarteelModel = 'asr';
    dhikrTtsPitch = (_prefs.getDouble('dhikrTtsPitch') ?? 1.0).clamp(0.5, 1.5);
    azkarVoice =
        const [
          'device',
          'jumah',
          'afasy',
        ].contains(_prefs.getString('azkarVoice'))
        ? _prefs.getString('azkarVoice')!
        : 'device';
    dhikrRecordings = _prefs.getBool('dhikrRecordings') ?? true;
    dailyHadithOn = _prefs.getBool('dailyHadithOn') ?? false;
    dailyHadithMinute = _prefs.getInt('dailyHadithMinute') ?? 9 * 60;
    usedDays = (_prefs.getStringList('usedDays') ?? const []).toSet();
    reviewAsked = _prefs.getBool('reviewAsked') ?? false;
    updatePromptOn = _prefs.getBool('updatePromptOn') ?? true;
    updateCheckedAt = _prefs.getInt('updateCheckedAt') ?? 0;
    kahfOn = _prefs.getBool('kahfOn') ?? false;
    duaForUsOn = _prefs.getBool('duaForUsOn') ?? true;
    lockTimesOn = _prefs.getBool('lockTimesOn') ?? false;
    lockCountdown = _prefs.getBool('lockCountdown') ?? true;
    // يا ساعة يا أرقام بقفل الشاشة؛ الأرقام هي الأصل لأنها تنقرى أوضح
    lockClock = (_prefs.getString('lockFace') ?? 'digits') == 'clock';
    widgetTheme = _prefs.getString('widgetTheme') ?? 'warm';
    widgetSize = _prefs.getString('widgetSize') ?? 'large';
    if (!widgetSizes.contains(widgetSize)) widgetSize = 'large';
    kahfMinute = _prefs.getInt('kahfMinute') ?? 9 * 60;
    khatmaRemindOn = _prefs.getBool('khatmaRemindOn') ?? false;
    khatmaRemindMinute = _prefs.getInt('khatmaRemindMinute') ?? 20 * 60;
    hijriOffset = _prefs.getInt('hijriOffset') ?? 0;
    qiblaOffset = _prefs.getDouble('qiblaOffset') ?? 0;
    qiblaVibrate = _prefs.getBool('qiblaVibrate') ?? true;
    qiblaStyle = _prefs.getInt('qiblaStyle') ?? 0;
    qiblaUnit = _prefs.getString('qiblaUnit') ?? 'both';
    carDuaOn = _prefs.getBool('carDuaOn') ?? false;
    carOffOn = _prefs.getBool('carOffOn') ?? false;
    carDevices = (_prefs.getString('carDevices') ?? '')
        .split(',')
        .where((e) => e.isNotEmpty)
        .toList();
    // أحمد ٣١ ك١: «اظهر الكل ولي يريد يخفي براحته». مرة وحدة بعد التحديث:
    // كل الأقسام والبطاقات ترجع ظاهرة حتى عند اللي أخفى شي بالنسخ القديمة،
    // وبعدها اختياره يبقى مثل ما هو.
    if (!(_prefs.getBool('homeAllShown1173') ?? false)) {
      for (final k in const [
        'homeMain',
        'homeHidden',
        'heartOn',
        'prayerQadaOn',
      ]) {
        _prefs.remove(k);
      }
      _prefs.setBool('homeAllShown1173', true);
    }
    homeOrder = _prefs.getStringList('homeOrder') ?? [];
    homeHidden = (_prefs.getStringList('homeHidden') ?? const []).toSet();
    heartOn = _prefs.getBool('heartOn') ?? true;
    homeCols = (_prefs.getInt('homeCols') ?? 3).clamp(2, 4);
    homeMain = _prefs.getStringList('homeMain');
    locationExplained = _prefs.getBool('locationExplained') ?? false;
    final fr = _prefs.getStringList('fastReminders');
    if (fr != null) fastReminders = fr.toSet();
    try {
      final fl = _prefs.getString('fastLog');
      if (fl != null) {
        fastLog = (jsonDecode(fl) as Map).map((k, v) => MapEntry('$k', '$v'));
      }
    } catch (_) {}
    qadaOwed = _prefs.getInt('qadaOwed') ?? 0;
    prayerQadaOn = _prefs.getBool('prayerQadaOn') ?? true;
    prayerQada = (_prefs.getInt('prayerQada') ?? 0).clamp(0, 99999);
    fastRemindMinute = _prefs.getInt('fastRemindMinute') ?? 21 * 60;
    suhoorOn = _prefs.getBool('suhoorOn') ?? true;
    suhoorMinutes = _prefs.getInt('suhoorMinutes') ?? 45;
    iftarOn = _prefs.getBool('iftarOn') ?? true;
    qadrOn = _prefs.getBool('qadrOn') ?? false;
  }

  Future<void> setLocationExplained() async {
    locationExplained = true;
    await _prefs.setBool('locationExplained', true);
  }

  // ---------- الصيام ورمضان ----------
  Future<void> setQiblaVibrate(bool v) async {
    qiblaVibrate = v;
    await _prefs.setBool('qiblaVibrate', v);
    notifyListeners();
  }

  Future<void> setQiblaStyle(int v) async {
    qiblaStyle = v;
    await _prefs.setInt('qiblaStyle', v);
    notifyListeners();
  }

  Future<void> setQiblaUnit(String v) async {
    qiblaUnit = v;
    await _prefs.setString('qiblaUnit', v);
    notifyListeners();
  }

  Future<void> setCarDuaOn(bool v) async {
    carDuaOn = v;
    await _prefs.setBool('carDuaOn', v);
    await _saveCarText();
    notifyListeners();
  }

  Future<void> setCarOffOn(bool v) async {
    carOffOn = v;
    await _prefs.setBool('carOffOn', v);
    await _saveCarText();
    notifyListeners();
  }

  Future<void> toggleCarDevice(String address) async {
    if (!carDevices.remove(address)) carDevices.add(address);
    await _prefs.setString('carDevices', carDevices.join(','));
    notifyListeners();
  }

  /// نص الإشعار بلغة التطبيق (الجزء الأصلي بأندرويد يقراه من هنا)
  Future<void> saveCarText() => _saveCarText();

  Future<void> _saveCarText() async {
    final d = kAdhkar.firstWhere((c) => c.id == 'travel').items.first;
    await _prefs.setString(
      'carDuaTitle',
      Strings.get(language, 'car_dua_title'),
    );
    await _prefs.setString('carDuaText', d.text ?? '');
    // دعاء النزول بمكان (رواه مسلم)
    final off = kAdhkar
        .firstWhere((c) => c.id == 'travel')
        .items
        .firstWhere((x) => x.title == 'عند النزول في مكان', orElse: () => d);
    await _prefs.setString(
      'carOffTitle',
      Strings.get(language, 'car_off_title'),
    );
    await _prefs.setString('carOffText', off.text ?? '');
  }

  Future<void> setHomeOrder(List<String> v) async {
    homeOrder = List.of(v);
    await _prefs.setStringList('homeOrder', homeOrder);
    notifyListeners();
  }

  Future<void> setHeartOn(bool on) async {
    heartOn = on;
    await _prefs.setBool('heartOn', on);
    notifyListeners();
  }

  Future<void> toggleHomeHidden(String id) async {
    if (!homeHidden.remove(id)) homeHidden.add(id);
    await _prefs.setStringList('homeHidden', homeHidden.toList());
    notifyListeners();
  }

  /// يُظهر القسم بالرئيسية أو يخفيه (من «تعديل»)
  Future<void> toggleHomeMain(String id, List<String> defaults) async {
    final v = List.of(homeMain ?? defaults);
    if (!v.remove(id)) v.add(id);
    homeMain = v;
    await _prefs.setStringList('homeMain', v);
    notifyListeners();
  }

  Future<void> setHomeCols(int v) async {
    homeCols = v.clamp(2, 4);
    await _prefs.setInt('homeCols', homeCols);
    notifyListeners();
  }

  /// يرجّع الرئيسية مثل ما جانت
  Future<void> resetHome() async {
    homeOrder = [];
    homeHidden = {};
    homeCols = 3;
    homeMain = null;
    await _prefs.remove('homeMain');
    await _prefs.remove('homeOrder');
    await _prefs.remove('homeHidden');
    await _prefs.remove('homeCols');
    notifyListeners();
  }

  Future<void> setQiblaOffset(double v) async {
    var d = v % 360;
    if (d > 180) d -= 360;
    qiblaOffset = double.parse(d.toStringAsFixed(1));
    await _prefs.setDouble('qiblaOffset', qiblaOffset);
    notifyListeners();
  }

  Future<void> setHijriOffset(int v) async {
    hijriOffset = v.clamp(-2, 2);
    await _prefs.setInt('hijriOffset', hijriOffset);
    notifyListeners();
  }

  /// يعلّم اليوم: 'v' صمته تطوع، 'q' صمته قضاء، null يشيل العلامة.
  /// يوم القضاء ينقّص من الأيام الباقية، وشيله يرجّعها.
  Future<void> setFastDay(DateTime d, String? kind) async {
    final k = dayKey(d);
    final was = fastLog[k];
    fastLog = {...fastLog};
    if (kind == null) {
      fastLog.remove(k);
    } else {
      fastLog[k] = kind;
    }
    if (was != 'q' && kind == 'q' && qadaOwed > 0) qadaOwed--;
    if (was == 'q' && kind != 'q') qadaOwed++;
    await _prefs.setString('fastLog', jsonEncode(fastLog));
    await _prefs.setInt('qadaOwed', qadaOwed);
    notifyListeners();
  }

  Future<void> setQadaOwed(int n) async {
    qadaOwed = n.clamp(0, 999);
    await _prefs.setInt('qadaOwed', qadaOwed);
    notifyListeners();
  }

  Future<void> setPrayerQadaOn(bool on) async {
    prayerQadaOn = on;
    await _prefs.setBool('prayerQadaOn', on);
    notifyListeners();
  }

  Future<void> setPrayerQada(int n) async {
    prayerQada = n.clamp(0, 99999);
    await _prefs.setInt('prayerQada', prayerQada);
    notifyListeners();
  }

  Future<void> setFastReminder(String key, bool on) async {
    fastReminders = {...fastReminders};
    on ? fastReminders.add(key) : fastReminders.remove(key);
    await _prefs.setStringList('fastReminders', fastReminders.toList());
    notifyListeners();
  }

  Future<void> setRamadan({
    int? remindAt,
    bool? suhoor,
    int? suhoorMin,
    bool? iftar,
    bool? qadr,
  }) async {
    if (remindAt != null) fastRemindMinute = remindAt;
    if (suhoor != null) suhoorOn = suhoor;
    if (suhoorMin != null) suhoorMinutes = suhoorMin;
    if (iftar != null) iftarOn = iftar;
    if (qadr != null) qadrOn = qadr;
    await _prefs.setInt('fastRemindMinute', fastRemindMinute);
    await _prefs.setBool('suhoorOn', suhoorOn);
    await _prefs.setInt('suhoorMinutes', suhoorMinutes);
    await _prefs.setBool('iftarOn', iftarOn);
    await _prefs.setBool('qadrOn', qadrOn);
    notifyListeners();
  }

  // ---------- الصلوات المستحبة ----------
  Future<void> setForbidden(bool v) async {
    forbiddenOn = v;
    await _prefs.setBool('forbiddenOn', v);
    notifyListeners();
  }

  Future<void> setExtras({
    bool? fajrWake,
    bool? sunrise,
    int? sunriseMin,
    int? fajrWakeMin,
    bool? tahajjud,
    bool? duha,
    bool? witr,
    int? witrAt,
    bool? rawatib,
    bool? afterFajrMaghrib,
    bool? dailyHadith,
    int? dailyHadithAt,
    bool? kahf,
    int? kahfAt,
    bool? duaForUs,
    bool? lockTimes,
    bool? lockCount,
    bool? lockClockOn,
    bool? khatmaRemind,
    int? khatmaRemindAt,
  }) async {
    if (kahf != null) kahfOn = kahf;
    if (duaForUs != null) duaForUsOn = duaForUs;
    if (lockTimes != null) lockTimesOn = lockTimes;
    if (lockCount != null) lockCountdown = lockCount;
    if (lockClockOn != null) lockClock = lockClockOn;
    if (kahfAt != null) kahfMinute = kahfAt;
    if (khatmaRemind != null) khatmaRemindOn = khatmaRemind;
    if (khatmaRemindAt != null) khatmaRemindMinute = khatmaRemindAt;
    await _prefs.setBool('kahfOn', kahfOn);
    await _prefs.setBool('duaForUsOn', duaForUsOn);
    await _prefs.setBool('lockTimesOn', lockTimesOn);
    await _prefs.setBool('lockCountdown', lockCountdown);
    await _prefs.setString('lockFace', lockClock ? 'clock' : 'digits');
    await _prefs.setInt('kahfMinute', kahfMinute);
    await _prefs.setBool('khatmaRemindOn', khatmaRemindOn);
    await _prefs.setInt('khatmaRemindMinute', khatmaRemindMinute);
    if (fajrWake != null) fajrWakeOn = fajrWake;
    if (fajrWakeMin != null) fajrWakeMinutes = fajrWakeMin;
    if (tahajjud != null) tahajjudOn = tahajjud;
    if (duha != null) duhaOn = duha;
    if (sunrise != null) sunriseOn = sunrise;
    if (sunriseMin != null) sunriseMinutes = sunriseMin;
    if (witr != null) witrOn = witr;
    if (witrAt != null) witrMinute = witrAt;
    if (rawatib != null) rawatibOn = rawatib;
    if (afterFajrMaghrib != null) afterFajrMaghribOn = afterFajrMaghrib;
    if (dailyHadith != null) dailyHadithOn = dailyHadith;
    if (dailyHadithAt != null) dailyHadithMinute = dailyHadithAt;
    await _prefs.setBool('fajrWakeOn', fajrWakeOn);
    await _prefs.setInt('fajrWakeMinutes', fajrWakeMinutes);
    await _prefs.setBool('tahajjudOn', tahajjudOn);
    await _prefs.setBool('duhaOn', duhaOn);
    await _prefs.setBool('sunriseOn', sunriseOn);
    await _prefs.setInt('sunriseMinutes', sunriseMinutes);
    await _prefs.setBool('witrOn', witrOn);
    await _prefs.setInt('witrMinute', witrMinute);
    await _prefs.setBool('rawatibOn', rawatibOn);
    await _prefs.setBool('afterFajrMaghribOn', afterFajrMaghribOn);
    await _prefs.setBool('dailyHadithOn', dailyHadithOn);
    await _prefs.setInt('dailyHadithMinute', dailyHadithMinute);
    notifyListeners();
  }

  // ---------- اللغة ----------
  Future<void> setLanguage(String code) async {
    language = code;
    await _prefs.setString('language', code);
    // إذا المستخدم بعده ما اختار ترجمة بنفسه، نقترح ترجمة بلغته
    // (يگدر يغيرها بالإعدادات بأي وقت)
    final suggested = kSuggestedTranslation[code];
    if (suggested != null && !_prefs.containsKey('translationId')) {
      translationId = suggested;
    }
    if (carDuaOn) await _saveCarText();
    notifyListeners();
  }

  /// ترجمة المعاني المقترحة لكل لغة واجهة (من QuranEnc.com)
  static const Map<String, String> kSuggestedTranslation = {
    'en': 'qenc:english_saheeh',
    'ckb': 'qenc:kurdish_bamoki',
    'tr': 'qenc:turkish_shaban',
    'ur': 'qenc:urdu_junagarhi',
    'fr': 'qenc:french_rashid',
    'id': 'qenc:indonesian_affairs',
    'fa': 'qenc:persian_ih',
    'ms': 'qenc:malay_basumayyah',
    'bn': 'qenc:bengali_rwwad',
    'hi': 'qenc:hindi_omari',
    'de': 'qenc:german_bubenheim',
    'es': 'qenc:spanish_garcia',
    'ru': 'qenc:russian_aboadel',
    'so': 'qenc:somali_yacob',
    'ha': 'qenc:hausa_gummi',
    'sw': 'qenc:swahili_barawani',
    'pt': 'qenc:portuguese_nasr',
    'zh': 'qenc:chinese_makin',
    'uz': 'qenc:uzbek_mansour',
    'ps': 'qenc:pashto_rwwad',
    'az': 'qenc:azeri_musayev',
    'ml': 'qenc:malayalam_kunhi',
    'ta': 'qenc:tamil_baqavi',
    'sq': 'qenc:albanian_nahi',
    'bs': 'qenc:bosnian_mihanovich',
    'it': 'qenc:italian_rwwad',
  };

  /// ١.١٥.٠: الترجمات القديمة (alquran.cloud) تتحول لترجمة QuranEnc بنفس
  /// اللغة. أي ترجمة ثانية من alquran.cloud ترجع للمقترحة بلغة الواجهة.
  static const Map<String, String> kOldTranslations = {
    'en.sahih': 'qenc:english_saheeh',
    'ur.jalandhry': 'qenc:urdu_junagarhi',
    'tr.diyanet': 'qenc:turkish_shaban',
    'ku.asan': 'qenc:kurdish_bamoki',
    'fr.hamidullah': 'qenc:french_rashid',
    'id.indonesian': 'qenc:indonesian_affairs',
  };

  static String migrateTranslation(String? saved, String language) {
    if (saved != null && saved.startsWith('qenc:')) return saved;
    return kOldTranslations[saved] ??
        kSuggestedTranslation[language] ??
        'qenc:english_saheeh';
  }

  /// ١.١٥.٠: «الميسر» مخفي و«السعدي» مشال لحد ما يجي الإذن: يرجعون للمختصر
  static String migrateTafsir(String? saved) {
    const off = {'ar.muyassar', 'lib:ar-tafseer-al-saddi'};
    if (saved == null || off.contains(saved)) return 'qenc:arabic_mokhtasar';
    final known =
        saved.startsWith('qenc:') ||
        saved == 'ar.jalalayn' ||
        saved.startsWith('lib:');
    return known ? saved : 'qenc:arabic_mokhtasar';
  }

  /// لغة الواجهة أول مرة: لغة الجهاز إذا عدنا ترجمتها، وإلا العربي.
  /// الإنكليزي يبقى عربي لأن هواية أجهزة العرب على الإنكليزي، وشاشة
  /// الترحيب بيها زر تغيير اللغة.
  static String _deviceLanguage() {
    final code = ui.PlatformDispatcher.instance.locale.languageCode;
    if (code == 'en' || code == 'ar') return 'ar';
    if (code == 'ku') return 'ckb';
    return kLanguages.any((l) => l.code == code) ? code : 'ar';
  }

  // ---------- الاستماع ----------
  Future<void> setReciter(int id, int moshaf, String name) async {
    reciterId = id;
    moshafId = moshaf;
    reciterName = name;
    await _prefs.setInt('reciterId', id);
    await _prefs.setInt('moshafId', moshaf);
    await _prefs.setString('reciterName', name);
    notifyListeners();
  }

  // ---------- المصحف ----------
  Future<void> setMushafColor(int i) async {
    mushafColor = i;
    await _prefs.setInt('mushafColor', i);
    notifyListeners();
  }

  Future<void> setNightMode(bool v) async {
    nightMode = v;
    await _prefs.setBool('nightMode', v);
    notifyListeners();
  }

  Future<void> setUiStyle(String v) async {
    uiStyle = const {'flat', '3d', 'soft', 'glass'}.contains(v) ? v : 'flat';
    await _prefs.setString('uiStyle', uiStyle);
    notifyListeners();
  }

  Future<void> setHomeScene(String v) async {
    homeScene = v;
    await _prefs.setString('homeScene', v);
    notifyListeners();
  }

  /// صورة خلفية من موبايل المستخدم. فارغ = شيلها ورجّع بدون خلفية.
  Future<void> setUserBg(String path) async {
    userBgPath = path;
    await _prefs.setString('userBgPath', path);
    if (path.isEmpty && homeScene == 'photo') {
      homeScene = 'none';
      await _prefs.setString('homeScene', homeScene);
    } else if (path.isNotEmpty) {
      homeScene = 'photo';
      await _prefs.setString('homeScene', homeScene);
    }
    notifyListeners();
  }

  Future<void> setColorShade(String v) async {
    colorShade = const {'light', 'mid', 'deep'}.contains(v) ? v : 'mid';
    await _prefs.setString('colorShade', colorShade);
    notifyListeners();
  }

  Future<void> setColorTheme(String v) async {
    colorTheme = v;
    await _prefs.setString('colorTheme', v);
    notifyListeners();
  }

  /// يختار "لونك الخاص" من دائرة قوس قزح ويطبّقه على التطبيق كله.
  Future<void> setCustomColor(int argb) async {
    customColor = argb | 0xFF000000;
    colorTheme = kCustomPaletteId;
    await _prefs.setInt('customColor', customColor);
    await _prefs.setString('colorTheme', colorTheme);
    notifyListeners();
  }

  /// «رجوع للأصلي»: يرجّع ألوان التطبيق مثل أول تنصيب.
  /// اللون الخاص يبقى محفوظ حتى يرجعله بضغطة إذا حب.
  Future<void> resetColors() async {
    colorTheme = kDefaultPaletteId;
    colorShade = 'mid';
    await _prefs.setString('colorTheme', colorTheme);
    await _prefs.setString('colorShade', colorShade);
    notifyListeners();
  }

  /// لون صفحة المصحف الخاص من دائرة قوس قزح.
  Future<void> setMushafCustomColor(int argb) async {
    mushafCustomColor = argb | 0xFF000000;
    mushafColor = kMushafColors.length;
    await _prefs.setInt('mushafCustomColor', mushafCustomColor);
    await _prefs.setInt('mushafColor', mushafColor);
    notifyListeners();
  }

  /// لون المصحف الحالي (جاهز أو خاص).
  MushafPalette get mushafPalette =>
      mushafColor >= kMushafColors.length && mushafCustomColor != 0
      ? customMushafPalette(Color(mushafCustomColor))
      : kMushafColors[mushafColor.clamp(0, kMushafColors.length - 1)];

  Future<void> setAppTheme(String v) async {
    appTheme = v;
    await _prefs.setString('appTheme', v);
    notifyListeners();
  }

  /// هل المصحف يطلع بالألوان الليلية (اختيار المصحف أو التطبيق كله ليلي)
  bool get mushafNight => nightMode || AppColors.dark;

  Future<void> setTajweedColors(bool v) async {
    tajweedColors = v;
    await _prefs.setBool('tajweedColors', v);
    notifyListeners();
  }

  Future<void> setQuranGoalMin(int v) async {
    quranGoalMin = v;
    await _prefs.setInt('quranGoalMin', v);
    notifyListeners();
  }

  /// ثواني القراءة اليوم (تبدي من صفر كل يوم)
  int quranReadToday([DateTime? now]) =>
      quranReadDay == dayKey(now ?? DateTime.now()) ? quranReadSecs : 0;

  /// يحفظ وقت القراءة بدون ما يعيد رسم التطبيق كله
  Future<void> saveQuranRead(int secs, [DateTime? now]) async {
    quranReadDay = dayKey(now ?? DateTime.now());
    quranReadSecs = secs;
    await _prefs.setString('quranReadDay', quranReadDay);
    await _prefs.setInt('quranReadSecs', secs);
    snapshotDay(now);
  }

  Future<void> setLastAdhkarId(String id) async {
    if (lastAdhkarId == id) return;
    lastAdhkarId = id;
    await _prefs.setString('lastAdhkarId', id);
  }

  Future<void> setAdhkarCards(bool v) async {
    adhkarCards = v;
    await _prefs.setBool('adhkarCards', v);
    notifyListeners();
  }

  Future<void> setSajdahReminder(bool v) async {
    sajdahReminder = v;
    await _prefs.setBool('sajdahReminder', v);
    notifyListeners();
  }

  Future<void> setTajweedCalm(bool v) async {
    tajweedCalm = v;
    Tajweed.calm = v;
    await _prefs.setBool('tajweedCalm', v);
    notifyListeners();
  }

  Future<void> setQuranFullScreen(bool v) async {
    quranFullScreen = v;
    await _prefs.setBool('quranFullScreen', v);
    notifyListeners();
  }

  Future<void> setQuranSurahAlone(bool v) async {
    quranSurahAlone = v;
    await _prefs.setBool('quranSurahAlone', v);
    notifyListeners();
  }

  Future<void> setQuranOrientation(String v) async {
    quranOrientation = v;
    await _prefs.setString('quranOrientation', v);
    notifyListeners();
  }

  Future<void> setKeepScreenOn(bool v) async {
    keepScreenOn = v;
    await _prefs.setBool('keepScreenOn', v);
    notifyListeners();
  }

  Future<void> setShowTranslation(bool v) async {
    showTranslation = v;
    await _prefs.setBool('showTranslation', v);
    notifyListeners();
  }

  Future<void> setTranslationId(String id) async {
    translationId = id;
    await _prefs.setString('translationId', id);
    notifyListeners();
  }

  Future<void> setTafsirId(String id) async {
    tafsirId = id;
    await _prefs.setString('tafsirId', id);
    notifyListeners();
  }

  // ---------- العلامات ----------
  bool isBookmarked(int page) => bookmarks.any((b) => b.page == page);

  Future<void> _saveBookmarks() async {
    await _prefs.setString(
      'bookmarks',
      jsonEncode(bookmarks.map((b) => b.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> addBookmark(QuranBookmark b) async {
    bookmarks.removeWhere((x) => x.page == b.page);
    bookmarks.insert(0, b);
    await _saveBookmarks();
  }

  Future<void> removeBookmark(int page) async {
    bookmarks.removeWhere((x) => x.page == page);
    await _saveBookmarks();
  }

  Future<void> clearBookmarks() async {
    bookmarks = [];
    await _saveBookmarks();
  }

  // ---------- الختمة ----------
  bool get hasKhatma => khatmaStart != null;

  Future<void> startKhatma(int days) async {
    khatmaStart = DateTime.now();
    khatmaDays = days;
    khatmaPage = 0;
    await _prefs.setString('khatmaStart', khatmaStart!.toIso8601String());
    await _prefs.setInt('khatmaDays', days);
    await _prefs.setInt('khatmaPage', 0);
    notifyListeners();
  }

  /// نسجّل الصفحة إذا هي أبعد من اللي وصلها (القراءة بالترتيب)
  Future<void> recordKhatmaPage(int page) async {
    if (!hasKhatma || page <= khatmaPage) return;
    // ما نحسب القفزات الكبيرة (مثلاً فتح سورة بعيدة) كقراءة
    if (page - khatmaPage > 3 && khatmaPage != 0) return;
    if (khatmaPage == 0 && page > 3) return;
    khatmaPage = page;
    await _prefs.setInt('khatmaPage', page);
  }

  // ---------- قسم الترتيل: الحفظ والمراجعة (على الجهاز بس) ----------
  late final TarteelLog tarteel = TarteelLog(_prefs, notifyListeners);

  /// تذكير يومي بالتسميع (اختياري، مطفي بالبداية)
  bool get tarteelRemindOn => _prefs.getBool('tarteelRemindOn') ?? false;
  int get tarteelRemindMinute =>
      _prefs.getInt('tarteelRemindMinute') ?? 20 * 60;

  Future<void> setTarteelRemind({bool? on, int? minute}) async {
    if (on != null) await _prefs.setBool('tarteelRemindOn', on);
    if (minute != null) {
      await _prefs.setInt('tarteelRemindMinute', minute.clamp(0, 24 * 60 - 1));
    }
    notifyListeners();
  }

  /// الترتيل: الصفحة تختفي وقت التسميع (امتحان)، أو تبقى ظاهرة وتخضرّ
  /// الكلمة وهو يقرا (متابعة)
  bool get tarteelHide => _prefs.getBool('tarteelHide') ?? true;

  /// الأوسمة تبين بالترتيل (اختياري)
  bool get tarteelBadges => _prefs.getBool('tarteelBadges') ?? true;

  /// إعدادات الاستماع: السرعة، تكرار كل آية، تكرار المقطع (0 = بلا نهاية)
  double get tarteelSpeed => _prefs.getDouble('tarteelSpeed') ?? 1;
  int get tarteelAyahRep => _prefs.getInt('tarteelAyahRep') ?? 1;
  int get tarteelRangeRep => _prefs.getInt('tarteelRangeRep') ?? 1;

  Future<void> setTarteelView({
    bool? hide,
    bool? badges,
    double? speed,
    int? ayahRep,
    int? rangeRep,
  }) async {
    if (hide != null) await _prefs.setBool('tarteelHide', hide);
    if (badges != null) await _prefs.setBool('tarteelBadges', badges);
    if (speed != null) {
      await _prefs.setDouble('tarteelSpeed', speed.clamp(0.5, 1.75));
    }
    if (ayahRep != null) {
      await _prefs.setInt('tarteelAyahRep', ayahRep.clamp(0, 3));
    }
    if (rangeRep != null) {
      await _prefs.setInt('tarteelRangeRep', rangeRep.clamp(0, 3));
    }
    notifyListeners();
  }

  // ---------- التسميع على المصحف: سجل بسيط على الجهاز ----------
  /// كل سطر "yyyy-mm-dd:عدد الصفحات" (آخر ٦٠ يوم بس)
  List<String> get _reciteLog => _prefs.getStringList('reciteLog') ?? const [];

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, int> get _reciteMap => {
    for (final l in _reciteLog)
      if (l.contains(':'))
        l.substring(0, l.indexOf(':')):
            int.tryParse(l.substring(l.indexOf(':') + 1)) ?? 0,
  };

  /// كم صفحة سمّع اليوم
  int recitePagesOn(DateTime day) => _reciteMap[_dayKey(day)] ?? 0;

  /// كم يوم ورا بعض سمّع بيه (لحد اليوم، أو لحد أمس إذا اليوم بعده)
  int reciteStreak(DateTime today) {
    final m = _reciteMap;
    var d = DateTime(today.year, today.month, today.day);
    if ((m[_dayKey(d)] ?? 0) == 0) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while ((m[_dayKey(d)] ?? 0) > 0) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// صفحة خلص تسميعها
  Future<void> recordRecitePage(DateTime now) async {
    final m = _reciteMap;
    final k = _dayKey(now);
    m[k] = (m[k] ?? 0) + 1;
    final keys = m.keys.toList()..sort();
    final keep = keys.length > 60 ? keys.sublist(keys.length - 60) : keys;
    await _prefs.setStringList('reciteLog', [
      for (final key in keep) '$key:${m[key]}',
    ]);
    notifyListeners();
  }

  Future<void> setKhatmaPage(int page) async {
    khatmaPage = page.clamp(0, 604);
    await _prefs.setInt('khatmaPage', khatmaPage);
    notifyListeners();
  }

  Future<void> resetKhatma() async {
    khatmaStart = null;
    khatmaPage = 0;
    await _prefs.remove('khatmaStart');
    await _prefs.setInt('khatmaPage', 0);
    notifyListeners();
  }

  // ---------- أصوات التنبيه ----------
  /// أحمد ١ ك٢ ٢٠٢٧ (مكالمة: «غيرها على ما اتفقنا... تخلي الفجر وتخلي التكبيرات
  /// الباقيات، وهو بعدين راح يفوت يغير براحته»): مرة وحدة بهذا التحديث، أصوات
  /// الصلوات الخمس لكل من عنده التطبيق ترجع للأساسي الجديد (الفجر أذان IANT،
  /// والباقي تكبير الجبوري)، حتى اللي جان مختار صوت أو إشعار بس. بعدها يغيّر
  /// براحته وما ترجع مرة ثانية. كتم الصلاة (الجرس بالرئيسية) يبقى مثل ما هو.
  void _resetSoundsOnce() {
    if (_prefs.getBool('soundReset2027') ?? false) return;
    _prefs.setBool('soundReset2027', true);
    var changed = false;
    for (final k in const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      if (prayerSounds.remove(k) != null) changed = true;
    }
    if (changed) _prefs.setString('prayerSounds', jsonEncode(prayerSounds));
  }

  /// الأساسي: إذا انمسح من التطبيق أو ملفه ما موجود بالنسخة، الفجر يرجع لفجر
  /// الحرم، وإذا هم ماكو، صوت الجهاز
  String _defaultSound(String prayerKey) {
    // موجود بالقائمة (مو ممسوح، وملفه نزل ويا النسخة)
    bool ok(String id) =>
        !AlertSounds.hidden.contains(id) &&
        AlertSounds.all.any((x) => x.id == id);

    final d = MediaConfig.defaultPrayerSound(prayerKey);
    if (ok(d)) return d;
    if (prayerKey == 'fajr' && ok('adhan_fajr')) return 'adhan_fajr';
    return 'default';
  }

  /// صوت الصلاة. أذان الفجر ما ينطبق على غير الفجر (يرجع للافتراضي).
  String prayerSound(String prayerKey) {
    final id = prayerSounds[prayerKey];
    if (id == null) return _defaultSound(prayerKey);
    if (prayerKey != 'fajr' && AlertSounds.byId(id).fajrOnly) {
      return _defaultSound(prayerKey);
    }
    return id;
  }

  /// الصلوات اللي صاحبها خلاها صامتة من الجرس يمّ وقتها: إشعارها يطلع
  /// هزاز بلا صوت. الباقي يدك بالصوت المختار إلها.
  Set<String> get prayerMuted =>
      (_prefs.getStringList('prayerMuted') ?? const []).toSet();

  bool isPrayerMuted(String prayerKey) => prayerMuted.contains(prayerKey);

  Future<void> setPrayerMuted(String prayerKey, bool muted) async {
    final set = prayerMuted;
    muted ? set.add(prayerKey) : set.remove(prayerKey);
    await _prefs.setStringList('prayerMuted', set.toList()..sort());
    notifyListeners();
  }

  Future<void> setPrayerSound(String prayerKey, String sound) async {
    prayerSounds[prayerKey] = sound;
    await _prefs.setString('prayerSounds', jsonEncode(prayerSounds));
    notifyListeners();
  }

  Future<void> setAllPrayerSounds(String sound) async {
    final fajrOnly = AlertSounds.byId(sound).fajrOnly;
    for (final k in kPrayerKeys) {
      if (fajrOnly && k != 'fajr') continue;
      prayerSounds[k] = sound;
    }
    await _prefs.setString('prayerSounds', jsonEncode(prayerSounds));
    notifyListeners();
  }

  void _syncCustomSounds() {
    AlertSounds.custom = [
      for (final c in customSounds)
        if (MediaConfig.downloadableAdhan(c['id']!.replaceFirst('dl_', ''))
            case final d? when c['id']!.startsWith('dl_'))
          AlertSound(
            c['id']!,
            'أذان: ${d.title(true)}',
            'Adhan: ${d.title(false)}',
            null,
            uri: c['uri'],
            fajrOnly: AlertSounds.isFajrText(d.id),
          )
        else
          AlertSound(
            c['id']!,
            c['fajr'] == '1'
                ? 'أذان الفجر: ${c['name']}'
                : 'من هاتفك: ${c['name']}',
            c['fajr'] == '1'
                ? 'Fajr adhan: ${c['name']}'
                : 'From your phone: ${c['name']}',
            null,
            uri: c['uri'],
            fajrOnly: c['fajr'] == '1',
          ),
    ];
  }

  /// نفس الصوت بملف جديد (نفس الرقم، فكل اختيار عليه يبقى)
  Future<void> replaceCustomSoundUri(String id, String uri) async {
    for (final c in customSounds) {
      if (c['id'] == id) {
        c['uri'] = uri;
        c['v2'] = '1';
      }
    }
    _syncCustomSounds();
    await _prefs.setString('customSounds', jsonEncode(customSounds));
    notifyListeners();
  }

  /// يغيّر اسم صوت من موبايل المستخدم
  Future<void> renameCustomSound(String id, String name) async {
    final n = name.trim();
    if (n.isEmpty) return;
    for (final c in customSounds) {
      if (c['id'] == id) c['name'] = n.length > 40 ? n.substring(0, 40) : n;
    }
    _syncCustomSounds();
    await _prefs.setString('customSounds', jsonEncode(customSounds));
    notifyListeners();
  }

  /// للفجر بس أو لكل الصلوات (المستخدم يغيّرها إذا تخمينا غلط)
  Future<void> setCustomFajrOnly(String id, bool fajrOnly) async {
    for (final c in customSounds) {
      if (c['id'] == id) c['fajr'] = fajrOnly ? '1' : '0';
    }
    _syncCustomSounds();
    await _prefs.setString('customSounds', jsonEncode(customSounds));
    if (fajrOnly) {
      prayerSounds.removeWhere((k, v) => k != 'fajr' && v == id);
      await _prefs.setString('prayerSounds', jsonEncode(prayerSounds));
    }
    notifyListeners();
  }

  Future<void> addCustomSound(
    String id,
    String name,
    String uri, {
    bool fajrOnly = false,
    bool v2 = false,
  }) async {
    customSounds.add({
      'id': id,
      'name': name,
      'uri': uri,
      if (fajrOnly) 'fajr': '1',
      // أذان منزّل محفوظ بملفه الأصلي (MP3)، مو WAV الكبير
      if (v2) 'v2': '1',
    });
    _syncCustomSounds();
    await _prefs.setString('customSounds', jsonEncode(customSounds));
    notifyListeners();
  }

  /// يشيل الصوت، وكل أذان كان عليه يرجع للأذان اللي داخل التطبيق
  Future<void> removeCustomSound(String id) async {
    customSounds.removeWhere((c) => c['id'] == id);
    _syncCustomSounds();
    await _prefs.setString('customSounds', jsonEncode(customSounds));
    await _dropSoundUses(id);
    notifyListeners();
  }

  /// صوت انبدل بغيره: كل مكان مختار [from] ياخذ [to]
  Future<void> swapSoundUses(String from, String to) async {
    for (final k in prayerSounds.keys.toList()) {
      if (prayerSounds[k] == from) prayerSounds[k] = to;
    }
    await _prefs.setString('prayerSounds', jsonEncode(prayerSounds));
    if (iqamaSound == from) await setIqamaSound(to);
    if (adhkarSound == from) await setAdhkarSound(to);
    if (dhikrSound == from) await setDhikrReminder(sound: to);
    if (salawatSound == from) await setSalawat(sound: to);
    notifyListeners();
  }

  /// صوت انمسح: كل مكان مختاره يرجع لصوت موجود
  Future<void> _dropSoundUses(String id) async {
    String back(String want) =>
        AlertSounds.hidden.contains(want) ? 'default' : want;
    prayerSounds.removeWhere((k, v) => v == id);
    await _prefs.setString('prayerSounds', jsonEncode(prayerSounds));
    if (iqamaSound == id) await setIqamaSound(back('tone_short'));
    if (adhkarSound == id) await setAdhkarSound(back('tone_soft'));
    if (dhikrSound == id) await setDhikrReminder(sound: back('tone_short'));
    if (salawatSound == id) await setSalawat(sound: back('tone_soft'));
  }

  /// أصوات داخل التطبيق انمسحت من القائمة
  Set<String> get hiddenSounds =>
      (_prefs.getStringList('hiddenSounds') ?? const []).toSet();

  /// يمسح أذان أو نغمة من داخل التطبيق: تختفي من كل مكان، واللي كان مختارها
  /// يرجع لصوت ثاني
  Future<void> hideSound(String id) async {
    final set = hiddenSounds..add(id);
    await _prefs.setStringList('hiddenSounds', set.toList()..sort());
    AlertSounds.hidden = set;
    await _dropSoundUses(id);
    notifyListeners();
  }

  /// يرجّع كل الأصوات اللي انمسحت من داخل التطبيق
  Future<void> restoreHiddenSounds() async {
    await _prefs.remove('hiddenSounds');
    AlertSounds.hidden = {};
    notifyListeners();
  }

  // ---------- الإقامة ----------
  int iqamaAfter(String prayerKey) =>
      iqamaMinutes[prayerKey] ?? kIqamaDefaults[prayerKey] ?? 15;

  Future<void> setIqamaOn(bool v) async {
    iqamaOn = v;
    await _prefs.setBool('iqamaOn', v);
    notifyListeners();
  }

  Future<void> setIqamaMinutes(String prayerKey, int minutes) async {
    iqamaMinutes[prayerKey] = minutes;
    await _prefs.setString('iqamaMinutes', jsonEncode(iqamaMinutes));
    notifyListeners();
  }

  Future<void> setIqamaSound(String sound) async {
    iqamaSound = sound;
    await _prefs.setString('iqamaSound', sound);
    notifyListeners();
  }

  // ---------- الصامت التلقائي ----------
  Future<void> setSilentOn(bool v) async {
    silentOn = v;
    await _prefs.setBool('silentOn', v);
    notifyListeners();
  }

  Future<void> toggleSilentPrayer(String key) async {
    if (!silentPrayers.remove(key)) silentPrayers.add(key);
    await _prefs.setStringList('silentPrayers', silentPrayers.toList());
    notifyListeners();
  }

  int silentExtra(String prayerKey) =>
      silentAfterIqama[prayerKey] ?? kSilentAfterIqamaDefaults[prayerKey] ?? 10;

  /// مدة الهزاز كلها من الأذان: وقت الإقامة + الدقايق اللي بعدها
  int silentTotal(String prayerKey) =>
      iqamaAfter(prayerKey) + silentExtra(prayerKey);

  Future<void> setSilentAfterIqama(String prayerKey, int minutes) async {
    silentAfterIqama[prayerKey] = minutes;
    await _prefs.setString('silentAfterIqama', jsonEncode(silentAfterIqama));
    notifyListeners();
  }

  Future<void> setSilentMode(String v) async {
    silentMode = v;
    await _prefs.setString('silentMode', v);
    notifyListeners();
  }

  Future<void> setLoudAlerts(bool v) async {
    loudAlerts = v;
    await _prefs.setBool('loudAlerts', v);
    notifyListeners();
  }

  // ---------- تنبيهات الأذكار ----------
  Future<void> setAdhkarReminder(String which, {bool? on, int? minute}) async {
    switch (which) {
      case 'morning':
        if (on != null) morningAdhkarOn = on;
        if (minute != null) morningAdhkarMinute = minute;
        await _prefs.setBool('morningAdhkarOn', morningAdhkarOn);
        await _prefs.setInt('morningAdhkarMinute', morningAdhkarMinute);
      case 'evening':
        if (on != null) eveningAdhkarOn = on;
        if (minute != null) eveningAdhkarMinute = minute;
        await _prefs.setBool('eveningAdhkarOn', eveningAdhkarOn);
        await _prefs.setInt('eveningAdhkarMinute', eveningAdhkarMinute);
      case 'sleep':
        if (on != null) sleepAdhkarOn = on;
        if (minute != null) sleepAdhkarMinute = minute;
        await _prefs.setBool('sleepAdhkarOn', sleepAdhkarOn);
        await _prefs.setInt('sleepAdhkarMinute', sleepAdhkarMinute);
    }
    notifyListeners();
  }

  Future<void> setAdhkarSound(String sound) async {
    adhkarSound = sound;
    await _prefs.setString('adhkarSound', sound);
    notifyListeners();
  }

  Future<void> setDhikrReminder({
    bool? on,
    int? everyMinutes,
    String? sound,
  }) async {
    if (on != null) dhikrReminderOn = on;
    if (everyMinutes != null) dhikrEvery = nearestDhikrEvery(everyMinutes);
    if (sound != null) dhikrSound = sound;
    await _prefs.setBool('dhikrReminderOn', dhikrReminderOn);
    await _prefs.setInt('dhikrEveryMin', dhikrEvery);
    await _prefs.setString('dhikrSound', dhikrSound);
    notifyListeners();
  }

  /// وقت النوم للتذكيرات الدورية (كله اختياري)
  Future<void> setSleepQuiet({
    bool? on,
    int? from,
    bool? untilFajr,
    int? afterFajr,
    int? to,
  }) async {
    if (on != null) sleepQuietOn = on;
    if (from != null) sleepFrom = from % 1440;
    if (untilFajr != null) sleepUntilFajr = untilFajr;
    if (afterFajr != null) sleepAfterFajr = afterFajr.clamp(0, 180);
    if (to != null) sleepTo = to % 1440;
    await _prefs.setBool('sleepQuietOn', sleepQuietOn);
    await _prefs.setInt('sleepFrom', sleepFrom);
    await _prefs.setBool('sleepUntilFajr', sleepUntilFajr);
    await _prefs.setInt('sleepAfterFajr', sleepAfterFajr);
    await _prefs.setInt('sleepTo', sleepTo);
    notifyListeners();
  }

  Future<void> setSalawat({
    bool? on,
    int? every,
    int? from,
    int? to,
    bool? quietPrayers,
    bool? friday,
    String? sound,
  }) async {
    if (on != null) salawatOn = on;
    if (every != null) salawatEvery = every.clamp(15, 720);
    if (from != null) salawatFrom = from % 1440;
    if (to != null) salawatTo = to % 1440;
    if (quietPrayers != null) salawatQuietPrayers = quietPrayers;
    if (friday != null) salawatFriday = friday;
    if (sound != null) salawatSound = sound;
    await _prefs.setBool('salawatOn', salawatOn);
    await _prefs.setInt('salawatEvery', salawatEvery);
    await _prefs.setInt('salawatFrom', salawatFrom);
    await _prefs.setInt('salawatTo', salawatTo);
    await _prefs.setBool('salawatQuietPrayers', salawatQuietPrayers);
    await _prefs.setBool('salawatFriday', salawatFriday);
    await _prefs.setString('salawatSound', salawatSound);
    notifyListeners();
  }

  /// مفتاح يتغيّر إذا تغيّر أي شي يأثر على التنبيهات
  String get notificationKey => [
    cityIndex,
    methodKey,
    hanafiAsr,
    offsets.toString(),
    notifyBefore,
    notifyAtAdhan,
    minutesBefore,
    prayerSounds.toString(),
    (prayerMuted.toList()..sort()).join(','),
    loudAlerts,
    iqamaOn,
    iqamaMinutes.toString(),
    iqamaSound,
    customSounds.map((c) => c['id']).join(','),
    silentOn,
    (silentPrayers.toList()..sort()).join(','),
    silentAfterIqama.toString(),
    silentMode,
    morningAdhkarOn,
    morningAdhkarMinute,
    eveningAdhkarOn,
    eveningAdhkarMinute,
    sleepAdhkarOn,
    sleepAdhkarMinute,
    adhkarSound,
    dhikrReminderOn,
    dhikrEvery,
    dhikrSound,
    sleepQuietOn,
    sleepFrom,
    sleepUntilFajr,
    sleepAfterFajr,
    sleepTo,
    salawatOn,
    salawatEvery,
    salawatFrom,
    salawatTo,
    salawatQuietPrayers,
    salawatFriday,
    salawatSound,
    language,
    customPlace?.toJson().toString(),
    fajrWakeOn,
    fajrWakeMinutes,
    tahajjudOn,
    duhaOn,
    sunriseOn,
    sunriseMinutes,
    witrOn,
    witrMinute,
    rawatibOn,
    afterFajrMaghribOn,
    afterOthersOn,
    afterPrayerMinutes,
    dailyHadithOn,
    dailyHadithMinute,
    kahfOn,
    kahfMinute,
    duaForUsOn,
    lockTimesOn,
    lockCountdown,
    lockClock,
    widgetTheme,
    widgetSize,
    adhanButtonsStop,
    (adhanVolume * 20).round(),
    beforeWake,
    clockStyle,
    clockMarker,
    lockDialStyle,
    lockDialMarker,
    lockDialSize,
    lockDialTheme,
    khatmaRemindOn,
    khatmaRemindMinute,
    tarteelRemindOn,
    tarteelRemindMinute,
    khatmaStart,
    khatmaDays,
    hijriOffset,
    (fastReminders.toList()..sort()).join(','),
    fastRemindMinute,
    suhoorOn,
    suhoorMinutes,
    iftarOn,
    qadrOn,
  ].join('|');

  // ---------- مواقيت الصلاة ----------
  Future<void> setCity(int i) async {
    cityIndex = i;
    customPlace = null;
    currentTimeZone = city.timeZone;
    await _prefs.setInt('cityIndex', i);
    await _prefs.remove('customPlace');
    // رجع لمدينة عراقية من بلد ثاني: التقويم الرسمي بالعراق، بس ما نغيّر
    // اختياره إذا كان على طريقة يستخدمها الناس بالعراق
    if (!const {'iraq', 'mwl', 'jafari'}.contains(methodKey)) {
      methodKey = 'iraq';
      await _prefs.setString('methodKey', methodKey);
    }
    notifyListeners();
  }

  /// المكان يتحدث تلقائياً حسب وين الموبايل (اختياري). يتفحص بس لما
  /// التطبيق ينفتح أو يرجعله، بدون موقع بالخلفية.
  bool get autoLocation => _prefs.getBool('autoLocation') ?? false;

  Future<void> setAutoLocation(bool on) async {
    await _prefs.setBool('autoLocation', on);
    notifyListeners();
  }

  /// يحط المكان اللي لگاه التحديث التلقائي: مدينة من القائمة باسمها،
  /// أو مكان من أي دولة (وطريقة الحساب تتغيّر ويا الدولة)
  Future<void> applyAutoPlace(City place) async {
    final i = kCities.indexOf(place);
    if (i >= 0) {
      await setCity(i);
    } else {
      await setCustomPlace(place);
    }
  }

  /// مكان من أي دولة بالعالم. إذا الدولة إلها طريقة حساب معروفة نختارها تلقائياً.
  Future<void> setCustomPlace(City place, {bool autoMethod = true}) async {
    customPlace = place;
    currentTimeZone = place.timeZone;
    await _prefs.setString('customPlace', jsonEncode(place.toJson()));
    final m = kCountryMethods[place.country.toUpperCase()];
    if (autoMethod && place.country.toUpperCase() != 'IQ') {
      methodKey = m ?? 'mwl';
      await _prefs.setString('methodKey', methodKey);
    } else if (autoMethod &&
        !const {'iraq', 'mwl', 'jafari'}.contains(methodKey)) {
      // رجع للعراق من بلد ثاني: نرجّعه للتقويم الرسمي بالعراق،
      // بس ما نغيّر اختياره إذا كان على طريقة يستخدمها الناس بالعراق
      methodKey = 'iraq';
      await _prefs.setString('methodKey', methodKey);
    }
    notifyListeners();
  }

  /// الطريقة الأساسية لمكان معيّن لما المستخدم ما مختار طريقة بنفسه:
  /// المدن العراقية (أو مكان بالعراق) على التقويم الرسمي بالعراق،
  /// وباقي الدول على طريقتها المعروفة، وإلا رابطة العالم الإسلامي.
  static String defaultMethodFor(City? place) {
    if (place == null) return AppConfig.defaultCalcMethod;
    return kCountryMethods[place.country.toUpperCase()] ?? 'mwl';
  }

  Future<void> setMethod(String key) async {
    methodKey = key;
    await _prefs.setString('methodKey', key);
    notifyListeners();
  }

  Future<void> setHanafiAsr(bool v) async {
    hanafiAsr = v;
    await _prefs.setBool('hanafiAsr', v);
    notifyListeners();
  }

  Future<void> setOffset(String key, int minutes) async {
    offsets[key] = minutes.clamp(-60, 60);
    await _prefs.setString('offsets', jsonEncode(offsets));
    notifyListeners();
  }

  Future<void> resetOffsets() async {
    offsets = {for (final k in kPrayerKeys) k: 0};
    await _prefs.setString('offsets', jsonEncode(offsets));
    notifyListeners();
  }

  // ---------- وضع رمضان (1.8.0) ----------
  /// قبل رمضان بيومين يتحول الجودي لرمضان ويرجع بعد العيد (اختياري، شغّال)
  bool get ramadanAuto => _prefs.getBool('ramadanAuto') ?? true;

  Future<void> setRamadanAuto(bool v) async {
    await _prefs.setBool('ramadanAuto', v);
    notifyListeners();
  }

  /// الإمساك قبل الفجر بكم دقيقة (احتياط)؛ ٠ = عند الفجر نفسه
  static const imsakChoices = [0, 5, 10, 15, 20];
  int get imsakMinutes {
    final v = _prefs.getInt('imsakMinutes') ?? 10;
    return imsakChoices.contains(v) ? v : 10;
  }

  Future<void> setImsakMinutes(int v) async {
    if (!imsakChoices.contains(v)) return;
    await _prefs.setInt('imsakMinutes', v);
    notifyListeners();
  }

  /// برنامج رمضان: شنو خلّص من شغلات اليوم (مفتاح اليوم ← الشغلات)
  static const ramadanTasks = [
    'fast',
    'taraweeh',
    'juz',
    'adhkar',
    'sadaqa',
    'dua',
  ];

  Set<String> ramadanDoneOn(DateTime day) {
    try {
      final m = jsonDecode(_prefs.getString('ramadanDone') ?? '{}') as Map;
      return {...((m[_dayKey(day)] as List?) ?? const []).cast<String>()};
    } catch (_) {
      return {};
    }
  }

  Future<void> toggleRamadanTask(DateTime day, String task) async {
    Map<String, dynamic> m;
    try {
      m = Map<String, dynamic>.from(
        jsonDecode(_prefs.getString('ramadanDone') ?? '{}') as Map,
      );
    } catch (_) {
      m = {};
    }
    final k = _dayKey(day);
    final set = ramadanDoneOn(day);
    if (!set.remove(task)) set.add(task);
    m[k] = set.toList();
    // نخلي آخر ٤٠ يوم بس
    final keys = m.keys.toList()..sort();
    for (final old in keys.take((keys.length - 40).clamp(0, keys.length))) {
      m.remove(old);
    }
    await _prefs.setString('ramadanDone', jsonEncode(m));
    notifyListeners();
  }

  // ---------- الصوت داخل التطبيق (1.8.0) ----------
  /// صوت الأذان من ٠ إلى ١، مستقل عن صوت الموبايل (١ = كامل)
  double get adhanVolume =>
      (_prefs.getDouble('adhanVolume') ?? 1.0).clamp(0.05, 1.0);

  /// صوت القرآن والتلاوات والمعاينات داخل التطبيق
  double get quranVolume =>
      (_prefs.getDouble('quranVolume') ?? 1.0).clamp(0.05, 1.0);

  /// أصوات المسبحة والأذكار والمعاينات داخل التطبيق
  double get soundsVolume =>
      (_prefs.getDouble('soundsVolume') ?? 0.7).clamp(0.05, 1.0);

  Future<void> setVolumes({
    double? adhan,
    double? quran,
    double? sounds,
  }) async {
    if (sounds != null) {
      await _prefs.setDouble('soundsVolume', sounds.clamp(0.05, 1.0));
    }
    if (adhan != null) {
      await _prefs.setDouble('adhanVolume', adhan.clamp(0.05, 1.0));
    }
    if (quran != null) {
      await _prefs.setDouble('quranVolume', quran.clamp(0.05, 1.0));
    }
    notifyListeners();
  }

  // ---------- الترتيل (1.8.0) ----------
  /// «قرأت مؤخرًا»: آخر ٥ أماكن بالترتيل (صفحة، سورة، آية)، الأحدث أول
  List<(int, int, int)> get tarteelRecent {
    try {
      final raw = jsonDecode(_prefs.getString('tarteelRecent') ?? '[]');
      return [
        for (final e in raw as List)
          if (e is List && e.length == 3)
            (e[0] as int, e[1] as int, e[2] as int),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> addTarteelRecent(int page, int surah, int ayah) async {
    if (page < 1 || page > 604) return;
    // نفس السورة تنحسب مكان واحد (آخر مكان بيها)
    final list = [
      (page, surah, ayah),
      for (final e in tarteelRecent)
        if (e.$2 != surah) e,
    ].take(5).toList();
    await _prefs.setString(
      'tarteelRecent',
      jsonEncode([
        for (final e in list) [e.$1, e.$2, e.$3],
      ]),
    );
  }

  /// المتابعة المباشرة كلمة بكلمة بنموذج التجويد (إذا نازل). اختياري، شغّال
  bool get tarteelLive => _prefs.getBool('tarteelLive') ?? true;

  Future<void> setTarteelLive(bool v) async {
    await _prefs.setBool('tarteelLive', v);
    notifyListeners();
  }

  /// «اسمع تلاوتك»: يحفظ صوتك بالجلسة على الموبايل بس (اختياري، مطفي)
  bool get tarteelSaveVoice => _prefs.getBool('tarteelSaveVoice') ?? false;

  Future<void> setTarteelSaveVoice(bool v) async {
    await _prefs.setBool('tarteelSaveVoice', v);
    notifyListeners();
  }

  /// تحدي اليوم بصفحة الترتيل (اختياري، يبين إلا إذا طفيته)
  bool get tarteelChallenge => _prefs.getBool('tarteelChallenge') ?? true;

  Future<void> setTarteelChallenge(bool v) async {
    await _prefs.setBool('tarteelChallenge', v);
    notifyListeners();
  }

  /// عرضنا «النموذج الأدق» مرة على الواي فاي (حتى ما نكرره)
  bool get tarteelBaseOffered => _prefs.getBool('tarteelBaseOffered') ?? false;

  Future<void> setTarteelBaseOffered() =>
      _prefs.setBool('tarteelBaseOffered', true);

  /// عرضنا تنزيل «المتابعة كلمة بكلمة» مرة على الواي فاي
  bool get tarteelLiveOffered => _prefs.getBool('tarteelLiveOffered') ?? false;

  Future<void> setTarteelLiveOffered() =>
      _prefs.setBool('tarteelLiveOffered', true);

  // ---------- التنبيهات ----------
  /// الأذان يشتغل من التطبيق نفسه حتى أي زر جانبي (الصوت أو التشغيل)
  /// يوقفه والموبايل مقفول (أندرويد، اختياري)
  bool get adhanButtonsStop => _prefs.getBool('adhanButtonsStop') ?? false;

  Future<void> setAdhanButtonsStop(bool v) async {
    await _prefs.setBool('adhanButtonsStop', v);
    notifyListeners();
  }

  /// تنبيه «قبل الأذان» يطلع بأعلى أهمية حتى يضوي الشاشة (أغلب الموبايلات)
  bool get beforeWake => _prefs.getBool('beforeWake') ?? false;

  Future<void> setBeforeWake(bool v) async {
    await _prefs.setBool('beforeWake', v);
    notifyListeners();
  }

  /// شكل ساعة المواقيت: دائرة اليوم، ساعة بأرقام، أرقام كبيرة، أو ساعة رملية
  /// (الرملية للوقت الباقي: بالواجهة الرئيسية والويدجت وقفل الشاشة)
  static const clockStyles = ['ring', 'classic', 'digital', 'hourglass'];
  String get clockStyle {
    final v = _prefs.getString('clockStyle') ?? 'ring';
    return clockStyles.contains(v) ? v : 'ring';
  }

  /// شكل علامات الصلوات على الساعة: نقطة، نجمة، أو خط
  static const clockMarkers = ['dot', 'star', 'bar'];

  /// ١.١٥.١: انشال اختيار «علامة الصلاة» (كلمته «شيلها»): العلامة نقطة دائمًا
  String get clockMarker => 'dot';

  /// ١.١٥.١: ساعة قفل الشاشة (صورة إشعار الأوقات) لها اختياراتها لحالها،
  /// مفصولة عن مربع الشاشة الرئيسية. قبل ما يغيّرها تبقى مثل ما جانت
  /// (تاخذ اختيارات المربع القديمة).
  String get lockDialStyle {
    final v = _prefs.getString('lockDialStyle') ?? clockStyle;
    return clockStyles.contains(v) ? v : clockStyle;
  }

  String get lockDialMarker => 'dot';

  String get lockDialSize {
    final v = _prefs.getString('lockDialSize') ?? widgetSize;
    return widgetSizes.contains(v) ? v : widgetSize;
  }

  String get lockDialTheme => _prefs.getString('lockDialTheme') ?? widgetTheme;

  /// يثبّت اختيارات ساعة القفل الحالية قبل أي تغيير بالمربع، حتى ما تتغيّر وياه
  Future<void> pinLockDial() async {
    for (final (k, v) in [
      ('lockDialStyle', lockDialStyle),
      ('lockDialMarker', lockDialMarker),
      ('lockDialSize', lockDialSize),
      ('lockDialTheme', lockDialTheme),
    ]) {
      if (!_prefs.containsKey(k)) await _prefs.setString(k, v);
    }
  }

  Future<void> setLockDial({
    String? style,
    String? marker,
    String? size,
    String? theme,
  }) async {
    await pinLockDial();
    if (style != null && clockStyles.contains(style)) {
      await _prefs.setString('lockDialStyle', style);
    }
    if (marker != null && clockMarkers.contains(marker)) {
      await _prefs.setString('lockDialMarker', marker);
    }
    if (size != null && widgetSizes.contains(size)) {
      await _prefs.setString('lockDialSize', size);
    }
    if (theme != null) await _prefs.setString('lockDialTheme', theme);
    notifyListeners();
  }

  Future<void> setClock({String? style, String? marker}) async {
    await pinLockDial();
    if (style != null && clockStyles.contains(style)) {
      await _prefs.setString('clockStyle', style);
    }
    if (marker != null && clockMarkers.contains(marker)) {
      await _prefs.setString('clockMarker', marker);
    }
    notifyListeners();
  }

  Future<void> setNotifyBefore(bool v) async {
    notifyBefore = v;
    await _prefs.setBool('notifyBefore', v);
    notifyListeners();
  }

  Future<void> setNotifyAtAdhan(bool v) async {
    notifyAtAdhan = v;
    await _prefs.setBool('notifyAtAdhan', v);
    notifyListeners();
  }

  Future<void> setMinutesBefore(int v) async {
    minutesBefore = v;
    await _prefs.setInt('minutesBefore', v);
    notifyListeners();
  }

  // ---------- الخط ----------
  Future<void> setTextScale(double v) async {
    textScale = v;
    await _prefs.setDouble('textScale', v);
    notifyListeners();
  }

  Future<void> setAyahMarker(String v) async {
    ayahMarker = v;
    await _prefs.setString('ayahMarker', v);
    notifyListeners();
  }

  Future<void> setQuranLargePrint(bool v) async {
    quranLargePrint = v;
    await _prefs.setBool('quranLargePrint', v);
    notifyListeners();
  }

  Future<void> setQuranFontId(String id) async {
    // خط مصحف المدينة (القديم و٣٫٠) يحتاج نصّه العثماني، نحمّله قبل ما نبدّل
    if (AppTheme.isUthmaniFont(id)) {
      try {
        await QuranService.loadHafs();
      } catch (_) {}
    }
    quranFontId = id;
    await _prefs.setString('quranFontId', id);
    notifyListeners();
  }

  /// حجم خط الترتيل (لوحده، أصغر من المصحف حتى تبين الصفحة كلها)
  double get tarteelFontSize => _prefs.getDouble('tarteelFontSize') ?? 22;

  Future<void> setTarteelFontSize(double v) async {
    await _prefs.setDouble('tarteelFontSize', v.clamp(16, 40).toDouble());
    notifyListeners();
  }

  Future<void> setQuranFontSize(double v) async {
    quranFontSize = v.clamp(20, 48);
    await _prefs.setDouble('quranFontSize', quranFontSize);
    notifyListeners();
  }

  // ---------- القرآن ----------
  Future<void> setLastQuranPage(int page) async {
    lastQuranPage = page;
    await _prefs.setInt('lastQuranPage', page);
    // ما نسوي notifyListeners هنا حتى ما تنبني الشاشة كل ما تقلب صفحة
  }

  void refreshLastPage() => notifyListeners();

  /// يسجّل إن اليوم استعمل التطبيق (نحتاجه بس حتى نعرف وقت طلب التقييم)
  Future<void> markUsedToday() async {
    if (reviewAsked) return;
    final n = DateTime.now();
    final k = '${n.year}-${n.month}-${n.day}';
    if (usedDays.add(k)) {
      await _prefs.setStringList('usedDays', usedDays.toList());
    }
  }

  Future<void> setUpdatePromptOn(bool v) async {
    updatePromptOn = v;
    await _prefs.setBool('updatePromptOn', v);
    notifyListeners();
  }

  /// نفحص التحديث مرة باليوم بس
  bool get shouldCheckUpdate =>
      DateTime.now().millisecondsSinceEpoch - updateCheckedAt >
      const Duration(hours: 1).inMilliseconds;

  Future<void> markUpdateChecked() async {
    updateCheckedAt = DateTime.now().millisecondsSinceEpoch;
    await _prefs.setInt('updateCheckedAt', updateCheckedAt);
  }

  /// نطلب التقييم بعد ما يستعمل التطبيق ٥ أيام مختلفة، ومرة وحدة بس
  bool get shouldAskReview => !reviewAsked && usedDays.length >= 5;

  Future<void> setReviewAsked() async {
    reviewAsked = true;
    usedDays = {};
    await _prefs.setBool('reviewAsked', true);
    await _prefs.remove('usedDays');
  }

  /// آخر آية وقف عندها بالقراءة (تنحفظ تلقائياً لما يضغط على آية)
  Future<void> setLastAyah(int surah, int ayah, {bool notify = true}) async {
    lastQuranSurah = surah;
    lastQuranAyah = ayah;
    await _prefs.setInt('lastQuranSurah', surah);
    await _prefs.setInt('lastQuranAyah', ayah);
    if (notify) notifyListeners();
  }

  /// علامة التوقف: الآية اللي اختارها حتى يرجعلها بسهولة
  // ---------------- أهدافي اليوم ----------------
  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// الأهداف اللي خلّصها اليوم (إذا تبدّل اليوم ترجع فاضية)
  List<String> goalsDoneToday([DateTime? now]) =>
      goalsDay == dayKey(now ?? DateTime.now()) ? goalsDone : const [];

  Future<void> toggleGoal(String id, [DateTime? now]) async {
    final today = dayKey(now ?? DateTime.now());
    final done = List.of(goalsDoneToday(now));
    done.contains(id) ? done.remove(id) : done.add(id);
    goalsDay = today;
    goalsDone = done;
    final full = goalsSelected.isNotEmpty && goalsSelected.every(done.contains);
    final days = List.of(goalsFullDays)..remove(today);
    if (full) days.add(today);
    if (days.length > 400) days.removeRange(0, days.length - 400);
    goalsFullDays = days;
    await _prefs.setString('goalsDay', today);
    await _prefs.setStringList('goalsDone', done);
    await _prefs.setStringList('goalsFullDays', days);
    snapshotDay(now);
    notifyListeners();
  }

  // ---------------- سنن الجمعة ----------------
  /// السنن اللي أشّر عليها بهاي الجمعة (جمعة جديدة = ترجع فاضية)
  List<String> fridayDoneFor(String key) =>
      fridayKey == key ? fridayDone : const [];

  Future<void> toggleFriday(String key, String id) async {
    final done = List.of(fridayDoneFor(key));
    done.contains(id) ? done.remove(id) : done.add(id);
    fridayKey = key;
    fridayDone = done;
    await _prefs.setString('fridayKey', key);
    await _prefs.setStringList('fridayDone', done);
    notifyListeners();
  }

  // ---------------- نجوم ركن الأطفال ----------------
  /// النجوم اللي أخذها اليوم (يوم جديد = ترجع فاضية)
  List<String> kidsDoneFor(String key) => kidsKey == key ? kidsDone : const [];

  Future<void> toggleKids(String key, String id) async {
    final done = List.of(kidsDoneFor(key));
    done.contains(id) ? done.remove(id) : done.add(id);
    kidsKey = key;
    kidsDone = done;
    await _prefs.setString('kidsKey', key);
    await _prefs.setStringList('kidsDone', done);
    notifyListeners();
  }

  Future<void> setGoalsSelected(List<String> ids) async {
    goalsSelected = ids;
    await _prefs.setStringList('goalsSelected', ids);
    notifyListeners();
  }

  /// كم يوم ورا بعض كمّل بيها أهدافه (إذا اليوم بعده ما كمّل، نحسب من البارحة)
  /// أيام متتالية مكمّل بيها أهدافه. يوم العذر ما ينحسب وما يكسر السلسلة.
  int goalsStreak([DateTime? now]) {
    final set = goalsFullDays.toSet();
    final excuse = goalsExcuseDays.toSet();
    var d = now ?? DateTime.now();
    d = DateTime(d.year, d.month, d.day);
    if (!set.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    for (var guard = 0; guard < 4000; guard++) {
      final k = dayKey(d);
      if (set.contains(k)) {
        n++;
      } else if (!excuse.contains(k)) {
        break;
      }
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  bool isExcuseDay([DateTime? day]) =>
      goalsExcuseDays.contains(dayKey(day ?? DateTime.now()));

  /// يوم عذر (اختياري): يشيله أو يحطه لليوم. نحتفظ بآخر سنة بس.
  Future<void> toggleExcuseDay([DateTime? day]) async {
    final k = dayKey(day ?? DateTime.now());
    final days = List.of(goalsExcuseDays);
    if (!days.remove(k)) days.add(k);
    days.sort();
    while (days.length > 400) {
      days.removeAt(0);
    }
    goalsExcuseDays = days;
    await _prefs.setStringList('goalsExcuseDays', days);
    notifyListeners();
  }

  Future<void> setAutoTurnSecs(int v) async {
    autoTurnSecs = v;
    await _prefs.setInt('autoTurnSecs', v);
    notifyListeners();
  }

  bool get hasStopMark => stopSurah > 0 && stopAyah > 0;

  bool isStopMark(int surah, int ayah) =>
      stopSurah == surah && stopAyah == ayah;

  Future<void> setStopMark(int surah, int ayah) async {
    stopSurah = surah;
    stopAyah = ayah;
    await _prefs.setInt('stopSurah', surah);
    await _prefs.setInt('stopAyah', ayah);
    notifyListeners();
  }

  Future<void> clearStopMark() async {
    stopSurah = 0;
    stopAyah = 0;
    await _prefs.remove('stopSurah');
    await _prefs.remove('stopAyah');
    notifyListeners();
  }

  /// آخر آية سمعها (حتى يكمل الاستماع من نفس المكان)
  Future<void> setLastHeard(int surah, int ayah) async {
    lastHeardSurah = surah;
    lastHeardAyah = ayah;
    await _prefs.setInt('lastHeardSurah', surah);
    await _prefs.setInt('lastHeardAyah', ayah);
  }

  Future<void> setAyahReciter(String id) async {
    ayahReciter = id;
    await _prefs.setString('ayahReciter', id);
    notifyListeners();
  }

  Future<void> setAyahKeep(bool v) async {
    ayahKeep = v;
    PlayerService.keepAyat = v;
    await _prefs.setBool('ayahKeep', v);
    notifyListeners();
  }

  Future<void> setAyahSaveData(bool v) async {
    ayahSaveData = v;
    await _prefs.setBool('ayahSaveData', v);
    notifyListeners();
  }

  Future<void> setFollowAudio(bool v) async {
    followAudio = v;
    await _prefs.setBool('followAudio', v);
    notifyListeners();
  }

  // ---------- المسبحة ----------
  int tasbeehCount(String key) => tasbeeh[key] ?? 0;

  Future<void> setTasbeehCount(String key, int value) async {
    final before = tasbeeh[key] ?? 0;
    tasbeeh[key] = value;
    await _prefs.setString('tasbeeh', jsonEncode(tasbeeh));
    // إنجاز اليوم: نحسب بس الزيادة (التصفير ما ينقص من اليوم)
    if (value > before) {
      await _addDhikr(value - before, _isIstighfar(key));
      await _logTasbeeh(value - before);
    }
    if (tasbeehLockOn) SystemService.tasbeehLock();
    notifyListeners();
  }

  // ---------- المسبحة بقفل الشاشة (1.8.0، اختيارية) ----------
  /// إشعار ثابت بيه الذكر والعدد وزر +١ وزر «التالي». مطفي بالأصل.
  bool get tasbeehLockOn => _prefs.getBool('tasbeehLockOn') ?? false;

  static const tasbeehLockDefault = [
    'subhan',
    'hamd',
    'akbar',
    'istighfar',
    'salawat',
  ];

  /// الأذكار اللي يدور بيها زر «التالي»، بالترتيب اللي اختاره
  List<String> get tasbeehLockKeys {
    try {
      final v = jsonDecode(_prefs.getString('tasbeehLockKeys') ?? '');
      final l = [for (final e in v as List) '$e'];
      if (l.isNotEmpty) return l;
    } catch (_) {}
    return tasbeehLockDefault;
  }

  /// [cfg]: النصوص والأهداف والأزرار جاهزة للإشعار (تتبنى بالشاشة لأنها تحتاج اللغة)
  Future<void> setTasbeehLock({
    bool? on,
    List<String>? keys,
    String? cfg,
  }) async {
    if (keys != null && keys.isNotEmpty) {
      await _prefs.setString('tasbeehLockKeys', jsonEncode(keys));
      await _prefs.setInt('tasbeehLockIdx', 0);
    }
    if (cfg != null) await _prefs.setString('tasbeehLockCfg', cfg);
    if (on != null) await _prefs.setBool('tasbeehLockOn', on);
    await SystemService.tasbeehLock();
    notifyListeners();
  }

  /// لما يرجع للتطبيق: نقرأ اللي انحسب من إشعار القفل، ونضيفه لإنجاز اليوم
  /// زر سريع بشاشة القفل («مربعات») يطلب يفتح قسم: نقراه مرة وحدة ونمسحه
  Future<String?> takeLockOpen() async {
    try {
      await _prefs.reload();
    } catch (_) {}
    final v = _prefs.getString('lockOpenSection');
    if (v == null) return null;
    await _prefs.remove('lockOpenSection');
    // إذا ما فتح الموبايل وقتها، ما نفتح القسم بعدين على غفلة
    final parts = v.split('|');
    final at = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
    final age = DateTime.now().millisecondsSinceEpoch - at;
    if (age < 0 || age > 2 * 60 * 1000) return null;
    return parts.first;
  }

  Future<void> setLockOpen(String section) => _prefs.setString(
    'lockOpenSection',
    '$section|${DateTime.now().millisecondsSinceEpoch}',
  );

  Future<void> reloadTasbeehFromLock() async {
    if (_prefs.getString('tasbeehLockCfg') == null) return;
    final before = Map<String, int>.of(tasbeeh);
    try {
      await _prefs.reload();
    } catch (_) {
      return;
    }
    final t = _prefs.getString('tasbeeh');
    if (t != null) {
      tasbeeh = Map<String, dynamic>.from(
        jsonDecode(t) as Map,
      ).map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    for (final e in tasbeeh.entries) {
      final d = e.value - (before[e.key] ?? 0);
      if (d > 0) await _addDhikr(d, _isIstighfar(e.key));
    }
    notifyListeners();
  }

  // ---------- المسبحة (1.8.0) ----------
  /// شكل المسبحة: الأصلي، خرز دائري، قرص، كهرمان، أو جرار (بعد الصلاة)
  static const tasbeehLooks = ['classic', 'ring', 'disc', 'amber', 'jars'];
  String get tasbeehLook {
    final v = _prefs.getString('tasbeehLook') ?? 'classic';
    return tasbeehLooks.contains(v) ? v : 'classic';
  }

  /// لون الخرز
  static const beadColors = {
    'amber': 0xFFE59A2F,
    'emerald': 0xFF2FB57A,
    'pearl': 0xFFE9E2D0,
    'rose': 0xFFE27D9A,
    'sky': 0xFF5AB0E8,
    'gold': 0xFFD4AF37,
    'onyx': 0xFF55585E,
  };
  String get beadColor {
    final v = _prefs.getString('beadColor') ?? 'amber';
    return beadColors.containsKey(v) ? v : 'amber';
  }

  /// صوت الخرزة: بلا، خشب، كهرمان، أو زجاج
  static const beadSounds = ['off', 'wood', 'amber', 'glass'];
  String get beadSound {
    final v = _prefs.getString('beadSound');
    if (v != null && beadSounds.contains(v)) return v;
    return tasbeehClick ? 'wood' : 'off';
  }

  /// هدف اليوم بالمسبحة (٠ = بلا هدف)
  static const tasbeehGoals = [0, 100, 300, 500, 1000];
  int get tasbeehDailyGoal {
    final v = _prefs.getInt('tasbeehGoal') ?? 0;
    return tasbeehGoals.contains(v) ? v : 0;
  }

  Future<void> setTasbeehStyle({
    String? look,
    String? color,
    String? sound,
    int? goal,
  }) async {
    if (look != null && tasbeehLooks.contains(look)) {
      await _prefs.setString('tasbeehLook', look);
    }
    if (color != null && beadColors.containsKey(color)) {
      await _prefs.setString('beadColor', color);
    }
    if (sound != null && beadSounds.contains(sound)) {
      await _prefs.setString('beadSound', sound);
      tasbeehClick = sound != 'off';
      await _prefs.setBool('tasbeehClick', tasbeehClick);
    }
    if (goal != null && tasbeehGoals.contains(goal)) {
      await _prefs.setInt('tasbeehGoal', goal);
    }
    notifyListeners();
  }

  /// سجل المسبحة: كم سبّح كل يوم (آخر ٣٠ يوم)
  Map<String, int> get tasbeehLog {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(_prefs.getString('tasbeehLog') ?? '{}') as Map,
      ).map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  int tasbeehOn(DateTime day) => tasbeehLog[dayKey(day)] ?? 0;

  Future<void> _logTasbeeh(int n) async {
    final m = tasbeehLog;
    final k = dayKey(DateTime.now());
    m[k] = (m[k] ?? 0) + n;
    final keys = m.keys.toList()..sort();
    for (final old in keys.take((keys.length - 30).clamp(0, keys.length))) {
      m.remove(old);
    }
    await _prefs.setString('tasbeehLog', jsonEncode(m));
  }

  bool _isIstighfar(String key) {
    if (key == 'istighfar') return true;
    for (final c in tasbeehCustom) {
      if (c.key == key) return c.text.contains('ستغفر');
    }
    return false;
  }

  // ---------- إنجاز اليوم (على الجهاز بس، يبدي من جديد كل يوم) ----------
  /// الصلوات اللي أشّر عليها اليوم بنفسه
  List<String> prayedToday([DateTime? now]) =>
      _prefs.getString('prayedDay') == dayKey(now ?? DateTime.now())
      ? (_prefs.getStringList('prayedList') ?? const [])
      : const [];

  Future<void> togglePrayed(String prayerKey, [DateTime? now]) async {
    final list = List.of(prayedToday(now));
    list.contains(prayerKey) ? list.remove(prayerKey) : list.add(prayerKey);
    await _prefs.setString('prayedDay', dayKey(now ?? DateTime.now()));
    await _prefs.setStringList('prayedList', list);
    snapshotDay(now);
    notifyListeners();
  }

  bool get _dhikrIsToday =>
      _prefs.getString('dhikrDay') == dayKey(DateTime.now());

  /// كم ذكر سبّح اليوم بالمسبحة (كل الأذكار)، وكم منها استغفار
  int get dhikrToday => _dhikrIsToday ? _prefs.getInt('dhikrCount') ?? 0 : 0;
  int get istighfarToday =>
      _dhikrIsToday ? _prefs.getInt('istighfarCount') ?? 0 : 0;

  Future<void> _addDhikr(int n, bool istighfar) async {
    final d = dhikrToday + n;
    final i = istighfarToday + (istighfar ? n : 0);
    await _prefs.setString('dhikrDay', dayKey(DateTime.now()));
    await _prefs.setInt('dhikrCount', d);
    await _prefs.setInt('istighfarCount', i);
    snapshotDay();
  }

  /// نسبة كل يوم (آخر ٣٠ يوم) حتى يشوف أيامه السابقة
  Map<String, int> get dayPercents {
    final raw = _prefs.getString('dayPct');
    if (raw == null) return {};
    try {
      return Map<String, dynamic>.from(
        jsonDecode(raw) as Map,
      ).map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  /// يحفظ نسبة اليوم بدون ما يعيد رسم الشاشة
  void snapshotDay([DateTime? now]) {
    final day = dayKey(now ?? DateTime.now());
    final m = dayPercents;
    final pct = DaySummary.of(this, now).percent;
    if (m[day] == pct) return;
    m[day] = pct;
    final keys = m.keys.toList()..sort();
    while (keys.length > 30) {
      m.remove(keys.removeAt(0));
    }
    _prefs.setString('dayPct', jsonEncode(m));
  }

  /// أكثر عدد للتسبيحات الخاصة، حتى تبقى القائمة مرتبة
  static const int maxCustomTasbeeh = 20;

  /// يضيف تسبيحة من عند المستخدم ويرجّع مفتاح عدّها، أو null إذا امتلأت
  Future<String?> addCustomTasbeeh(String text, int target) async {
    final clean = text.trim();
    if (clean.isEmpty || tasbeehCustom.length >= maxCustomTasbeeh) return null;
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    tasbeehCustom = [
      ...tasbeehCustom,
      CustomTasbeeh(id: id, text: clean, target: target.clamp(1, 100000)),
    ];
    await _prefs.setString(
      'tasbeehCustom',
      CustomTasbeeh.encode(tasbeehCustom),
    );
    notifyListeners();
    return CustomTasbeeh.keyOf(id);
  }

  /// يحذف التسبيحة الخاصة وعدّها ويا بعض
  Future<void> removeCustomTasbeeh(String id) async {
    tasbeehCustom = tasbeehCustom.where((c) => c.id != id).toList();
    tasbeeh.remove(CustomTasbeeh.keyOf(id));
    await _prefs.setString(
      'tasbeehCustom',
      CustomTasbeeh.encode(tasbeehCustom),
    );
    await _prefs.setString('tasbeeh', jsonEncode(tasbeeh));
    notifyListeners();
  }

  Future<void> setTasbeehFeel({
    String? haptic,
    bool? click,
    int? target,
    bool? volumeKeys,
  }) async {
    if (haptic != null && const {'off', 'light', 'medium'}.contains(haptic)) {
      tasbeehHaptic = haptic;
    }
    if (click != null) tasbeehClick = click;
    if (target != null && target > 0) tasbeehTarget = target;
    if (volumeKeys != null) tasbeehVolumeKeys = volumeKeys;
    await _prefs.setString('tasbeehHaptic', tasbeehHaptic);
    await _prefs.setBool('tasbeehClick', tasbeehClick);
    await _prefs.setInt('tasbeehTarget', tasbeehTarget);
    await _prefs.setBool('tasbeehVolumeKeys', tasbeehVolumeKeys);
    notifyListeners();
  }

  // ---------- عدادات الأذكار (تتصفّر كل يوم) ----------
  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Map<int, int> adhkarProgress(String category) {
    final raw = _prefs.getString('adhkar_$category');
    if (raw == null) return {};
    final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (m['day'] != _todayKey()) return {};
    final p = Map<String, dynamic>.from(m['p'] as Map);
    return p.map((k, v) => MapEntry(int.parse(k), (v as num).toInt()));
  }

  Future<void> saveAdhkarProgress(
    String category,
    Map<int, int> progress,
  ) async {
    await _prefs.setString(
      'adhkar_$category',
      jsonEncode({
        'day': _todayKey(),
        'p': progress.map((k, v) => MapEntry(k.toString(), v)),
      }),
    );
    snapshotDay();
  }

  /// [days] = بعد كم يوم ترجع البطاقة، أو null = لا تطلع بعد
  Future<void> hideReliabilityNudge({int? days}) async {
    reliabilityNudgeAfter = days == null
        ? -1
        : DateTime.now().add(Duration(days: days)).millisecondsSinceEpoch;
    await _prefs.setInt('reliabilityNudgeAfter', reliabilityNudgeAfter);
    notifyListeners();
  }

  Future<void> setOnboardingDone() async {
    onboardingDone = true;
    await _prefs.setBool('onboardingDone', true);
  }

  // ---------- دروس الجودي ----------
  /// الدروس اللي خلّصها (أرقامها)
  Set<int> get lessonsDone => {
    for (final x in _prefs.getStringList('lessonsDone') ?? const <String>[])
      ?int.tryParse(x),
  };

  Future<void> setLessonDone(int id, {bool done = true}) async {
    final all = lessonsDone;
    done ? all.add(id) : all.remove(id);
    await _prefs.setStringList('lessonsDone', [
      for (final x in all.toList()..sort()) '$x',
    ]);
    notifyListeners();
  }

  /// يرجع الدروس كلها من جديد (بعد تأكيد)
  Future<void> resetLessons() async {
    await _prefs.remove('lessonsDone');
    notifyListeners();
  }
}

/// علامة مرجعية بالمصحف
/// مذكرة وحدة بـ«مذكراتي»
class JournalEntry {
  final String id;
  final DateTime date;
  final String text;
  const JournalEntry(this.id, this.date, this.text);

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date.toIso8601String(),
    'text': text,
  };

  factory JournalEntry.fromJson(Map<String, dynamic> m) => JournalEntry(
    '${m['id']}',
    DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(),
    '${m['text'] ?? ''}',
  );
}

class QuranBookmark {
  final int page;
  final int surah;
  final int ayah;
  final DateTime date;
  const QuranBookmark(this.page, this.surah, this.ayah, this.date);

  Map<String, dynamic> toJson() => {
    'page': page,
    'surah': surah,
    'ayah': ayah,
    'date': date.toIso8601String(),
  };

  factory QuranBookmark.fromJson(Map<String, dynamic> m) => QuranBookmark(
    (m['page'] as num).toInt(),
    (m['surah'] as num).toInt(),
    (m['ayah'] as num).toInt(),
    DateTime.tryParse(m['date'] as String? ?? '') ?? DateTime.now(),
  );
}

/// يوصل الإعدادات لكل الشاشات
class AppScope extends InheritedNotifier<SettingsService> {
  const AppScope({
    super.key,
    required SettingsService settings,
    required super.child,
  }) : super(notifier: settings);

  static SettingsService of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static SettingsService read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// تسبيحة كتبها المستخدم بنفسه: النص والعدد اللي يريده
class CustomTasbeeh {
  final String id;
  final String text;
  final int target;
  const CustomTasbeeh({
    required this.id,
    required this.text,
    required this.target,
  });

  /// مفتاح عدّها بخريطة المسبحة
  static String keyOf(String id) => 'custom_$id';
  String get key => keyOf(id);

  Map<String, Object> toJson() => {'id': id, 'text': text, 'target': target};

  static String encode(List<CustomTasbeeh> list) =>
      jsonEncode(list.map((c) => c.toJson()).toList());

  static List<CustomTasbeeh> decode(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final out = <CustomTasbeeh>[];
      for (final e in jsonDecode(raw) as List) {
        final m = Map<String, dynamic>.from(e as Map);
        final id = m['id'];
        final text = m['text'];
        final target = m['target'];
        if (id is String && text is String && target is num && target > 0) {
          out.add(CustomTasbeeh(id: id, text: text, target: target.toInt()));
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }
}
