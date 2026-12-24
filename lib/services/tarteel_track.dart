/// المتابعة المباشرة بالترتيل: بدل ما الموبايل «يكتب» كلام القارئ ونقارنه،
/// نعطي نموذج التجويد (HisnLabs Tajweed v2، Apache-2.0) حروف الآيات
/// المتوقعة، وكل ثلث ثانية نشوف لوين وصل القارئ بيها (محاذاة CTC).
/// الكلمة تطلع بعد ما يخلصها بنص ثانية تقريبًا.
///
/// منقول من تجربة track3.py (تقارير/تجربة_الترتيل_المباشر)، ومفحوص على
/// تسجيلات: غافر ٢٦، الانفطار ١-١٠، التوبة ٢، كلمة مقصوصة، آية غلط،
/// ضجة، تكرار بعد وقف، وكلام مخلوط.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'tajweed_check/hear.dart';

/// كلمة متوقعة: رقمها بصفحة التسميع (أو -١ للبسملة) وحروفها الصوتية
class TrackWord {
  const TrackWord(this.k, this.labels, {this.ayahStart = false});

  /// رقم الكلمة بجلسة التسميع (-١ = بسملة، ما تنعرض)
  final int k;

  /// أرقام الحروف الصوتية (١..٤٢، صفر = فراغ CTC)
  final List<int> labels;

  /// أول كلمة بآية (القارئ يگدر يبدي منها)
  final bool ayahStart;
}

/// اللي صار بخطوة وحدة
class TrackStep {
  const TrackStep(this.hits, {this.wrongAt, this.skipTo});

  /// كلمات تأكدت بالترتيب
  final List<TrackHit> hits;

  /// القارئ قرا غير الكلمة المتوقعة (رقمها بقائمة الكلمات): اطلب الإعادة
  final int? wrongAt;

  /// أول مرة: القارئ بدا من آية غير الأولى (رقم أول كلمة بالقائمة)
  final int? skipTo;

  static const empty = TrackStep([]);
}

class TrackHit {
  const TrackHit(this.index, this.score, {this.erred = false});

  /// رقم الكلمة بقائمة [LiveTracker.words]
  final int index;

  /// نسبة الحروف (بدون الحركات والمدود) اللي سمعها النموذج واضحة
  final double score;

  /// الكلمة ما انسمعت (سقطت) بس اللي بعدها صح: غلطة، ونكمّل
  final bool erred;
}

/// كلمات العرض (الإملائي) على كلمات المصحف العثماني: «يَا أَيُّهَا» بالعرض
/// كلمتين وبالمصحف كلمة وحدة «يَٰٓأَيُّهَا». يرجّع لكل كلمة مصحف أرقام كلمات
/// العرض اللي بيها.
List<List<int>> mushafGroups(List<String> shown) {
  String bare(String w) =>
      w.replaceAll(RegExp(r'[^\u0621-\u064A]'), '').replaceAll('أ', 'ا');
  final out = <List<int>>[];
  for (var i = 0; i < shown.length; i++) {
    final b = bare(shown[i]);
    if ((b == 'يا' || b == 'ويا' || b == 'ها') && i + 1 < shown.length) {
      out.add([i, i + 1]);
      i++;
    } else {
      out.add([i]);
    }
  }
  return out;
}

/// إذا العدد بعده مختلف (خمس آيات بالقرآن كله، مثل «لَّوۡمَا» و«مَالِيَ»):
/// نجمع أقصر كلمتين ورا بعض لحد ما يتساوى
List<List<int>> fitGroups(List<List<int>> g, List<String> shown, int want) {
  final out = [
    for (final x in g) [...x],
  ];
  int len(List<int> x) => x.fold(0, (a, i) => a + shown[i].length);
  while (out.length > want && out.length > 1) {
    var best = 0;
    for (var i = 1; i < out.length - 1; i++) {
      if (len(out[i]) + len(out[i + 1]) < len(out[best]) + len(out[best + 1])) {
        best = i;
      }
    }
    out[best] = [...out[best], ...out.removeAt(best + 1)];
  }
  return out;
}

/// أقل من هذا: الكلمة ما انقرت
const trackBad = 0.25;

/// أقل من هذا: «راجع هاي الكلمة» (ذهبية، مو غلط)
const trackReview = 0.6;

const _neg = -1e30;

/// محاذاة CTC (Viterbi): يبدي من أول وحدة من [entries] (مكان حرف) بأول
/// إطار، والنهاية حرة. [lp]: لوغاريتم الاحتمالات [frames × classes].
/// يرجّع (أفضل حالة بالنهاية، الحالة بكل إطار). الحالة 2i+1 = الحرف i.
(int, Int32List) ctcAlign(
  List<double> lp,
  int frames,
  int classes,
  List<int> labels,
  List<int> entries, {
  double penalty = -2.0,
}) {
  final l = labels.length, s = 2 * l + 1;
  final ext = Int32List(s);
  for (var i = 0; i < l; i++) {
    ext[2 * i + 1] = labels[i];
  }
  final allow2 = List<bool>.generate(
    s,
    (i) => i >= 2 && ext[i] != 0 && ext[i] != ext[i - 2],
  );
  var dp = Float64List(s)..fillRange(0, s, _neg);
  for (var j = 0; j < entries.length; j++) {
    final b = entries[j];
    final p = j == entries.length - 1
        ? 0.0
        : penalty * (entries.length - 1 - j);
    final v0 = lp[0] + p, v1 = lp[ext[2 * b + 1]] + p;
    if (v0 > dp[2 * b]) dp[2 * b] = v0;
    if (2 * b + 1 < s && v1 > dp[2 * b + 1]) dp[2 * b + 1] = v1;
  }
  final bp = Int8List(frames * s);
  var nx = Float64List(s);
  for (var t = 1; t < frames; t++) {
    final o = t * classes;
    for (var i = 0; i < s; i++) {
      var best = dp[i], k = 0;
      if (i >= 1 && dp[i - 1] > best) {
        best = dp[i - 1];
        k = 1;
      }
      if (allow2[i] && dp[i - 2] > best) {
        best = dp[i - 2];
        k = 2;
      }
      nx[i] = best + lp[o + ext[i]];
      bp[t * s + i] = k;
    }
    final tmp = dp;
    dp = nx;
    nx = tmp;
  }
  var end = 0;
  for (var i = 1; i < s; i++) {
    if (dp[i] > dp[end]) end = i;
  }
  final path = Int32List(frames);
  var st = end;
  for (var t = frames - 1; t >= 0; t--) {
    path[t] = st;
    st -= bp[t * s + st];
  }
  return (end, path);
}

/// يتابع القارئ وهو يقرأ. ضيف الصوت بـ[add] ونادِ [step] كل [hop].
class LiveTracker {
  LiveTracker(
    this.words, {
    required this.infer,
    this.classes = 43,
    this.look = 40,
    this.back = 3,
    this.maxWin = 8.0,
    this.pause = 0.6,
  });

  final List<TrackWord> words;

  /// النموذج: من الميل [80 × frames] للوغاريتم الاحتمالات (مسطّحة)
  final Future<List<double>> Function(Float32List mel, int frames) infer;
  final int classes;

  /// كم كلمة قدّام نتابع بكل خطوة
  final int look;

  /// بعد وقف، القارئ يگدر يعيد لحد هالعدد من الكلمات
  final int back;

  /// أطول نافذة صوت (ثانية) نرجع نسمعها بكل خطوة
  final double maxWin;

  /// سكوت بهالطول بعد كلمة تأكدت: نبدي نافذة جديدة
  final double pause;

  final List<double> _audio = [];

  /// كم كلمة تأكدت (أو تجاوزها إذا بدا من آية بعدها)
  int confirmed = 0;
  int _prev = 0, _w0 = 0, _t0 = 0, _skip = 0;
  bool _started = false;

  // الميل المحسوب للنافذة الحالية (إطار ← ٨٠ قيمة)
  final List<Float64List> _melCache = [];
  int _melT0 = -1;

  double get heardSeconds => _audio.length / sampleRate;

  /// صوت جديد: عيّنات بين -١ و١، ١٦ ألف بالثانية
  void add(Float32List pcm) => _audio.addAll(pcm);

  /// صوت PCM 16 بت من المايك
  void addPcm16(Uint8List bytes) {
    final n = bytes.length ~/ 2;
    final d = ByteData.sublistView(bytes);
    for (var i = 0; i < n; i++) {
      _audio.add(d.getInt16(i * 2, Endian.little) / 32768.0);
    }
  }

  /// يبدي من جديد بعد [n] كلمة (بعد رجوع أو مساعدة): الصوت القديم ما ينحسب
  void restartAt(int n) {
    confirmed = n;
    _prev = n;
    _w0 = math.max(0, n - back);
    _t0 = _audio.length ~/ 160 * 160;
    _started = n > 0;
    _melT0 = -1;
  }

  (Float32List, int) _mel(int end, bool flush) {
    final len = end - _t0;
    final total = leadSamples + len + (flush ? leadSamples : 0);
    final a = Float32List(total);
    for (var i = 0; i < len; i++) {
      a[leadSamples + i] = _audio[_t0 + i];
    }
    final frames = total ~/ 160;
    if (_melT0 != _t0 || flush) {
      _melCache.clear();
      _melT0 = _t0;
    }
    // الإطار t ثابت إذا ما يوصل لنهاية الصوت (padding بالانعكاس)
    final stable = math.max(0, (total - 200) ~/ 160);
    if (_melCache.length > stable) _melCache.length = stable;
    final out = <Float64List>[
      ..._melCache,
      for (var t = _melCache.length; t < frames; t++) logMelFrame(a, t),
    ];
    if (!flush) {
      _melCache
        ..clear()
        ..addAll(out.take(math.min(stable, frames)));
    }
    var use = frames ~/ 2 * 2;
    if (use > maxFrames) use = maxFrames;
    var mx = -double.infinity;
    for (var t = 0; t < use; t++) {
      for (final v in out[t]) {
        if (v > mx) mx = v;
      }
    }
    final floor = mx - 8.0;
    final mel = Float32List(nMels * use);
    for (var t = 0; t < use; t++) {
      final f = out[t];
      for (var m = 0; m < nMels; m++) {
        final v = f[m] < floor ? floor : f[m];
        mel[m * use + t] = (v + 4.0) / 4.0;
      }
    }
    return (mel, use);
  }

  /// خطوة: يسمع النافذة لحد هسه ويرجّع الكلمات اللي تأكدت.
  /// [flush] = القارئ وكّف (آخر كلمة تنحسب بدون ما ننتظر الخطوة الجاية).
  Future<TrackStep> step({bool flush = false}) async {
    final end = _audio.length;
    final n = words.length;
    if (confirmed >= n || end - _t0 < 1600) return TrackStep.empty;
    final fresh = !_started;
    final w0 = fresh ? 0 : _w0;
    final hi = fresh ? n : math.min(n, math.max(confirmed, w0) + look);
    final lab = <int>[], starts = <int>[], ends = <int>[];
    for (var w = w0; w < hi; w++) {
      starts.add(lab.length);
      lab.addAll(words[w].labels);
      ends.add(lab.length);
    }
    if (lab.isEmpty) return TrackStep.empty;
    final List<int> entries;
    var pen = -2.0;
    if (fresh) {
      entries = [
        for (var w = 0; w < n; w++)
          if (w == 0 || words[w].ayahStart) starts[w],
      ];
      pen = 0.0;
    } else {
      entries = [
        for (var w = w0; w <= math.min(confirmed, hi - 1); w++) starts[w - w0],
      ];
    }
    final (mel, use) = _mel(end, flush);
    if (use < 2) return TrackStep.empty;
    final lp = await infer(mel, use);
    final frames = lp.length ~/ classes;
    if (frames < 2) return TrackStep.empty;
    final stepSec =
        (leadSamples + end - _t0 + (flush ? leadSamples : 0)) /
        sampleRate /
        frames;
    final (best, path) = ctcAlign(
      lp,
      frames,
      classes,
      lab,
      entries,
      penalty: pen,
    );
    final consumed = best ~/ 2;
    final blank = best % 2 == 0;
    var c = confirmed;
    if (fresh) {
      final st0 = path[0] ~/ 2;
      var first = 0;
      for (var w = 0; w < n; w++) {
        if (starts[w] <= st0) first = w;
      }
      c = first;
      _skip = first;
    }
    for (var w = c; w < hi; w++) {
      final q = ends[w - w0];
      if (q < consumed || (q == consumed && blank)) {
        c = w + 1;
      } else {
        break;
      }
    }
    // الفريمات لكل حرف
    final fr = <int, List<int>>{};
    for (var t = 0; t < frames; t++) {
      final st = path[t];
      if (st.isOdd) (fr[st ~/ 2] ??= []).add(t);
    }
    double score(int w) {
      final b = starts[w - w0], e = ends[w - w0];
      var all = 0, good = 0;
      for (var i = b; i < e; i++) {
        if (lab[i] > 28) continue; // الحركات والمدود ما تنحسب
        all++;
        var mx = 0.0;
        for (final t in fr[i] ?? const <int>[]) {
          final v = math.exp(lp[t * classes + lab[i]]);
          if (v > mx) mx = v;
        }
        if (mx >= 0.2) good++;
      }
      return all == 0 ? 1.0 : good / all;
    }

    final newc = flush ? c : math.min(c, _prev);
    _prev = c;
    var acc = confirmed;
    var w = confirmed == 0 ? _skip : confirmed;
    final hits = <TrackHit>[];
    int? wrong;
    final sc = <int, double>{for (var i = w; i < newc; i++) i: score(i)};
    while (w < newc) {
      final s = sc[w]!;
      if (s >= trackBad) {
        hits.add(TrackHit(w, s));
        acc = w + 1;
        w++;
        continue;
      }
      if (w + 2 < newc && sc[w + 1]! >= trackBad && sc[w + 2]! >= trackBad) {
        hits.add(TrackHit(w, s, erred: true));
        acc = w + 1;
        w++;
        continue;
      }
      if (w + 1 < newc && sc[w + 1]! < trackBad) {
        wrong = w;
        _t0 = end ~/ 160 * 160;
        _w0 = math.max(0, acc - back);
        _prev = acc;
        _melT0 = -1;
      }
      break;
    }
    int? skipTo;
    if (hits.isNotEmpty && !_started) {
      _started = true;
      if (_skip > 0) skipTo = _skip;
    }
    confirmed = acc;
    if (!flush && wrong == null) {
      // نافذة جديدة بعد وقف (والقارئ خلّص كل اللي قراه)، أو إذا طالت
      final nb = (pause / stepSec).floor();
      var silent = frames >= nb && nb > 0;
      for (var t = frames - nb; silent && t < frames; t++) {
        if (math.exp(lp[t * classes]) <= 0.9) silent = false;
      }
      final startedNext =
          consumed >
          (confirmed - w0 - 1 >= 0 && confirmed - w0 - 1 < ends.length
              ? ends[confirmed - w0 - 1]
              : 0);
      final win = (end - _t0) / sampleRate;
      if (_started && c == acc && !startedNext && silent && win > 1.0) {
        _t0 = math.max(_t0, (end - (0.45 * sampleRate).round()) ~/ 160 * 160);
        _w0 = math.max(0, acc - back);
        _prev = acc;
      } else if (win > maxWin) {
        _t0 = (end - ((maxWin - 2) * sampleRate).round()) ~/ 160 * 160;
        _w0 = math.max(0, acc - back);
        _prev = acc;
      }
    }
    return TrackStep(hits, wrongAt: wrong, skipTo: skipTo);
  }
}
