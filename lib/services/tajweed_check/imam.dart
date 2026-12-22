/// «المعلّم»: يقارن اللي سمعه نموذج التجويد باللي لازم ينقرأ، ويطلع
/// ملاحظات لكل كلمة مثل ما يصحّح المعلّم: الحركات، الحروف، المدود، الغنة،
/// القلقلة، الإخفاء والإقلاب والإدغام، والكلمة اللي ما انقرأت.
///
/// منقول حرفيًا من محرّك قواعد نموذج Tajweed v2 من HisnLabs (imam.py،
/// رخصة Apache-2.0) حتى يطلع نفس النتائج على الموبايل بدون نت. النص
/// الصوتي المتوقّع لكل آية محسوب مسبقًا من نفس المحرّك (ملف البيانات).
library;

import 'lev.dart';

const _long = {'ا', 'ۥ', 'ۦ'};
const _onset = 3;
const _harakat = {'َ', 'ُ', 'ِ'};
const timeSix = 8.3, timeFive = 7.0;

/// أنواع المد المسموح بيها (حفص) واسمها
const maddRules = <String, (Set<int>, String, String, String)>{
  'NormalMaddRule': ({2}, 'المد الطبيعي', 'natural madd', 'madd naturel'),
  'MonfaselMaddRule': (
    {2, 4, 5},
    'المد المنفصل',
    'separated madd (munfasil)',
    'madd munfasil',
  ),
  'MottaselMaddRule': (
    {4, 5, 6},
    'المد المتصل',
    'joined madd (muttasil)',
    'madd muttasil',
  ),
  'MottaselMaddPauseRule': (
    {4, 5, 6},
    'المد المتصل وقفا',
    'joined madd at a stop',
    'madd muttasil à l’arrêt',
  ),
  'LazemMaddRule': ({6}, 'المد اللازم', 'necessary madd (lazim)', 'madd lazim'),
  'AaredMaddRule': (
    {2, 4, 6},
    'المد العارض للسكون',
    'madd before a stop (ʿarid)',
    'madd ʿarid (à l’arrêt)',
  ),
  'LeenMaddRule': ({2, 4, 6}, 'مد اللين', 'soft madd (lin)', 'madd lin'),
  'BadalMadd': ({2}, 'مد البدل', 'madd after a hamza (badal)', 'madd badal'),
  'LeenHamzaMadd': (
    {4, 6},
    'مد اللين المهموز',
    'soft madd before a hamza (lin)',
    'madd lin devant une hamza',
  ),
};

/// شي واحد يسمعه المعلّم، بين [s,e) من النص الصوتي المتوقّع
class TUnit {
  const TUnit(
    this.s,
    this.e,
    this.kind,
    this.word, {
    this.golden = 0,
    this.allowed = const {},
    this.rule = '',
    this.char = '',
  });
  final int s, e;
  final String kind;
  final int word;
  final int golden;
  final Set<int> allowed;
  final String rule;
  final String char;

  TUnit shift(int o, int w) => TUnit(
    s + o,
    e + o,
    kind,
    word + w,
    golden: golden,
    allowed: allowed,
    rule: rule,
    char: char,
  );
}

/// قطعة: نص صوتي، حدود كلماته، وقواعده
class TPiece {
  const TPiece(this.phonemes, this.spans, this.units);
  final String phonemes;
  final List<(int, int)> spans;
  final List<TUnit> units;

  static TPiece fromJson(List j, List<String> kinds, List<String> rules) {
    final spans = [
      for (final s in j[1] as List) ((s as List)[0] as int, s[1] as int),
    ];
    final units = <TUnit>[];
    for (final u in j[2] as List) {
      final l = u as List;
      final rule = rules[l[5] as int];
      units.add(
        TUnit(
          l[0] as int,
          l[1] as int,
          kinds[l[2] as int],
          l[3] as int,
          golden: l[4] as int,
          allowed: rule.isEmpty ? const {} : maddRules[rule]!.$1,
          rule: rule,
          char: l[6] as String,
        ),
      );
    }
    return TPiece(j[0] as String, spans, units);
  }

  /// كلمات k0..k1-1 بس
  TPiece cut(int k0, int k1) {
    final n = spans.length;
    int start(int k) => k < n ? spans[k].$1 : phonemes.length;
    final s = start(k0), e = k1 < n ? start(k1) : phonemes.length;
    return TPiece(
      phonemes.substring(s, e),
      [for (var k = k0; k < k1; k++) (spans[k].$1 - s, spans[k].$2 - s)],
      [
        for (final u in units)
          if (s <= u.s && u.s < e) u.shift(-s, -k0),
      ],
    );
  }
}

/// بيانات آية: النص الكامل، وكل كلمة بأول النَّفَس (S) وآخره (P) ولوحدها (O)
class TajweedAyah {
  TajweedAyah(this.full, this.start, this.pause, this.alone, this.wordMap);
  final TPiece full;
  final List<TPiece?> start, pause;
  final List<TPiece> alone;

  /// كلمات النص الصوتي على كلمات المصحف (null: نفسها)
  final List<int>? wordMap;

  int get words => full.spans.length;

  static TajweedAyah fromJson(List j, List<String> kinds, List<String> rules) {
    TPiece? p(Object? x) => x is List ? TPiece.fromJson(x, kinds, rules) : null;
    return TajweedAyah(
      TPiece.fromJson(j[0] as List, kinds, rules),
      [for (final x in j[1] as List) p(x)],
      [for (final x in j[2] as List) p(x)],
      [for (final x in j[3] as List) p(x)!],
      j[4] is List ? [for (final x in j[4] as List) x as int] : null,
    );
  }

  /// المتوقّع لنَفَس من كلمة a لحد قبل b (وقف على آخره)
  TPiece breath(int a, int b) {
    if (a == 0 && b == words) return full;
    if (b - a == 1) return alone[a];
    final parts = <TPiece>[
      start[a]!,
      if (b - a > 2) full.cut(a + 1, b - 1),
      pause[b - 1]!,
    ];
    return _concat(parts);
  }
}

TPiece _concat(List<TPiece> parts) {
  final ph = StringBuffer();
  final spans = <(int, int)>[];
  final units = <TUnit>[];
  var o = 0, w0 = 0;
  for (final p in parts) {
    ph.write(p.phonemes);
    spans.addAll([for (final s in p.spans) (s.$1 + o, s.$2 + o)]);
    units.addAll([for (final u in p.units) u.shift(o, w0)]);
    o += p.phonemes.length;
    w0 += p.spans.length;
  }
  return TPiece(ph.toString(), spans, units);
}

/// المتوقّع للقراءة كلها مثل ما انقرأت (بوقفاتها وإعاداتها)
class TRef {
  TRef(this.piece, this.index, this.stops, this.restarts, this.ends);
  final TPiece piece;
  String get phonemes => piece.phonemes;
  List<(int, int)> get spans => piece.spans;
  List<TUnit> get units => piece.units;

  /// رقم كل كلمة بالآية (كلمة تنعاد بعد وقف تطلع مرتين)
  final List<int> index;
  final List<int> stops, restarts, ends;
  int get length => index.length;
}

/// ملاحظة على كلمة
class TNote {
  const TNote(this.rule, this.severity, this.pos, this.msg);
  final String rule;

  /// jali: غلط واضح (حرف، حركة، كلمة). khafi: تجويد (مد، غنة...)
  final String severity;
  final int? pos;
  final Map<String, String> msg;
}

class TWord {
  const TWord(this.index, this.stop, this.notes, this.madd);
  final int index;
  final bool stop;
  final List<TNote> notes;

  /// كل مد غير الطبيعي مثل ما انسمع: (القاعدة، عدد الحركات)
  final List<(String, int)> madd;
  bool get ok => notes.isEmpty;
}

String _sl(String s, int a, int b) {
  if (a < 0) a = 0;
  if (b > s.length) b = s.length;
  if (a >= b) return '';
  return s.substring(a, b);
}

/// تقريب البايثون (النص للزوجي)
int pyRound(double x) {
  final f = x.floorToDouble();
  final d = x - f;
  if (d > 0.5) return f.toInt() + 1;
  if (d < 0.5) return f.toInt();
  return f.toInt().isEven ? f.toInt() : f.toInt() + 1;
}

int _cmpPhr(List<(int, int)> x, List<(int, int)> y) {
  for (var k = 0; k < x.length && k < y.length; k++) {
    if (x[k].$1 != y[k].$1) return x[k].$1.compareTo(y[k].$1);
    if (x[k].$2 != y[k].$2) return x[k].$2.compareTo(y[k].$2);
  }
  return x.length.compareTo(y.length);
}

/// وين وقف القارئ ومنين رجع: يقسّم الآية لأنفاس إذا هالشي يقرّب المتوقّع
/// للّي انسمع بوضوح.
TRef recited(TajweedAyah ayah, String heard, {int back = 4, int margin = 3}) {
  heard = heard.replaceAll(' ', '');
  final n = ayah.words;
  final cache = <int, TPiece>{};
  TPiece ref(int a, int b) => cache[a * 10000 + b] ??= ayah.breath(a, b);
  int cost(List<(int, int)> phr) =>
      levDistance(phr.map((x) => ref(x.$1, x.$2).phonemes).join(), heard);
  var phr = <(int, int)>[(0, n)];
  var best = cost(phr);
  while (true) {
    int? c;
    List<(int, int)>? pick;
    for (var i = 0; i < phr.length; i++) {
      final (a, b) = phr[i];
      for (var k = a + 1; k < b; k++) {
        for (var j = k - back > a + 1 ? k - back : a + 1; j <= k; j++) {
          final cand = [
            ...phr.sublist(0, i),
            (a, k),
            (j, b),
            ...phr.sublist(i + 1),
          ];
          final x = cost(cand);
          if (c == null || x < c || (x == c && _cmpPhr(cand, pick!) < 0)) {
            c = x;
            pick = cand;
          }
        }
      }
    }
    if (c == null) break;
    if (c > best - margin) break;
    best = c;
    phr = pick!;
  }
  final parts = [for (final (a, b) in phr) ref(a, b)];
  final index = <int>[], ends = <int>[];
  var k = 0;
  for (var p = 0; p < phr.length; p++) {
    final cnt = parts[p].spans.length;
    index.addAll([for (var x = 0; x < cnt; x++) phr[p].$1 + x]);
    k += cnt;
    ends.add(k - 1);
  }
  return TRef(
    _concat(parts),
    index,
    [for (final e in ends.sublist(0, ends.length - 1)) index[e]],
    [for (final (a, _) in phr) a],
    ends,
  );
}

List<int> _boundaries(String ref, String heard) {
  final b = List<int>.filled(ref.length + 1, 0);
  for (final o in levOpcodes(ref, heard)) {
    for (var k = o.i1; k <= o.i2; k++) {
      b[k] =
          o.j1 +
          (o.i2 > o.i1
              ? pyRound((k - o.i1) * (o.j2 - o.j1) / (o.i2 - o.i1))
              : 0);
    }
  }
  b[ref.length] = heard.length;
  return b;
}

(int, int, int) _run(String heard, int a, int b, String c) {
  int? k;
  for (var x = a; x < b && x < heard.length; x++) {
    if (heard[x] == c) {
      k = x;
      break;
    }
  }
  if (k == null) return (0, a, a);
  var s = k, e = k;
  while (s > 0 && heard[s - 1] == c) {
    s--;
  }
  while (e < heard.length && heard[e] == c) {
    e++;
  }
  return (e - s, s, e);
}

double _dur(String heard, List<double> times, int s, int e) {
  final a = s > 0 && _harakat.contains(heard[s - 1]) ? times[s - 1] : times[s];
  final d = times[e < times.length - 1 ? e : times.length - 1] - a;
  return d > 0 ? d : 0.0;
}

double? _tempo(
  TRef ref,
  String heard,
  List<int> b,
  List<double>? times,
  List<double>? tempo,
) {
  if (times == null || times.isEmpty || times.length != heard.length + 1) {
    return null;
  }
  final ends = ref.ends.isEmpty ? {ref.length - 1} : ref.ends.toSet();
  final nat = <double>[];
  for (final u in ref.units) {
    if (u.kind == 'madd' &&
        u.rule == 'NormalMaddRule' &&
        !ends.contains(u.word)) {
      final (n, s, e) = _run(
        heard,
        b[u.s] - 1 > 0 ? b[u.s] - 1 : 0,
        b[u.e] + 1 < heard.length ? b[u.e] + 1 : heard.length,
        u.char,
      );
      if (n >= 1 && n <= 3) nat.add(_dur(heard, times, s, e));
    }
  }
  nat.retainWhere((d) => 0.08 < d && d < 2.0);
  if (tempo != null) {
    tempo.addAll(nat);
    if (tempo.length > 40) tempo.removeRange(0, tempo.length - 40);
  }
  final src = nat.length >= 2
      ? nat
      : tempo != null && tempo.length >= 3
      ? tempo
      : <double>[];
  if (src.isEmpty) return null;
  final srt = [...src]..sort();
  return srt[srt.length ~/ 2] / 2;
}

const _wordsAr = {
  2: 'حركتان',
  3: 'ثلاث حركات',
  4: 'أربع حركات',
  5: 'خمس حركات',
  6: 'ست حركات',
};

String counts(int n, String lang) {
  if (lang == 'ar') return n == 0 ? 'بلا مد' : (_wordsAr[n] ?? '$n حركات');
  return '$n ${lang == 'fr' ? 'temps' : 'counts'}';
}

const _t = <String, Map<String, String>>{
  'madd_short': {
    'ar': '{name}: {heard} بدل {want}',
    'en': '{name} too short: {heard} instead of {want}',
    'fr': '{name} trop court : {heard} au lieu de {want}',
  },
  'madd_long': {
    'ar': '{name}: {heard} بدل {want}',
    'en': '{name} too long: {heard} instead of {want}',
    'fr': '{name} trop long : {heard} au lieu de {want}',
  },
  'madd_missing': {
    'ar': '{name}: المد محذوف',
    'en': '{name} dropped: the vowel must be lengthened',
    'fr': '{name} oublié : la voyelle doit être allongée',
  },
  'madd_added': {
    'ar': 'مد زائد في غير موضعه',
    'en': 'a vowel lengthened where there is no madd',
    'fr': 'une voyelle allongée là où il n’y a pas de madd',
  },
  'madd_uneven': {
    'ar': '{name}: سوِّ بين المدود ({lens})',
    'en': '{name}: keep the same length every time ({lens})',
    'fr': '{name} : garde la même longueur à chaque fois ({lens})',
  },
  'ghunnah_short': {
    'ar': 'الغنة ناقصة: أطِل الغنة حركتين',
    'en': 'ghunnah too short: hold the nasal sound for 2 counts',
    'fr': 'ghunna trop courte : tiens le son nasal 2 temps',
  },
  'ikhfa_izhar': {
    'ar': 'إخفاء: أظهرتَ النون، والصواب إخفاؤها مع الغنة',
    'en': 'ikhfaʾ: the nun was pronounced clearly; hide it with ghunnah',
    'fr':
        'ikhfaʾ : le noun a été prononcé clairement ; il faut le cacher avec la ghunna',
  },
  'ikhfa_short': {
    'ar': 'إخفاء: الغنة قصيرة',
    'en': 'ikhfaʾ: the ghunnah is too short',
    'fr': 'ikhfaʾ : la ghunna est trop courte',
  },
  'iqlab_missed': {
    'ar': 'إقلاب: تُقلب النون ميمًا مخفاة مع الغنة',
    'en': 'iqlab: the nun becomes a hidden mim with ghunnah before ب',
    'fr': 'iqlab : le noun devient un mim caché avec ghunna devant ب',
  },
  'idgham_missed': {
    'ar': 'إدغام: أظهرتَ النون، والصواب إدغامها في {letter}',
    'en': 'idgham: the nun was pronounced; merge it into {letter}',
    'fr': 'idgham : le noun a été prononcé ; il faut le fondre dans {letter}',
  },
  'idgham_ghunnah_short': {
    'ar': 'إدغام بغنة: الغنة ناقصة',
    'en': 'idgham with ghunnah: the ghunnah is missing',
    'fr': 'idgham avec ghunna : la ghunna manque',
  },
  'shadda_missing': {
    'ar': 'الشدة على {letter} غير ظاهرة',
    'en': 'the shadda on {letter} was not pronounced',
    'fr': 'la chadda sur {letter} n’a pas été prononcée',
  },
  'qalqalah_missing': {
    'ar': 'القلقلة غير ظاهرة على {letter}',
    'en': 'qalqalah missing on {letter}: let it bounce',
    'fr': 'qalqala absente sur {letter} : fais-la rebondir',
  },
  'letter': {
    'ar': 'نطقتَ {heard} بدل {want}',
    'en': 'pronounced {heard} instead of {want}',
    'fr': '{heard} prononcé au lieu de {want}',
  },
  'vowel': {
    'ar': 'الحركة: {heard} بدل {want}',
    'en': 'wrong vowel: {heard} instead of {want}',
    'fr': 'mauvaise voyelle : {heard} au lieu de {want}',
  },
  'dropped': {
    'ar': 'سقط حرف: {want}',
    'en': 'a sound was dropped: {want}',
    'fr': 'un son a été omis : {want}',
  },
  'added': {
    'ar': 'زيادة: {heard}',
    'en': 'an extra sound: {heard}',
    'fr': 'un son en trop : {heard}',
  },
  'word_missing': {
    'ar': 'لم تُقرأ هذه الكلمة',
    'en': 'this word was not heard',
    'fr': 'ce mot n’a pas été entendu',
  },
};

const _vowelName = {
  'َ': ['فتحة', 'a (fatha)', 'a (fatha)'],
  'ُ': ['ضمة', 'u (damma)', 'ou (damma)'],
  'ِ': ['كسرة', 'i (kasra)', 'i (kasra)'],
};
const _langIdx = {'ar': 0, 'en': 1, 'fr': 2};

String _fmt(String kind, String lang, Map<String, String> k) {
  var s = _t[kind]![lang]!;
  k.forEach((a, v) => s = s.replaceAll('{$a}', v));
  return s;
}

String maddName(String rule, String lang) {
  final m = maddRules[rule]!;
  return lang == 'ar'
      ? m.$2
      : lang == 'fr'
      ? m.$4
      : m.$3;
}

String _stripLen(String s) {
  final out = StringBuffer();
  String? last;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == last) continue;
    last = c;
    if (!_long.contains(c) && !'ںڇ۾'.contains(c)) out.write(c);
  }
  return out.toString();
}

Set<String> _chars(String s) => {for (var i = 0; i < s.length; i++) s[i]};

int _count(String s, String c) {
  var n = 0;
  for (var i = 0; i < s.length; i++) {
    if (s[i] == c) n++;
  }
  return n;
}

/// الملاحظات لكل كلمة. heardProbs: ثقة النموذج بكل صوت؛ الملاحظة على صوت
/// مو متأكد منه (أقل من minProb) ما تنقال، والغلط الواضح يحتاج minProbJali.
List<TWord> listen(
  TRef ref,
  String heard, {
  List<String> langs = const ['ar', 'en', 'fr'],
  List<double>? heardProbs,
  double minProb = 0.7,
  double? minProbJali,
  List<double>? heardTimes,
  List<double>? tempo,
}) {
  heard = heard.replaceAll(' ', '');
  final ph = ref.phonemes;
  final b = _boundaries(ph, heard);
  final notes = List.generate(ref.length, (_) => <TNote>[]);
  final covered = List<bool>.filled(ph.length, false);
  int? pos;
  var span = (0, 0);

  bool unsure(int hs, int he, [double? thr]) {
    final p = heardProbs;
    if (p == null || p.isEmpty) return false;
    final a = hs - 1 > 0 ? hs - 1 : 0;
    final z = he + 1 < p.length ? he + 1 : p.length;
    if (a >= z) return false;
    var mn = p[a];
    for (var i = a + 1; i < z; i++) {
      if (p[i] < mn) mn = p[i];
    }
    return mn < (thr ?? minProb);
  }

  final jaliThr = minProbJali ?? minProb;

  Map<String, String> msgs(
    String kind,
    Map<String, String> Function(String l) k,
  ) => {for (final l in langs) l: _fmt(kind, l, k(l))};

  void add(
    int w,
    String rule,
    String sev,
    String kind, [
    Map<String, String> Function(String l)? k,
  ]) {
    if (unsure(span.$1, span.$2)) return;
    notes[w].add(TNote(rule, sev, pos, msgs(kind, k ?? (_) => const {})));
  }

  bool moreNun(TUnit u, int hs, int he) =>
      _count(_sl(heard, hs - 2, he), 'ن') > _count(_sl(ph, u.s - 2, u.e), 'ن');

  final maddSeen = <String, List<(int, int)>>{};
  final maddHeard = List.generate(ref.length, (_) => <(String, int)>[]);
  final unit = _tempo(ref, heard, b, heardTimes, tempo);
  final hl = heard.length;
  for (final u in ref.units) {
    for (var x = u.s; x < u.e; x++) {
      covered[x] = true;
    }
    final hs = b[u.s], he = b[u.e];
    pos = u.s;
    span = (hs, he);
    final lo = hs - 1 > 0 ? hs - 1 : 0, hi = he + 1 < hl ? he + 1 : hl;
    switch (u.kind) {
      case 'madd':
        var (n, rs, re) = _run(heard, lo, hi, u.char);
        if (u.rule.startsWith('Leen') && n > 0) n++;
        final sym = n;
        final allowed = u.allowed;
        var shown = n == 0 ? 0 : (n <= 3 ? 2 : (n <= 5 ? 4 : 6));
        if (unit != null && (n == 4 || n == 5)) {
          final tc = _dur(heard, heardTimes!, rs, re) / unit;
          n = tc >= timeSix ? 6 : (tc >= timeFive ? 5 : 4);
          shown = tc >= timeSix ? 6 : 4;
        }
        final sorted = allowed.toList()..sort();
        var near = sorted.first;
        for (final a in sorted) {
          if ((a - n).abs() < (near - n).abs()) near = a;
        }
        (maddSeen[u.rule] ??= []).add((u.word, sym));
        if (shown != 0 && u.rule != 'NormalMaddRule') {
          maddHeard[u.word].add((u.rule, shown));
        }
        if (n == 0 && !u.rule.startsWith('Leen')) {
          add(
            u.word,
            u.rule,
            'jali',
            'madd_missing',
            (l) => {'name': maddName(u.rule, l)},
          );
        } else if ((n - near).abs() > 1 && !unsure(hs, he)) {
          final long = n > near;
          final want = allowed.contains(u.golden) ? u.golden : near;
          final nn = n;
          notes[u.word].add(
            TNote(
              u.rule,
              'khafi',
              u.s,
              msgs(
                long ? 'madd_long' : 'madd_short',
                (l) => {
                  'name': maddName(u.rule, l),
                  'heard': counts(nn, l),
                  'want': counts(want, l),
                },
              ),
            ),
          );
        }
      case 'qalqalah':
        if (!_sl(heard, lo, he + 1).contains('ڇ')) {
          final letter = u.s > 0 ? ph[u.s - 1] : '';
          add(
            u.word,
            'qalqalah',
            'khafi',
            'qalqalah_missing',
            (_) => {'letter': letter},
          );
        }
      case 'ikhfa':
        final (n, _, _) = _run(heard, hs, he > hs + 1 ? he : hs + 1, 'ں');
        if (n == 0 && _sl(heard, hs, he + 1).contains('ن')) {
          add(u.word, 'ikhfa', 'khafi', 'ikhfa_izhar');
        } else if (n > 0 && n < u.golden - 1) {
          add(u.word, 'ikhfa', 'khafi', 'ikhfa_short');
        }
      case 'iqlab':
        if (!_sl(heard, lo, he + 1).contains('۾')) {
          add(u.word, 'iqlab', 'khafi', 'iqlab_missed');
        }
      case 'ghunnah' || 'idgham_ghunnah':
        final (n, _, _) = _run(heard, lo, hi, u.char);
        if (u.kind == 'idgham_ghunnah' && u.char != 'ن' && moreNun(u, hs, he)) {
          add(
            u.word,
            'idgham',
            'khafi',
            'idgham_missed',
            (_) => {'letter': u.char},
          );
        } else if (n < u.golden) {
          add(
            u.word,
            u.kind,
            'khafi',
            u.kind == 'ghunnah' ? 'ghunnah_short' : 'idgham_ghunnah_short',
          );
        }
      case 'shadda' || 'idgham':
        final (n, _, _) = _run(heard, lo, hi, u.char);
        if (u.kind == 'idgham' && moreNun(u, hs, he)) {
          add(
            u.word,
            'idgham',
            'khafi',
            'idgham_missed',
            (_) => {'letter': u.char},
          );
        } else if (n == 1) {
          add(
            u.word,
            'shadda',
            'jali',
            'shadda_missing',
            (_) => {'letter': u.char},
          );
        }
    }
  }

  // اللي ما فسّرته القواعد: حرف ثاني، حركة ثانية، صوت ساقط أو زايد
  const okExtra = {'ا', 'ۥ', 'ۦ', 'ڇ', 'ں', '۾', 'ن', 'م'};
  for (final o in levOpcodes(ph, heard)) {
    if (o.tag == 'equal') continue;
    final exp = ph.substring(o.i1, o.i2), got = heard.substring(o.j1, o.j2);
    if (o.i2 > o.i1 && covered.sublist(o.i1, o.i2).every((x) => x)) {
      final allowedSet = {..._chars(exp), ...okExtra};
      if (got.isEmpty || _chars(got).every(allowedSet.contains)) continue;
    }
    if (o.tag == 'insert' &&
        ref.units.any(
          (u) =>
              u.kind == 'madd' &&
              u.s <= o.i1 &&
              o.i1 <= u.e &&
              _chars(got).every((c) => c == u.char),
        )) {
      continue;
    }
    var w = ref.length - 1;
    for (var k = 0; k < ref.spans.length; k++) {
      if (ref.spans[k].$1 <= o.i1 && o.i1 < ref.spans[k].$2) {
        w = k;
        break;
      }
    }
    pos = o.i1;
    span = (o.j1, o.j2);
    if (o.i1 < _onset) continue;
    final eCore = _stripLen(exp), gCore = _stripLen(got);
    if (eCore == gCore) continue;
    if (unsure(o.j1, o.j2, jaliThr)) continue;
    if (o.tag == 'replace' &&
        eCore.length == 1 &&
        gCore.length == 1 &&
        _harakat.contains(eCore) &&
        _harakat.contains(gCore)) {
      notes[w].add(
        TNote(
          'vowel',
          'jali',
          o.i1,
          msgs(
            'vowel',
            (l) => {
              'want': _vowelName[eCore]![_langIdx[l]!],
              'heard': _vowelName[gCore]![_langIdx[l]!],
            },
          ),
        ),
      );
    } else if (o.tag == 'replace') {
      add(w, 'letter', 'jali', 'letter', (_) => {'want': exp, 'heard': got});
    } else if (o.tag == 'delete') {
      final c = _chars(exp);
      if (exp.length == 1 &&
          c.every((x) => _long.contains(x) || _harakat.contains(x))) {
        continue;
      }
      add(w, 'dropped', 'jali', 'dropped', (_) => {'want': exp});
    } else if (o.tag == 'insert') {
      if (o.i1 == 0 || o.i1 == ph.length) continue;
      if (_chars(got).every(_long.contains)) {
        if (got.length >= 2) add(w, 'madd_added', 'khafi', 'madd_added');
        continue;
      }
      if (got.length == 1 && _harakat.contains(got)) continue;
      add(w, 'added', 'jali', 'added', (_) => {'heard': got});
    }
  }

  // كلمة أصواتها كلها (تقريبًا) ناقصة: ما انقرأت
  for (var k = 0; k < ref.spans.length; k++) {
    final (a, z) = ref.spans[k];
    if (z > a && b[z] - b[a] <= (z - a) ~/ 4) {
      notes[k]
        ..clear()
        ..add(TNote('word', 'jali', a, msgs('word_missing', (_) => const {})));
    }
  }

  // نفس نوع المد يبقى بنفس الطول بكل القراءة
  for (final e in maddSeen.entries) {
    const evenRules = {
      'MonfaselMaddRule',
      'MottaselMaddRule',
      'AaredMaddRule',
      'BadalMadd',
    };
    final seen = e.value;
    if (!evenRules.contains(e.key) || seen.length < 2) continue;
    final lens = [
      for (final s in seen)
        if (s.$2 != 0) s.$2,
    ];
    if (lens.isEmpty) continue;
    final mx = lens.reduce((a, b) => a > b ? a : b),
        mn = lens.reduce((a, b) => a < b ? a : b);
    if (mx - mn < 2) continue;
    final avg = pyRound(lens.reduce((a, b) => a + b) / lens.length);
    var w = seen.first;
    for (final s in seen) {
      if ((s.$2 - avg).abs() > (w.$2 - avg).abs()) w = s;
    }
    notes[w.$1].add(
      TNote(
        '${e.key}:uneven',
        'khafi',
        null,
        msgs(
          'madd_uneven',
          (l) => {'name': maddName(e.key, l), 'lens': lens.join(' / ')},
        ),
      ),
    );
  }

  final stops = ref.ends.isEmpty
      ? <int>{}
      : ref.ends.sublist(0, ref.ends.length - 1).toSet();
  return [
    for (var k = 0; k < ref.length; k++)
      TWord(ref.index[k], stops.contains(k), notes[k], maddHeard[k]),
  ];
}
