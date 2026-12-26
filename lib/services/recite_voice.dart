import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:record/record.dart';

import 'tarteel_asr/fbank.dart';
import 'voice_tape.dart';

/// مصدر صوت للتسميع غير خدمة الموبايل (مثل نموذج ترتيل بدون نت).
/// يرجّع الكلام اللي سمعه كنص، و[isFinal] لما الجملة تخلص.
abstract class ReciteVoice {
  /// يبدي يسمع. يرجّع null إذا اشتغل، أو مفتاح رسالة الخطأ.
  Future<String?> start(void Function(String text, bool isFinal) onText);

  /// يوقف السماع (الملف يبقى بالذاكرة حتى يرجع بسرعة)
  Future<void> stop();

  /// اللي انسمع لحد هسه ما يرجع ينحسب (بعد مساعدة أو كشف كلمة)
  void skipHeard();

  bool get listening;

  /// يوقف ويفضّي الذاكرة
  Future<void> dispose();
}

/// نموذج ترتيل يرجّع كل الكلام من أول الجلسة بكل مرة ويصحّحه وهو يسمع.
/// هذا يقسّمه: يرجّع بس اللي بعد آخر جملة خلصت، ولما يسكت الكلام
/// [finalAfter] يعتبر الجملة خلصت (حتى نگدر نطلب الإعادة إذا غلط).
class LiveTextFeed {
  LiveTextFeed(
    this.onText, {
    this.finalAfter = const Duration(milliseconds: 2500),
  });

  final void Function(String text, bool isFinal) onText;
  final Duration finalAfter;

  int _consumed = 0;
  List<String> _words = const [];
  Timer? _timer;

  static List<String> _split(String s) =>
      s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

  String get _tail =>
      _words.length > _consumed ? _words.sublist(_consumed).join(' ') : '';

  /// كل الكلام من أول الجلسة (مو بس الجديد)
  void add(String full) {
    _words = _split(full);
    _timer?.cancel();
    final t = _tail;
    if (t.isEmpty) return;
    onText(t, false);
    _timer = Timer(finalAfter, flush);
  }

  /// الجملة الحالية خلصت. [isFinal] false = وقف بنص الكلام (إيقاف مؤقت):
  /// اللي طابق ينحسب، بس ما نطلب إعادة على كلمة انقطعت.
  void flush({bool isFinal = true}) {
    _timer?.cancel();
    final t = _tail;
    _consumed = _words.length;
    if (t.isNotEmpty) onText(t, isFinal);
  }

  /// اللي انسمع يصير مقروء بدون ما ينحسب
  void skip() {
    _timer?.cancel();
    _consumed = _words.length;
  }

  void dispose() => _timer?.cancel();
}

/// التسميع بنموذج ترتيل على الموبايل نفسه: الصوت ما يطلع من الجهاز.
/// النموذج quran-asr-tiny (MIT) يسمع المقطع كله كل شوية ويرجّع نصه، ولما
/// يسكت القارئ أو يطول المقطع (١٨ ثانية) نثبّت اللي انسمع ونبدي مقطع جديد.
class TarteelVoice implements ReciteVoice {
  TarteelVoice(this.modelPath);

  final String modelPath;

  /// «اسمع تلاوتك»: إذا موجود، نفس الصوت ينحفظ بالملف (على الجهاز بس)
  VoiceTape? tape;

  static OrtSession? _session;
  static String? _sessionPath;

  /// للفحص: بدل النموذج (يرجّع النص اللي سمعه من العيّنات)
  @visibleForTesting
  static Future<String> Function(Float32List samples)? debugHear;

  static const _maxSeg = asrSampleRate * 18;
  static const _quietNeeded = asrSampleRate * 8 ~/ 10; // ٠.٨ ثانية سكوت

  AudioRecorder? _rec;
  StreamSubscription<Uint8List>? _sub;
  Timer? _tick;
  LiveTextFeed? _feed;
  bool _listening = false;
  bool _busy = false;
  var _seg = Float32List(0);
  var _segLen = 0;
  var _lastDecoded = 0;
  var _quiet = 0;
  String _committed = '';

  @override
  bool get listening => _listening;

  @override
  Future<String?> start(void Function(String, bool) onText) async {
    if (_listening) return null;
    _rec ??= AudioRecorder();
    try {
      if (!await _rec!.hasPermission()) return 'hifz_voice_perm';
      await _load();
      final Stream<Uint8List> pcm = await _rec!.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: asrSampleRate,
          numChannels: 1,
        ),
      );
      _feed = LiveTextFeed(onText);
      _committed = '';
      _segLen = 0;
      _lastDecoded = 0;
      _quiet = 0;
      _sub = pcm.listen(
        _onPcm,
        onError: (Object e) => debugPrint('tarteel: $e'),
      );
      _tick = Timer.periodic(
        const Duration(milliseconds: 900),
        (_) => unawaited(_decode()),
      );
      _listening = true;
      return null;
    } catch (e) {
      debugPrint('tarteel start: $e');
      await _stopRecording();
      return 'tarteel_failed';
    }
  }

  Future<void> _load() async {
    if (debugHear != null) return;
    if (_session != null && _sessionPath == modelPath) return;
    await _session?.close();
    _session = await OnnxRuntime().createSession(
      modelPath,
      options: OrtSessionOptions(intraOpNumThreads: 2),
    );
    _sessionPath = modelPath;
  }

  /// صوت الميكروفون (16 بت) لعيّنات بين -١ و١، ونعرف إذا القارئ ساكت
  void _onPcm(Uint8List b) {
    tape?.add(b);
    final n = b.length ~/ 2;
    if (n == 0) return;
    if (_segLen + n > _seg.length) {
      final bigger = Float32List((_segLen + n) * 2 + asrSampleRate);
      bigger.setRange(0, _segLen, _seg);
      _seg = bigger;
    }
    final v = ByteData.sublistView(b);
    var sq = 0.0;
    for (var i = 0; i < n; i++) {
      final x = v.getInt16(i * 2, Endian.little) / 32768.0;
      _seg[_segLen + i] = x;
      sq += x * x;
    }
    _segLen += n;
    final rms = math.sqrt(sq / n);
    _quiet = rms < 0.012 ? _quiet + n : 0;
  }

  Future<String> _hear(Float32List samples) async {
    final h = debugHear;
    if (h != null) return h(samples);
    final feats = await Isolate.run(() => asrFbank(samples));
    final frames = feats.length ~/ asrBins;
    if (frames < 10 || _session == null) return '';
    final x = await OrtValue.fromList(feats, [1, frames, asrBins]);
    final lens = await OrtValue.fromList(Int64List.fromList([frames]), [1]);
    try {
      final out = await _session!.run({'x': x, 'x_lens': lens});
      final lp = out['log_probs'] ?? out.values.first;
      final flat = await lp.asFlattenedList();
      for (final v in out.values) {
        await v.dispose();
      }
      final probs = [for (final v in flat) (v as num).toDouble()];
      return asrDecode(probs, probs.length ~/ asrTokens.length);
    } finally {
      await x.dispose();
      await lens.dispose();
    }
  }

  /// يسمع المقطع الحالي ويرجّع كل الكلام من أول الجلسة
  Future<void> _decode({bool last = false}) async {
    final feed = _feed;
    if (feed == null || _busy) return;
    if (_segLen == _lastDecoded && !last) return;
    _busy = true;
    try {
      final len = _segLen;
      final samples = Float32List.sublistView(_seg, 0, len);
      final text = len < asrSampleRate ~/ 4
          ? ''
          : await _hear(Float32List.fromList(samples));
      _lastDecoded = len;
      final full = [_committed, text].where((e) => e.isNotEmpty).join(' ');
      if (full.isNotEmpty) feed.add(full);
      // سكت القارئ بعد كلام، أو المقطع طال: نثبّت ونبدي مقطع جديد
      if (text.isNotEmpty && (_quiet >= _quietNeeded || len >= _maxSeg)) {
        _committed = full;
        final keep = _segLen - len;
        if (keep > 0) _seg.setRange(0, keep, _seg, len);
        _segLen = keep;
        _lastDecoded = 0;
        _quiet = 0;
      }
    } catch (e) {
      debugPrint('tarteel decode: $e');
    } finally {
      _busy = false;
    }
  }

  Future<void> _stopRecording() async {
    _listening = false;
    _tick?.cancel();
    _tick = null;
    try {
      if (_rec != null && await _rec!.isRecording()) await _rec!.stop();
    } catch (_) {}
    await _sub?.cancel();
    _sub = null;
  }

  @override
  Future<void> stop() async {
    await _stopRecording();
    // يكمّل الصوت اللي بقى، وبعدها نعتبر الجملة خلصت
    for (var i = 0; i < 20 && _busy; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await _decode(last: true);
    _feed?.flush(isFinal: false);
    _feed?.dispose();
    _feed = null;
    _segLen = 0;
  }

  @override
  void skipHeard() => _feed?.skip();

  @override
  Future<void> dispose() async {
    await stop();
    try {
      await _rec?.dispose();
    } catch (_) {}
    _rec = null;
    try {
      await _session?.close();
    } catch (_) {}
    _session = null;
    _sessionPath = null;
  }
}
