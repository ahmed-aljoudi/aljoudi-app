import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/city.dart';

/// طرق حساب مواقيت الصلاة المتاحة بالإعدادات
class CalcMethodOption {
  final String key;
  final String name;
  const CalcMethodOption(this.key, this.name);
}

const List<CalcMethodOption> kCalcMethods = [
  CalcMethodOption('mwl', 'رابطة العالم الإسلامي'),
  CalcMethodOption('jafari', 'الجعفري (معهد ليفا - قم)'),
  CalcMethodOption('umm_al_qura', 'أم القرى (مكة المكرمة)'),
  CalcMethodOption('egyptian', 'الهيئة المصرية العامة للمساحة'),
  CalcMethodOption('karachi', 'جامعة العلوم الإسلامية - كراتشي'),
  CalcMethodOption('kuwait', 'الكويت'),
  CalcMethodOption('qatar', 'قطر'),
  CalcMethodOption('dubai', 'دبي'),
  CalcMethodOption('turkiye', 'تركيا (ديانت)'),
  CalcMethodOption('tehran', 'معهد الجيوفيزياء - طهران'),
];

/// أسماء الأوقات المحفوظة بالتعديلات اليدوية
const List<String> kPrayerKeys = [
  'fajr',
  'sunrise',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

/// كل إعدادات التطبيق ومحفوظاته بمكان واحد.
/// تنحفظ على الجهاز نفسه فقط، وما تطلع لأي مكان.
class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;

  int cityIndex = 0;
  String methodKey = 'mwl';
  bool hanafiAsr = false;
  Map<String, int> offsets = {for (final k in kPrayerKeys) k: 0};
  bool notifyBefore = true;
  bool notifyAtAdhan = true;
  int minutesBefore = 10;
  double textScale = 1.0;
  double quranFontSize = 28;
  int lastQuranPage = 0; // 0 = بعد ما قرى
  Map<String, int> tasbeeh = {};
  bool onboardingDone = false;

  City get city => kCities[cityIndex.clamp(0, kCities.length - 1)];

  String get methodName => kCalcMethods
      .firstWhere((m) => m.key == methodKey, orElse: () => kCalcMethods.first)
      .name;

  void _load() {
    cityIndex = _prefs.getInt('cityIndex') ?? 0;
    methodKey = _prefs.getString('methodKey') ?? AppConfig.defaultCalcMethod;
    hanafiAsr = _prefs.getBool('hanafiAsr') ?? false;
    final off = _prefs.getString('offsets');
    if (off != null) {
      final m = Map<String, dynamic>.from(jsonDecode(off) as Map);
      for (final k in kPrayerKeys) {
        offsets[k] = (m[k] as num?)?.toInt() ?? 0;
      }
    }
    notifyBefore = _prefs.getBool('notifyBefore') ?? true;
    notifyAtAdhan = _prefs.getBool('notifyAtAdhan') ?? true;
    minutesBefore = _prefs.getInt('minutesBefore') ?? 10;
    textScale = _prefs.getDouble('textScale') ?? 1.0;
    quranFontSize = _prefs.getDouble('quranFontSize') ?? 28;
    lastQuranPage = _prefs.getInt('lastQuranPage') ?? 0;
    final t = _prefs.getString('tasbeeh');
    if (t != null) {
      tasbeeh = Map<String, dynamic>.from(
        jsonDecode(t) as Map,
      ).map((k, v) => MapEntry(k, (v as num).toInt()));
    }
    onboardingDone = _prefs.getBool('onboardingDone') ?? false;
  }

  // ---------- مواقيت الصلاة ----------
  Future<void> setCity(int i) async {
    cityIndex = i;
    await _prefs.setInt('cityIndex', i);
    notifyListeners();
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

  // ---------- التنبيهات ----------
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

  // ---------- المسبحة ----------
  int tasbeehCount(String key) => tasbeeh[key] ?? 0;

  Future<void> setTasbeehCount(String key, int value) async {
    tasbeeh[key] = value;
    await _prefs.setString('tasbeeh', jsonEncode(tasbeeh));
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
  }

  Future<void> setOnboardingDone() async {
    onboardingDone = true;
    await _prefs.setBool('onboardingDone', true);
  }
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
