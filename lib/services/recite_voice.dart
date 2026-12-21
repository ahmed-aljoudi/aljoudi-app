import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:whisper_ggml/whisper_ggml.dart';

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
class TarteelVoice implements ReciteVoice {
  TarteelVoice(this.modelPath);

  final String modelPath;

  /// «اسمع تلاوتك»: إذا موجود، نفس الصوت ينحفظ بالملف (على الجهاز بس)
  VoiceTape? tape;

  static final WhisperController _whisper = WhisperController();

  AudioRecorder? _rec;
  WhisperLiveSession? _session;
  StreamSubscription<String>? _sub;
  LiveTextFeed? _feed;
  bool _listening = false;

  @override
  bool get listening => _listening;

  @override
  Future<String?> start(void Function(String, bool) onText) async {
    if (_listening) return null;
    _rec ??= AudioRecorder();
    try {
      if (!await _rec!.hasPermission()) return 'hifz_voice_perm';
      final Stream<Uint8List> pcm = await _rec!.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      final feed = _feed = LiveTextFeed(onText);
      final t = tape;
      _session = await _whisper.transcribeLive(
        modelPath: modelPath,
        pcm16Stream: t == null
            ? pcm
            : pcm.map((b) {
                t.add(b);
                return b;
              }),
        lang: 'ar',
        // يبقى بالذاكرة حتى الإيقاف والرجوع يصير بسرعة
        keepModelLoaded: true,
      );
      _sub = _session!.partials.listen(
        feed.add,
        onError: (Object e) => debugPrint('tarteel: $e'),
      );
      _listening = true;
      return null;
    } catch (e) {
      debugPrint('tarteel start: $e');
      await _stopRecording();
      return 'tarteel_failed';
    }
  }

  Future<void> _stopRecording() async {
    _listening = false;
    try {
      if (_rec != null && await _rec!.isRecording()) await _rec!.stop();
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    await _stopRecording();
    try {
      // يكمّل الصوت اللي بقى، وبعدها نعتبر الجملة خلصت
      await _session?.stop();
    } catch (_) {}
    _feed?.flush(isFinal: false);
    await _sub?.cancel();
    _sub = null;
    _session = null;
    _feed?.dispose();
    _feed = null;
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
      await _whisper.releaseModel();
    } catch (_) {}
  }
}
