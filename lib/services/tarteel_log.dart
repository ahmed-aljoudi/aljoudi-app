import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// يوم واحد بقسم الترتيل: كم ثانية سمّع، كم كلمة طلعت صح، كم غلط، وكم صفحة خلّص.
class TarteelDay {
  TarteelDay({
    this.secs = 0,
    this.words = 0,
    this.mistakes = 0,
    this.pages = 0,
    this.ayat = 0,
    this.perfect = 0,
  });
  int secs;
  int words;
  int mistakes;
  int pages;

  /// كم آية كمّلها
  int ayat;

  /// كم صفحة خلّصها بلا ولا غلطة
  int perfect;

  Map<String, int> toJson() => {
    's': secs,
    'w': words,
    'm': mistakes,
    'p': pages,
    'a': ayat,
    'f': perfect,
  };
  factory TarteelDay.fromJson(Map<String, dynamic> j) => TarteelDay(
    secs: (j['s'] as num?)?.toInt() ?? 0,
    words: (j['w'] as num?)?.toInt() ?? 0,
    mistakes: (j['m'] as num?)?.toInt() ?? 0,
    pages: (j['p'] as num?)?.toInt() ?? 0,
    ayat: (j['a'] as num?)?.toInt() ?? 0,
    perfect: (j['f'] as num?)?.toInt() ?? 0,
  );
}

/// آية غلط بيها: كم مرة، آخر يوم، والكلمات (كما بالمصحف) اللي غلط بيها.
class TarteelMistake {
  TarteelMistake(
    this.surah,
    this.ayah, {
    this.count = 0,
    this.last = '',
    this.times = 0,
    List<String>? words,
  }) : words = words ?? [];
  final int surah;
  final int ayah;
  int count;
  String last;

  /// بكم جلسة غلط بيها (٢ وفوگ = غلط متكرر)
  int times;
  final List<String> words;

  String get key => '$surah:$ayah';

  /// غلط بيها بأكثر من جلسة
  bool get repeated => times >= 2;

  Map<String, dynamic> toJson() => {
    'n': count,
    'l': last,
    't': times,
    'w': words,
  };
  factory TarteelMistake.fromJson(String key, Map<String, dynamic> j) {
    final p = key.split(':');
    return TarteelMistake(
      int.tryParse(p.first) ?? 1,
      int.tryParse(p.last) ?? 1,
      count: (j['n'] as num?)?.toInt() ?? 0,
      last: j['l'] as String? ?? '',
      // السجلات القديمة ما بيها عدد الجلسات: نحسبها جلسة وحدة
      times: (j['t'] as num?)?.toInt() ?? 1,
      words: List<String>.from(j['w'] as List? ?? const []),
    );
  }
}

/// صفحة بخطة المراجعة: مرحلتها (كل ما تنقرى زين تكبر وتتباعد مراجعتها)
/// ويوم مراجعتها الجاية.
class TarteelPage {
  TarteelPage(this.page, {this.stage = 0, this.due = '', this.last = ''});
  final int page;
  int stage;
  String due;
  String last;

  Map<String, dynamic> toJson() => {'st': stage, 'd': due, 'l': last};
  factory TarteelPage.fromJson(int page, Map<String, dynamic> j) => TarteelPage(
    page,
    stage: (j['st'] as num?)?.toInt() ?? 0,
    due: j['d'] as String? ?? '',
    last: j['l'] as String? ?? '',
  );
}

/// سجل قسم «الترتيل»: كله محفوظ على الجهاز بس، ما يطلع لأي مكان.
///
/// - الأيام: للهدف اليومي والأيام المتتالية والإحصائيات.
/// - الأغلاط: كل آية غلط بيها، حتى يرجعلها بـ«راجع أغلاطي».
/// - الصفحات: خطة مراجعة متباعدة (بعد يوم، ٣، أسبوع، أسبوعين، شهر).
class TarteelLog {
  TarteelLog(this._prefs, this._changed) {
    _load();
  }

  final SharedPreferences _prefs;
  final void Function() _changed;

  /// بعد كم يوم تنعاد الصفحة حسب مرحلتها
  static const List<int> intervals = [1, 3, 7, 14, 30];

  /// الصفحة تنحسب «انحفظت» من المرحلة هاي وفوگ
  static const int memorizedStage = 2;

  final Map<String, TarteelDay> days = {};
  final Map<String, TarteelMistake> mistakes = {};
  final Map<int, TarteelPage> pages = {};

  /// كم صفحة باليوم (الهدف)
  int goalPages = 1;

  /// آخر صفحة سمّعها بقسم الترتيل (٠ = بعده ما بدا)
  int lastPage = 0;

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _parse(String k) {
    final p = k.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  /// بعد استرجاع نسخة احتياطية
  void reload() {
    days.clear();
    mistakes.clear();
    pages.clear();
    goalPages = 1;
    lastPage = 0;
    _load();
  }

  void _load() {
    goalPages = _prefs.getInt('tarteelGoal') ?? 1;
    lastPage = _prefs.getInt('tarteelLastPage') ?? 0;
    Map<String, dynamic> read(String k) {
      try {
        final raw = _prefs.getString(k);
        if (raw == null) return const {};
        final v = jsonDecode(raw);
        return v is Map<String, dynamic> ? v : const {};
      } catch (_) {
        return const {};
      }
    }

    for (final e in read('tarteelDays').entries) {
      if (e.value is Map<String, dynamic>) {
        days[e.key] = TarteelDay.fromJson(e.value as Map<String, dynamic>);
      }
    }
    for (final e in read('tarteelMistakes').entries) {
      if (e.value is Map<String, dynamic>) {
        mistakes[e.key] = TarteelMistake.fromJson(
          e.key,
          e.value as Map<String, dynamic>,
        );
      }
    }
    for (final e in read('tarteelPages').entries) {
      final p = int.tryParse(e.key);
      if (p != null && e.value is Map<String, dynamic>) {
        pages[p] = TarteelPage.fromJson(p, e.value as Map<String, dynamic>);
      }
    }
  }

  Future<void> _save() async {
    // نبقي سنة من الأيام و٥٠٠ آية غلط (الأحدث) حتى الملف يبقى صغير
    if (days.length > 400) {
      final keys = days.keys.toList()..sort();
      for (final k in keys.take(days.length - 400)) {
        days.remove(k);
      }
    }
    if (mistakes.length > 500) {
      final list = mistakes.values.toList()
        ..sort((a, b) => a.last.compareTo(b.last));
      for (final m in list.take(mistakes.length - 500)) {
        mistakes.remove(m.key);
      }
    }
    await _prefs.setString(
      'tarteelDays',
      jsonEncode({for (final e in days.entries) e.key: e.value.toJson()}),
    );
    await _prefs.setString(
      'tarteelMistakes',
      jsonEncode({for (final e in mistakes.entries) e.key: e.value.toJson()}),
    );
    await _prefs.setString(
      'tarteelPages',
      jsonEncode({for (final e in pages.entries) '${e.key}': e.value.toJson()}),
    );
    _changed();
  }

  TarteelDay dayOf(DateTime d) => days[dayKey(d)] ?? TarteelDay();

  /// جلسة تسميع (أو جزء منها). [mistakeWords]: الآية ← الكلمات اللي غلط بيها.
  Future<void> recordSession({
    required DateTime now,
    required int page,
    required int secs,
    required int words,
    required Map<(int, int), List<String>> mistakeWords,
    int extraMistakes = 0,
    int ayat = 0,
    bool pageDone = false,
  }) async {
    final k = dayKey(now);
    final d = days.putIfAbsent(k, TarteelDay.new);
    d.secs += secs.clamp(0, 6 * 3600);
    d.words += words.clamp(0, 100000);
    d.ayat += ayat.clamp(0, 1000);
    final count =
        mistakeWords.values.fold<int>(0, (n, w) => n + w.length) +
        extraMistakes;
    d.mistakes += count;
    for (final e in mistakeWords.entries) {
      final m = mistakes.putIfAbsent(
        '${e.key.$1}:${e.key.$2}',
        () => TarteelMistake(e.key.$1, e.key.$2),
      );
      m.count += e.value.isEmpty ? 1 : e.value.length;
      m.times++;
      m.last = k;
      for (final w in e.value) {
        if (!m.words.contains(w)) m.words.add(w);
      }
      if (m.words.length > 12) m.words.removeRange(0, m.words.length - 12);
    }
    if (pageDone) {
      d.pages++;
      if (count == 0) d.perfect++;
      _review(page, now, count);
    }
    if (page > 0) {
      lastPage = page;
      await _prefs.setInt('tarteelLastPage', page);
    }
    await _save();
  }

  /// خطة المراجعة: إذا الصفحة انقرت بغلطة وحدة أو بلا غلط تكبر مرحلتها،
  /// وإذا بيها أغلاط أكثر ترجع للأول وتنعاد باچر.
  void _review(int page, DateTime now, int mistakesOnPage) {
    final p = pages.putIfAbsent(page, () => TarteelPage(page));
    final today = DateTime(now.year, now.month, now.day);
    if (mistakesOnPage <= 1) {
      // نفس اليوم ما تكبر مرتين، حتى ما تنحفظ صفحة بجلسة وحدة
      if (p.last != dayKey(today) || p.stage == 0) {
        p.stage = (p.stage + 1).clamp(0, intervals.length);
      }
    } else {
      p.stage = 0;
    }
    final gap = intervals[(p.stage - 1).clamp(0, intervals.length - 1)];
    p.due = dayKey(today.add(Duration(days: p.stage == 0 ? 1 : gap)));
    p.last = dayKey(today);
  }

  /// الصفحات اللي وكت مراجعتها اليوم (أو فاتت)، الأقدم أول
  List<TarteelPage> dueOn(DateTime now) {
    final k = dayKey(now);
    final list = pages.values.where((p) => p.due.compareTo(k) <= 0).toList()
      ..sort((a, b) {
        final c = a.due.compareTo(b.due);
        return c != 0 ? c : a.page.compareTo(b.page);
      });
    return list;
  }

  /// كم صفحة انحفظت (مرحلتها [memorizedStage] وفوگ)
  int get memorizedPages =>
      pages.values.where((p) => p.stage >= memorizedStage).length;

  bool isMemorized(int page) => (pages[page]?.stage ?? 0) >= memorizedStage;

  /// كم يوم ورا بعض سمّع (لحد اليوم، أو لحد أمس إذا اليوم بعده)
  int streak(DateTime today) {
    var d = DateTime(today.year, today.month, today.day);
    bool active(DateTime x) {
      final v = days[dayKey(x)];
      return v != null && (v.words > 0 || v.pages > 0);
    }

    if (!active(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (active(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  /// أطول أيام متتالية
  int get bestStreak {
    final keys =
        days.entries
            .where((e) => e.value.words > 0 || e.value.pages > 0)
            .map((e) => _parse(e.key))
            .toList()
          ..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final d in keys) {
      run = prev != null && d.difference(prev).inDays == 1 ? run + 1 : 1;
      if (run > best) best = run;
      prev = d;
    }
    return best;
  }

  int get totalSecs => days.values.fold(0, (n, d) => n + d.secs);
  int get totalWords => days.values.fold(0, (n, d) => n + d.words);
  int get totalPagesDone => days.values.fold(0, (n, d) => n + d.pages);
  int get totalAyat => days.values.fold(0, (n, d) => n + d.ayat);
  int get perfectPages => days.values.fold(0, (n, d) => n + d.perfect);

  /// نسبة الحفظ من المصحف كله (٦٠٤ صفحة)، من ٠ إلى ١٠٠
  double get memorizedPercent => memorizedPages * 100 / 604;

  /// الأغلاط اللي تكررت بأكثر من جلسة، الأكثر أول
  List<TarteelMistake> get repeatedMistakes =>
      mistakeList.where((m) => m.repeated).toList();

  /// الأوسمة: كل وسام (مفتاحه، وصار لو بعد). تنحسب من السجل نفسه،
  /// فما ينحفظ شي زايد.
  List<(String, bool)> get badges {
    final best = bestStreak;
    final mem = memorizedPages;
    return [
      ('first', activeDays >= 1),
      ('perfect', perfectPages >= 1),
      ('streak3', best >= 3),
      ('streak7', best >= 7),
      ('streak30', best >= 30),
      ('pages10', totalPagesDone >= 10),
      ('pages100', totalPagesDone >= 100),
      ('juz', mem >= 20),
      ('hours10', totalSecs >= 10 * 3600),
    ];
  }

  int get activeDays =>
      days.values.where((d) => d.words > 0 || d.pages > 0).length;

  /// الآيات اللي غلط بيها، الأكثر غلط أول (وبالتساوي الأحدث أول)
  List<TarteelMistake> get mistakeList =>
      mistakes.values.toList()..sort((a, b) {
        final c = b.count.compareTo(a.count);
        return c != 0 ? c : b.last.compareTo(a.last);
      });

  /// مجموع الأغلاط لكل سورة (للسور اللي تحتاج مراجعة أكثر)
  Map<int, int> get mistakesBySurah {
    final out = <int, int>{};
    for (final m in mistakes.values) {
      out[m.surah] = (out[m.surah] ?? 0) + m.count;
    }
    return out;
  }

  Future<void> setGoal(int pagesPerDay) async {
    goalPages = pagesPerDay.clamp(1, 20);
    await _prefs.setInt('tarteelGoal', goalPages);
    _changed();
  }

  /// آية انصلحت: تنشال من قائمة الأغلاط
  Future<void> clearMistake(String key) async {
    mistakes.remove(key);
    await _save();
  }

  /// يمسح كل الأغلاط (بعد ضغطتين وتأكيد بالشاشة)
  Future<void> clearAllMistakes() async {
    mistakes.clear();
    await _save();
  }
}

/// تحدي اليوم بالترتيل: يتبدّل كل يوم، وكله من سجل اليوم نفسه
class TarteelChallenge {
  const TarteelChallenge(this.kind, this.target);

  /// ayat: آيات، time: دقايق، perfect: صفحة بلا غلط، pages: صفحات
  final String kind;
  final int target;

  static const List<TarteelChallenge> all = [
    TarteelChallenge('ayat', 10),
    TarteelChallenge('time', 10),
    TarteelChallenge('perfect', 1),
    TarteelChallenge('pages', 3),
  ];

  /// تحدي هذا اليوم (نفسه طول اليوم، ويتغيّر باليوم الجاي)
  static TarteelChallenge of(DateTime day) {
    final d = DateTime.utc(day.year, day.month, day.day);
    final n = d.difference(DateTime.utc(2026)).inDays;
    return all[n % all.length];
  }

  /// وين وصل اليوم
  int progress(TarteelDay d) => switch (kind) {
    'ayat' => d.ayat,
    'time' => d.secs ~/ 60,
    'perfect' => d.perfect,
    _ => d.pages,
  };

  bool done(TarteelDay d) => progress(d) >= target;
}
