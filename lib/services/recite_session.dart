import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'player_service.dart';
import 'recite_matcher.dart';
import 'recite_voice.dart';

/// قطعة من الصفحة تنقرى ورا بعض: كلمات سورة وحدة من الصفحة.
/// إذا القطعة تبدي من أول السورة (غير الفاتحة والتوبة) نقبل البسملة قبلها.
class ReciteChunk {
  const ReciteChunk({
    required this.words,
    required this.ayahOf,
    this.allowBasmala = false,
    this.surah = 0,
  });
  final int surah;
  final List<String> words;
  final List<int> ayahOf;
  final bool allowBasmala;
}

/// التسميع بالصوت على صفحة المصحف نفسها.
/// الصفحة تختفي، وكل كلمة يقرأها صح تطلع بمكانها. الكلمة الغلط ما تطلع،
/// ومكانها ينعلّم حتى يعيدها.
///
/// المنطق (المطابقة والتقدم) بدالة [hear] حتى ينفحص بدون ميكروفون،
/// والاستماع الحقيقي بـ [start] و[pause].
/// كم جلسة سماع فاضية ورا بعض (كل وحدة حوالي ٤ ثواني سكوت) قبل ما نوقف
/// المايك وحده: حوالي نص دقيقة، حتى ما يبقى شغال على الفاضي.
const int kIdleSessionsBeforePause = 8;

class ReciteSession extends ChangeNotifier {
  ReciteSession(this.chunks, {this.voice})
    : total = chunks.fold(0, (n, c) => n + c.words.length) {
    debugLast = this;
  }

  /// مصدر صوت بديل عن خدمة الموبايل (نموذج ترتيل بدون نت). null = خدمة
  /// الموبايل (Google). إذا ما اشتغل نرجع لخدمة الموبايل وحدها.
  /// الجلسة ما تفضّيه: صاحبه يفضّيه.
  ReciteVoice? voice;

  /// صحيح لما التسميع دا يشتغل بنموذج ترتيل على الجهاز
  bool get offline => voice != null;

  /// آخر جلسة انفتحت (للفحص وصور المعاينة بس)
  @visibleForTesting
  static ReciteSession? debugLast;

  final List<ReciteChunk> chunks;
  final int total;

  /// كم كلمة طلعت (طابقت) من أول الصفحة
  int pos = 0;

  /// البسملة اللي انقرت لكل قطعة (عدد كلماتها)
  final Map<int, int> basmala = {};

  /// مكان كلمة لازم تنعاد (null = ماكو)
  int? wrongAt;

  /// شنو سمع الموبايل بمكان الغلط (حتى يعرف شنو قرأ)
  String? heardWrong;

  /// بدون صوت: يتابع بنفسه ويكشف كلمة كلمة بدكّة (ما تنحسب غلط)
  bool silent = false;

  /// كم مرة طلب إعادة أو مساعدة
  int mistakes = 0;

  /// الكلمات اللي طلعت بالمساعدة (تنعرض بلون ثاني)
  final Set<int> helped = {};

  /// الكلمات اللي غلط بيها قبل ما يقراها صح (تبقى حمرة بالصفحة)،
  /// وشنو سمع الموبايل بمكانها (إذا يعرف)
  final Map<int, String?> erred = {};

  /// كلمات قراها بس الموبايل ما تأكد منها (صوت واطي أو غنّة طويلة):
  /// تطلع بلون ذهبي «راجع هاي الكلمة»، مو غلط ولا تنحسب بالأغلاط
  final Set<int> review = {};

  /// يعلّم كلمة «راجع» (من محرّك المتابعة لما ثقته بالكلمة واطية)
  void markReview(int k) {
    if (k < 0 || k >= total || erred.containsKey(k)) return;
    if (review.add(k)) notifyListeners();
  }

  /// كل غلطة صارت بالجلسة: (السورة، الآية) ← كلمات المصحف اللي غلط بيها.
  /// يبقى حتى لو رجع وعاد، حتى ينحفظ بسجل الأغلاط.
  final Map<(int, int), List<String>> mistakeLog = {};

  /// آخر كلام سمعه الموبايل (يطلع بسطر صغير يمّ العداد)
  String heard = '';

  /// وين بدا يقرا بالصفحة (null = بعده ما بدا). يكدر يبدي من أول أي آية،
  /// واللي قبلها يطلع مثل ما هو.
  int? startedAt;

  /// كم كلمة قراها هو بهاي الجلسة (من وين بدا)
  int get recitedWords => startedAt == null ? 0 : pos - startedAt!;

  /// كم آية كمّلها من وين بدا
  int get ayatCompleted {
    if (startedAt == null || total == 0) return 0;
    var n = 0;
    for (var k = startedAt!; k < pos; k++) {
      final last = k == total - 1 || ayahAt(k + 1) != ayahAt(k);
      if (last && ayahStart(k) >= startedAt!) n++;
    }
    return n;
  }

  /// أول كلمة بكل آية بالصفحة
  late final List<int> _ayahStarts = [
    for (var k = 0; k < total; k++)
      if (k == 0 || ayahAt(k - 1) != ayahAt(k)) k,
  ];

  /// يدوّر وين بدا يقرا: أول آية بعد [pos] تطابق ٣ كلمات وفوگ مما سمع.
  int? _locate(String text) {
    if (reciteTokens(text).length < 3) return null;
    int? best;
    var bestGain = 2;
    for (final st in _ayahStarts) {
      if (st <= pos) continue;
      final step = matchRecitation(
        _all,
        text,
        start: st,
        allowBasmala: _points.contains(st),
        basmalaPoints: _points,
      );
      final gain = step.matched - st;
      if (gain > bestGain) {
        best = st;
        bestGain = gain;
      }
    }
    return best;
  }

  /// وقت التسميع الفعلي (بس وهو يسمع)
  final Stopwatch _watch = Stopwatch();
  Duration get elapsed => _watch.elapsed;

  /// كلمة المصحف رقم [k] بالصفحة
  String wordAt(int k) => _all[k.clamp(0, _all.length - 1)];

  /// (السورة، الآية) للكلمة رقم [k]
  (int, int) refAt(int k) {
    final (ci, a) = ayahAt(k);
    return (chunks[ci].surah, a);
  }

  void _logMistake(int k) {
    if (total == 0) return;
    final ref = refAt(k);
    final list = mistakeLog.putIfAbsent(ref, () => []);
    final w = wordAt(k);
    if (!list.contains(w)) list.add(w);
  }

  /// الكلمة [k] من الآية اللي يقراها هسه؟ (تنعرض خضرة مثل المصحف المعلّم)
  bool isCurrentAyah(int k) =>
      pos > 0 && k < pos && !done && ayahAt(k) == ayahAt(pos - 1);

  /// أول كلمة بالآية اللي بيها الكلمة [p]
  int ayahStart(int p) {
    if (total == 0) return 0;
    var q = p.clamp(0, total - 1);
    final a = ayahAt(q);
    while (q > 0 && ayahAt(q - 1) == a) {
      q--;
    }
    return q;
  }

  /// يرجع آية: لأول الآية اللي بيها، وإذا هو بأولها فللآية اللي قبلها.
  /// [toStart] = يرجع لأول الصفحة. الكلمات بعد مكان الرجوع تختفي من جديد.
  void back({bool toStart = false}) {
    if (total == 0) return;
    var to = 0;
    if (!toStart) {
      final cur = pos >= total ? total - 1 : pos;
      to = ayahStart(cur);
      if (to == pos && to > 0) to = ayahStart(to - 1);
    }
    pos = to;
    if (toStart || (startedAt != null && to < startedAt!)) {
      startedAt = toStart ? null : to;
    }
    helped.removeWhere((k) => k >= to);
    erred.removeWhere((k, _) => k >= to);
    review.removeWhere((k) => k >= to);
    wrongAt = null;
    heardWrong = null;
    _sessionStart = pos;
    _sessionBasmala = _basmalaAt(pos);
    voice?.skipHeard();
    msg = 'tarteel_back_done';
    msgWarn = false;
    notifyListeners();
    // خدمة الموبايل ترجّع كل الكلام من أول جلستها: نبدي جلسة جديدة من هنا
    if (voice == null && _sttReady && _wantListen) {
      _heard = true;
      unawaited(_stt!.stop());
    }
  }

  /// رسالة للمستخدم (مفتاح نص) وهل هي تنبيه
  String? msg;
  bool msgWarn = false;

  bool listening = false;
  bool get done => pos >= total;

  // بداية جلسة الاستماع الحالية، لأن الموبايل يرجع كل الكلام من أولها
  int _sessionStart = 0;
  int _sessionBasmala = 0;

  /// (رقم القطعة، أول كلمة بيها بالترتيب الكلي)
  (int, int) _chunkAt(int p) {
    var first = 0;
    for (var i = 0; i < chunks.length; i++) {
      final n = chunks[i].words.length;
      if (p < first + n || i == chunks.length - 1) return (i, first);
      first += n;
    }
    return (0, 0);
  }

  /// رقم الآية والقطعة للكلمة رقم [p]
  (int, int) ayahAt(int p) {
    final (ci, first) = _chunkAt(p.clamp(0, total == 0 ? 0 : total - 1));
    final c = chunks[ci];
    if (c.ayahOf.isEmpty) return (ci, 0);
    return (ci, c.ayahOf[(p - first).clamp(0, c.ayahOf.length - 1)]);
  }

  /// كل كلمات الصفحة ورا بعض
  late final List<String> _all = [for (final c in chunks) ...c.words];

  /// أماكن بداية السور اللي نقبل قبلها البسملة
  late final Set<int> _points = () {
    final out = <int>{};
    var first = 0;
    for (final c in chunks) {
      if (c.allowBasmala) out.add(first);
      first += c.words.length;
    }
    return out;
  }();

  /// أول كلمة بالقطعة رقم [ci]
  int chunkFirst(int ci) {
    var first = 0;
    for (var i = 0; i < ci; i++) {
      first += chunks[i].words.length;
    }
    return first;
  }

  /// البسملة اللي انقرت قبل الكلمة [p] (إذا هي بداية سورة)
  int _basmalaAt(int p) {
    final (ci, first) = _chunkAt(p);
    return first == p ? (basmala[ci] ?? 0) : 0;
  }

  /// كلام جديد سمعه الموبايل (من بداية الجلسة). [isFinal] = الجملة خلصت.
  void hear(String text, {bool isFinal = false}) {
    if (done) return;
    var changed = false;
    final t = text.trim();
    if (t.isNotEmpty && t != heard) {
      heard = t;
      changed = true;
    }
    var step = matchRecitation(
      _all,
      text,
      start: _sessionStart,
      basmalaDone: _sessionBasmala,
      allowBasmala: _points.contains(0),
      basmalaPoints: _points,
    );
    // بعده ما بدا وما طابق من مكانه: يمكن بدا من آية ثانية بالصفحة
    if (startedAt == null && step.matched <= pos) {
      final at = _locate(text);
      if (at != null) {
        pos = at;
        _sessionStart = at;
        _sessionBasmala = 0;
        changed = true;
        step = matchRecitation(
          _all,
          text,
          start: at,
          allowBasmala: _points.contains(at),
          basmalaPoints: _points,
        );
      }
    }
    _apply(step, isFinal, changed, text);
  }

  void _apply(ReciteStep step, bool isFinal, bool changedBefore, String text) {
    var changed = changedBefore;
    if (step.basmala > 0 && _points.contains(step.matched)) {
      final ci = _chunkAt(step.matched).$1;
      if (step.basmala > (basmala[ci] ?? 0)) {
        basmala[ci] = step.basmala;
        changed = true;
      }
    }
    if (step.matched > pos) {
      final before = ayahAt(pos);
      startedAt ??= pos;
      pos = step.matched;
      wrongAt = null;
      heardWrong = null;
      msg = 'hifz_listening';
      msgWarn = false;
      changed = true;
      if (done || ayahAt(pos) != before) _haptic(HapticFeedback.lightImpact);
    }
    // الكلمة الغلط ما تطلع. نطلب الإعادة بس لما الجملة تخلص، لأن
    // الموبايل يصحح الكلام وهو بعده يسمع.
    // قبل ما يبدي: الغلط ينحسب بس إذا قرا ٣ كلمات وما لگيناها بالصفحة
    final counts = startedAt != null || reciteTokens(text).length >= 3;
    if (isFinal && step.wrong > 0 && !done && counts) {
      mistakes++;
      wrongAt = pos;
      heardWrong = step.wrongWord;
      erred[pos] = step.wrongWord;
      _logMistake(pos);
      msg = 'hifz_repeat';
      msgWarn = true;
      changed = true;
      _haptic(HapticFeedback.mediumImpact);
    }
    if (isFinal) {
      _sessionStart = pos;
      _sessionBasmala = _basmalaAt(pos);
    }
    if (done) {
      msg = 'recite_page_done';
      msgWarn = false;
      _stopListening();
    }
    if (changed || done) notifyListeners();
  }

  /// المتابعة المباشرة: الكلمات من [first] لـ[last] (كلمة مصحف وحدة، يمكن
  /// كلمتين بالعرض مثل «يَا أَيُّهَا») قراها. [missed] = سقطت بس اللي بعدها
  /// صح (غلطة ونكمّل)، [review] = انقرت بس الموبايل ما تأكد منها.
  void acceptTracked(
    int first,
    int last, {
    bool missed = false,
    bool review = false,
  }) {
    if (done || last < pos) return;
    if (startedAt == null && first > pos) {
      // بدا من آية بعدها بالصفحة
      pos = first;
      _sessionStart = first;
      _sessionBasmala = 0;
    }
    if (missed) {
      mistakes++;
      for (var k = math.max(first, pos); k <= last; k++) {
        erred[k] = null;
      }
      _logMistake(math.max(first, pos));
      _haptic(HapticFeedback.mediumImpact);
    } else if (review) {
      for (var k = math.max(first, pos); k <= last; k++) {
        this.review.add(k);
      }
    }
    _apply(ReciteStep(last + 1, 0, 0), true, true, '');
  }

  /// المتابعة المباشرة: قرا غير المتوقع بمكانه هسه. نطلب الإعادة (وتنحسب
  /// غلطة مرة وحدة بنفس المكان)
  void trackedWrong() {
    if (done) return;
    if (wrongAt != pos) {
      mistakes++;
      erred[pos] = null;
      _logMistake(pos);
      _haptic(HapticFeedback.mediumImpact);
    }
    wrongAt = pos;
    heardWrong = null;
    msg = 'hifz_repeat';
    msgWarn = true;
    notifyListeners();
  }

  /// بدون صوت: تكشف الكلمات بنفسك (ما تنحسب غلط). يرجع للصوت بدكّة ثانية.
  Future<void> setSilent(bool v) async {
    silent = v;
    if (v) {
      _wantListen = false;
      if (voice != null) await voice!.stop();
      if (_sttReady) await _stt!.stop();
      listening = false;
      _say('recite_silent_hint');
    } else {
      await start();
    }
  }

  /// بدون صوت: تكشف [n] كلمات (أو لآخر الآية إذا [toAyahEnd])
  void reveal({bool toAyahEnd = false}) {
    if (done) return;
    startedAt ??= pos;
    if (toAyahEnd) {
      final a = ayahAt(pos);
      while (!done && ayahAt(pos) == a) {
        pos++;
      }
    } else {
      pos++;
    }
    wrongAt = null;
    heardWrong = null;
    _sessionStart = pos;
    _sessionBasmala = _basmalaAt(pos);
    voice?.skipHeard();
    msg = done ? 'recite_page_done' : 'recite_silent_hint';
    msgWarn = false;
    notifyListeners();
  }

  /// كم مرة كشف كلمة أو آية (عدد لوحده، مو غلط). الكلمة المكشوفة تنضاف
  /// لقائمة المراجعة بس ما تنحسب بـ«أغلاطي» (أحمد ٢٤ ك١)
  int helps = 0;

  /// مساعدة: تطلع الكلمة الجاية (تنحسب مساعدة)
  void help() {
    if (done) return;
    startedAt ??= pos;
    helped.add(pos);
    helps++;
    _logMistake(pos);
    pos++;
    wrongAt = null;
    heardWrong = null;
    msg = done ? 'recite_page_done' : null;
    msgWarn = false;
    _sessionStart = pos;
    _sessionBasmala = _basmalaAt(pos);
    voice?.skipHeard();
    if (done) _stopListening();
    notifyListeners();
    if (voice == null &&
        !done &&
        _wantListen &&
        _stt != null &&
        !_stt!.isListening) {
      Future.delayed(const Duration(milliseconds: 300), _listen);
    }
  }

  /// مساعدة: تكشف باقي الآية مرة وحدة (تنحسب مساعدة وحدة)
  void helpAyah() {
    if (done) return;
    startedAt ??= pos;
    final a = ayahAt(pos);
    helps++;
    while (!done && ayahAt(pos) == a) {
      helped.add(pos);
      _logMistake(pos);
      pos++;
    }
    wrongAt = null;
    heardWrong = null;
    msg = done ? 'recite_page_done' : null;
    msgWarn = false;
    _sessionStart = pos;
    _sessionBasmala = _basmalaAt(pos);
    voice?.skipHeard();
    if (done) _stopListening();
    notifyListeners();
    if (voice == null &&
        !done &&
        _wantListen &&
        _stt != null &&
        !_stt!.isListening) {
      Future.delayed(const Duration(milliseconds: 300), _listen);
    }
  }

  void _haptic(Future<void> Function() f) {
    f().catchError((_) {});
  }

  // ---------- الاستماع ----------
  SpeechToText? _stt;
  bool _sttReady = false;
  String? _localeId;
  bool _wantListen = false;
  int _idleSessions = 0;
  bool _heard = false;
  bool _disposed = false;
  bool _fellBack = false;

  void _say(String key, {bool warn = false}) {
    msg = key;
    msgWarn = warn;
    if (!_disposed) notifyListeners();
  }

  /// كم ننتظر نموذج ترتيل يفهم أول كلمة قبل ما نبدّل لخدمة الموبايل
  @visibleForTesting
  static Duration voiceSilentAfter = const Duration(seconds: 10);

  /// ينادى لما نبدّل لخدمة الموبايل لأن النموذج ما فهم شي، حتى الشاشة
  /// تكمل الصفحات الجاية بخدمة الموبايل.
  void Function()? onVoiceSilent;

  /// غلط إذا النموذج فهم كلام قبل بهذي الشاشة: ما نراقبه بعد
  bool watchVoice = true;

  /// النموذج فهم كلام بهذي الجلسة
  bool get voiceHeard => _voiceGotText;

  Timer? _voiceWatch;
  bool _voiceGotText = false;
  bool _silentSwitch = false;

  Future<void> _voiceSilent() async {
    final v = voice;
    if (_disposed || v == null || _voiceGotText || !_wantListen || done) {
      return;
    }
    voice = null;
    listening = false;
    _silentSwitch = true;
    await v.stop().catchError((_) {});
    if (_disposed) return;
    onVoiceSilent?.call();
    await start();
  }

  /// هل الشخص يريد السماع يكمل؟ يبقى صح لما تخلص الصفحة، حتى الصفحة
  /// الجاية تكمل تسمع وحدها. يصير غلط بس لما يوقف هو أو يسكت طويلاً.
  bool keepOn = false;

  Future<void> start() async {
    if (done) return;
    keepOn = true;
    silent = false;
    if (voice != null) {
      // التلاوة لازم توقف قبل السماع (حتى المايك ما يسمعها)
      await PlayerService.stop()
          .timeout(const Duration(seconds: 1))
          .catchError((_) {});
      _wantListen = true;
      _sessionStart = pos;
      _sessionBasmala = _basmalaAt(pos);
      final err = await voice!.start((text, isFinal) {
        if (_disposed) return;
        if (text.trim().isNotEmpty) {
          _voiceGotText = true;
          _voiceWatch?.cancel();
        }
        hear(text, isFinal: isFinal);
      });
      if (_disposed) return;
      if (err == null) {
        listening = true;
        _watch.start();
        _say('hifz_listening');
        // إذا مرّت فترة وما انفهمت ولا كلمة، نبدّل وحدنا لخدمة الموبايل
        _voiceWatch?.cancel();
        if (watchVoice && !_voiceGotText) {
          _voiceWatch = Timer(voiceSilentAfter, _voiceSilent);
        }
        return;
      }
      if (err != 'tarteel_failed') {
        _wantListen = false;
        _say(err, warn: true);
        return;
      }
      // النموذج ما اشتغل بهذا الموبايل: نكمّل بخدمة الموبايل
      voice = null;
      _fellBack = true;
    }
    _stt ??= SpeechToText();
    if (!_sttReady) {
      try {
        _sttReady = await _stt!.initialize(
          onStatus: _onStatus,
          onError: _onError,
        );
      } catch (_) {
        _sttReady = false;
      }
      if (_disposed) return;
      if (!_sttReady) {
        // رفض إذن الميكروفون يطلع هنا هم: نقول له شلون يوافق
        var perm = true;
        try {
          perm = await _stt!.hasPermission;
        } catch (_) {}
        if (_disposed) return;
        _say(perm ? 'hifz_voice_none' : 'hifz_voice_perm', warn: true);
        return;
      }
      try {
        final locales = await _stt!.locales();
        String? pick(bool Function(String) f) {
          for (final l in locales) {
            if (f(l.localeId.toLowerCase())) return l.localeId;
          }
          return null;
        }

        _localeId =
            pick((id) => id == 'ar_sa' || id == 'ar-sa') ??
            pick((id) => id == 'ar_iq' || id == 'ar-iq') ??
            pick((id) => id.startsWith('ar')) ??
            (locales.isEmpty ? 'ar-SA' : null);
      } catch (_) {
        _localeId = 'ar-SA';
      }
      if (_localeId == null) {
        _say('hifz_voice_no_ar', warn: true);
        return;
      }
    }
    await PlayerService.stop();
    _wantListen = true;
    _idleSessions = 0;
    _watch.start();
    // إذا ترتيل ما اشتغل نخبره إنّا كمّلنا بخدمة الموبايل
    _say(
      _silentSwitch
          ? 'tarteel_fallback_silent'
          : (_fellBack ? 'tarteel_fallback' : 'hifz_listening'),
      warn: _silentSwitch,
    );
    _fellBack = false;
    _silentSwitch = false;
    await _listen();
  }

  Future<void> pause() async {
    keepOn = false;
    _wantListen = false;
    _restart?.cancel();
    _voiceWatch?.cancel();
    _watch.stop();
    if (voice != null) await voice!.stop();
    if (_sttReady) await _stt!.stop();
    listening = false;
    _say('hifz_paused');
  }

  void _stopListening() {
    _wantListen = false;
    _restart?.cancel();
    _voiceWatch?.cancel();
    _watch.stop();
    listening = false;
    if (voice != null) unawaited(voice!.stop());
    if (_sttReady) unawaited(_stt!.stop());
  }

  /// السماع يرجع يشتغل وحده بعد كل سكتة أو خطأ بسيط، حتى ما يحتاج يضغط
  /// على المايك كل مرة. إذا الخدمة بعدها مشغولة نعيد المحاولة بعد شوية.
  Timer? _restart;
  int _restartTries = 0;

  void _scheduleRestart([int ms = 300]) {
    if (_disposed || !_wantListen || done) return;
    _restart?.cancel();
    _restart = Timer(Duration(milliseconds: ms), () async {
      if (_disposed || !_wantListen || done) return;
      if (_stt!.isListening) {
        if (++_restartTries <= 10) _scheduleRestart(400);
        return;
      }
      _restartTries = 0;
      await _listen();
    });
  }

  Future<void> _listen() async {
    if (_disposed || !_wantListen || done || _stt!.isListening) return;
    _sessionStart = pos;
    _sessionBasmala = _basmalaAt(pos);
    _heard = false;
    // الميكروفون واحد للتطبيق كله: نرجّع السماع لهاي الشاشة
    _stt!.statusListener = _onStatus;
    _stt!.errorListener = _onError;
    try {
      await _stt!.listen(
        onResult: _onResult,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          localeId: _localeId,
          listenFor: const Duration(minutes: 1),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      _wantListen = false;
      _say('hifz_voice_none', warn: true);
    }
  }

  void _onResult(SpeechRecognitionResult r) {
    if (_disposed) return;
    if (r.recognizedWords.trim().isNotEmpty) _heard = true;
    hear(r.recognizedWords, isFinal: r.finalResult);
  }

  void _onStatus(String status) {
    if (_disposed) return;
    if (status == SpeechToText.listeningStatus) {
      listening = true;
      notifyListeners();
    } else if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      listening = false;
      notifyListeners();
      // بعض الموبايلات ترسل «notListening» بس بدون «done»: نرجّع السماع
      // بالحالتين، والجدولة وحدة فما يصير سماعين سوه
      if (status == SpeechToText.doneStatus) {
        // سكت حوالي نص دقيقة ورا بعض: نوقف حتى ما يبقى الميكروفون شغال
        _idleSessions = _heard ? 0 : _idleSessions + 1;
        _heard = false;
        if (_idleSessions >= kIdleSessionsBeforePause) {
          keepOn = false;
          _wantListen = false;
          _restart?.cancel();
          _watch.stop();
          _say('hifz_paused');
          return;
        }
      }
      _scheduleRestart();
    }
  }

  void _onError(SpeechRecognitionError e) {
    if (_disposed) return;
    final m = e.errorMsg;
    if (m.contains('permission')) {
      _wantListen = false;
      _say('hifz_voice_perm', warn: true);
    } else if (m.contains('network') || m.contains('server')) {
      _wantListen = false;
      _say('hifz_voice_net', warn: true);
    } else if (m.contains('language')) {
      _wantListen = false;
      _say('hifz_voice_no_ar', warn: true);
    } else {
      // سكتة، ما فهم كلمة، أو الخدمة مشغولة: نكمّل نسمع وحدنا
      _scheduleRestart(500);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _wantListen = false;
    _restart?.cancel();
    _voiceWatch?.cancel();
    _watch.stop();
    // مصدر الصوت يبقى لصاحبه (شاشة المصحف) حتى ينعاد استعماله بالصفحة الجاية
    if (voice != null) unawaited(voice!.stop());
    if (_sttReady) unawaited(_stt!.cancel());
    super.dispose();
  }
}
