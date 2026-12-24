/// الترتيل بالمتابعة المباشرة: المايك ← [LiveTracker] ← صفحة التسميع.
/// كل شي على الموبايل بدون نت، والصوت ما يطلع من الجهاز.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'recite_session.dart';
import 'recite_voice.dart';
import 'tajweed_check/imam.dart';
import 'tajweed_check/tajweed_checker.dart';
import 'tarteel_track.dart';
import 'voice_tape.dart';

class TrackVoice implements ReciteVoice {
  TrackVoice() {
    debugLast = this;
  }

  /// للفحص: آخر وحدة انعملت
  @visibleForTesting
  static TrackVoice? debugLast;

  /// للفحص: الخطوات تنادى باليد ([debugStep]) بدل المؤقت
  @visibleForTesting
  static bool debugManual = false;

  /// للفحص: صوت جديد ثم خطوة
  @visibleForTesting
  Future<void> debugStep(Uint8List pcm) async {
    tape?.add(pcm);
    _tracker?.addPcm16(pcm);
    await _tick();
  }

  /// الجلسة اللي نتابع كلماتها (القارئ يربطها لكل صفحة)
  ReciteSession? session;

  /// «اسمع تلاوتك»: نفس الصوت ينحفظ بالملف (على الجهاز بس)
  VoiceTape? tape;

  /// للفحص: بدل النموذج، وبدل المايك
  @visibleForTesting
  static Future<List<double>> Function(Float32List mel, int frames)? debugInfer;
  @visibleForTesting
  static Stream<Uint8List> Function()? debugPcm;

  /// للفحص: بدل بيانات النطق
  @visibleForTesting
  static Future<TajweedAyah?> Function(int surah, int ayah)? debugAyah;

  static const hop = Duration(milliseconds: 320);

  AudioRecorder? _rec;
  StreamSubscription<Uint8List>? _sub;
  Timer? _timer;
  LiveTracker? _tracker;
  bool _listening = false, _busy = false, _rebuild = false;

  /// لكل كلمة متابعة: أول وآخر كلمة عرض بالجلسة
  final List<(int, int)> _shown = [];

  @override
  bool get listening => _listening;

  Future<TajweedAyah?> _ayah(int s, int a) =>
      (debugAyah ?? TajweedChecker.ayahData)(s, a);

  static List<int> _labels(String ph) => [
    for (final ch in ph.split('')) TajweedChecker.phonemes.indexOf(ch) + 1,
  ];

  /// كلمات المتابعة من مكان القارئ لآخر الصفحة. null إذا البيانات ناقصة.
  Future<List<TrackWord>?> _words(ReciteSession r) async {
    final out = <TrackWord>[];
    _shown.clear();
    var base = 0;
    for (var ci = 0; ci < r.chunks.length; ci++) {
      final c = r.chunks[ci];
      final first = base;
      base += c.words.length;
      if (base <= r.pos) continue;
      // البسملة قبل أول السورة: كلمات بدون مكان بالصفحة (تنقرى أو لا)
      if (c.allowBasmala && first >= r.pos) {
        final b = await _ayah(1, 1);
        if (b != null) {
          final ph = b.full.phonemes;
          for (var w = 0; w < b.full.spans.length; w++) {
            final (x, y) = b.full.spans[w];
            out.add(
              TrackWord(-1, _labels(ph.substring(x, y)), ayahStart: w == 0),
            );
            _shown.add((-1, -1));
          }
        }
      }
      var i = 0;
      while (i < c.words.length) {
        final ayah = c.ayahOf[i];
        var j = i;
        while (j < c.words.length && c.ayahOf[j] == ayah) {
          j++;
        }
        if (first + j > r.pos) {
          final d = await _ayah(c.surah, ayah);
          if (d == null) return null;
          final shown = c.words.sublist(i, j);
          // كلمات المصحف من بيانات النطق (wordMap يجمع كلمتين صوتيتين)
          final map = d.wordMap;
          final n = map == null ? d.full.spans.length : map.last + 1;
          final groups = fitGroups(mushafGroups(shown), shown, n);
          final lab = List.generate(n, (_) => <int>[]);
          final ph = d.full.phonemes;
          for (var w = 0; w < d.full.spans.length; w++) {
            final (x, y) = d.full.spans[w];
            final m = map == null ? w : map[w];
            if (m < n) lab[m].addAll(_labels(ph.substring(x, y)));
          }
          // إذا بيانات النطق أكثر (ما يصير بحفص): الزايد ينضم للأخيرة
          for (var g = 0; g < n; g++) {
            final gi = g < groups.length ? g : groups.length - 1;
            final a = first + i + groups[gi].first;
            final b = first + i + groups[gi].last;
            if (b < r.pos) continue;
            if (g >= groups.length) {
              out.last.labels.addAll(lab[g]);
              continue;
            }
            out.add(TrackWord(b, lab[g], ayahStart: g == 0));
            _shown.add((a, b));
          }
        }
        i = j;
      }
    }
    if (out.any((w) => w.labels.contains(0))) return null;
    return out;
  }

  Future<bool> _build() async {
    final r = session;
    if (r == null) return false;
    final words = await _words(r);
    if (words == null || words.isEmpty) return false;
    // تبدي من الصوت اللي جاي من هسه
    _tracker = LiveTracker(words, infer: debugInfer ?? TajweedChecker.inferMel);
    return true;
  }

  @override
  Future<String?> start(void Function(String, bool) onText) async {
    if (_listening) return null;
    if (!await _build()) return 'tarteel_failed';
    try {
      final Stream<Uint8List> pcm;
      final d = debugPcm;
      if (debugManual) {
        _listening = true;
        return null;
      } else if (d != null) {
        pcm = d();
      } else {
        _rec ??= AudioRecorder();
        if (!await _rec!.hasPermission()) return 'hifz_voice_perm';
        pcm = await _rec!.startStream(
          const RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: 16000,
            numChannels: 1,
          ),
        );
      }
      _sub = pcm.listen((b) {
        tape?.add(b);
        _tracker?.addPcm16(b);
      });
      _listening = true;
      _timer = Timer.periodic(hop, (_) => unawaited(_tick()));
      return null;
    } catch (e) {
      debugPrint('track start: $e');
      await _stopMic();
      return 'tarteel_failed';
    }
  }

  Future<void> _tick({bool flush = false}) async {
    if (_busy || (!_listening && !flush)) return;
    _busy = true;
    try {
      if (_rebuild) {
        _rebuild = false;
        await _build();
      }
      final t = _tracker, r = session;
      if (t == null || r == null || r.done) return;
      final step = await t.step(flush: flush);
      for (final h in step.hits) {
        final (a, b) = _shown[h.index];
        if (a < 0) continue; // بسملة
        r.acceptTracked(
          a,
          b,
          missed: h.erred,
          review: !h.erred && h.score < trackReview,
        );
      }
      if (step.wrongAt != null) r.trackedWrong();
    } catch (e) {
      debugPrint('track step: $e');
    } finally {
      _busy = false;
    }
  }

  Future<void> _stopMic() async {
    _listening = false;
    _timer?.cancel();
    _timer = null;
    await _sub?.cancel();
    _sub = null;
    try {
      if (_rec != null && await _rec!.isRecording()) await _rec!.stop();
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    if (!_listening) return;
    await _stopMic();
    // الكلمة الأخيرة قبل الوقف تنحسب
    while (_busy) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await _tick(flush: true);
    _tracker = null;
  }

  /// رجع أو انكشفت كلمة: نتابع من مكانه الجديد، والصوت القديم ما ينحسب
  @override
  void skipHeard() => _rebuild = true;

  @override
  Future<void> dispose() async {
    await stop();
    try {
      await _rec?.dispose();
    } catch (_) {}
    _rec = null;
  }
}
