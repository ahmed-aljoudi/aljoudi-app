import 'dart:async';

import 'package:flutter/foundation.dart';

import 'player_service.dart';

/// مؤقت النوم بقسم «صوت فقط» (أحمد ٣١ ك١: «اعتمدها»): يطفّي الصوت بعد
/// ١٥ أو ٣٠ أو ٤٥ أو ٦٠ دقيقة، أو عند نهاية السورة. الصوت يخفت بآخر دقيقة
/// وبعدين يتوقّف (مو يمسح مكان الاستماع)، ويرجع الصوت لعلوّه الأصلي.
/// اختياري: ما يشتغل إلا إذا اختاره، ويروح إذا وقّف الصوت بنفسه.
class SleepTimer {
  SleepTimer._();

  static const List<int> kMinutes = [15, 30, 45, 60];

  /// -1 = نهاية السورة، أو عدد الدقايق، أو null بلا مؤقت
  static final ValueNotifier<int?> choice = ValueNotifier(null);

  /// الوقت الباقي (للدقايق بس)
  static final ValueNotifier<Duration?> left = ValueNotifier(null);

  static const Duration fade = Duration(seconds: 60);
  static const Duration _endFade = Duration(seconds: 6);

  static DateTime? _deadline;
  static Timer? _tick;
  static int? _surah;
  static double? _volume;
  static bool _stopping = false;
  static bool _listening = false;

  /// للاختبار: الساعة
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// للاختبار: الإيقاف والتحكم بالعلوّ بدل المشغّل الحقيقي
  @visibleForTesting
  static Future<void> Function() pause = () => PlayerService.player.pause();
  @visibleForTesting
  static Future<void> Function(double) setVolume =
      PlayerService.player.setVolume;
  @visibleForTesting
  static double Function() volume = () => PlayerService.player.volume;

  static int? get _currentSurah =>
      PlayerService.now.value?.surah ?? PlayerService.playingAyah.value?.$1;

  /// يعرف السورة الشغّالة (حتى «نهاية السورة» يطلع بس إذا اكو سورة)
  static bool get canEndOfSurah => _currentSurah != null;

  static void _listen() {
    if (_listening) return;
    _listening = true;
    PlayerService.now.addListener(_onChange);
    PlayerService.playingAyah.addListener(_onChange);
  }

  static void _unlisten() {
    if (!_listening) return;
    _listening = false;
    PlayerService.now.removeListener(_onChange);
    PlayerService.playingAyah.removeListener(_onChange);
  }

  static Future<void> start(int minutes) async {
    await cancel();
    choice.value = minutes;
    _deadline = clock().add(Duration(minutes: minutes));
    _listen();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => onTick());
    onTick();
  }

  static Future<void> startEndOfSurah() async {
    await cancel();
    _surah = _currentSurah;
    if (_surah == null) return;
    choice.value = -1;
    _listen();
  }

  /// يلغي المؤقت ويرجّع الصوت لعلوّه إذا چان يخفت
  static Future<void> cancel() async {
    _tick?.cancel();
    _tick = null;
    _deadline = null;
    _surah = null;
    choice.value = null;
    left.value = null;
    _unlisten();
    final v = _volume;
    _volume = null;
    if (v != null) await setVolume(v);
  }

  /// كل ثانية: يحسب الباقي من الساعة (مو من عدد الثواني، حتى لو تأخرت
  /// الثواني والشاشة مطفية يبقى مضبوط)، ويخفت بآخر دقيقة
  @visibleForTesting
  static Future<void> onTick() async {
    final d = _deadline;
    if (d == null || _stopping) return;
    var rest = d.difference(clock());
    if (rest.isNegative) rest = Duration.zero;
    left.value = rest;
    if (rest <= fade) {
      _volume ??= volume();
      final f = rest.inMilliseconds / fade.inMilliseconds;
      await setVolume((_volume! * f).clamp(0.0, 1.0));
    }
    if (rest == Duration.zero) await _finish();
  }

  static void _onChange() {
    // وقّف الصوت بنفسه: المؤقت يروح
    if (PlayerService.now.value == null) {
      if (!_stopping) unawaited(cancel());
      return;
    }
    if (choice.value != -1 || _stopping) return;
    final s = _currentSurah;
    if (s != null && s != _surah) unawaited(_fadeThenStop());
  }

  /// المشغّل خلّص سورة وراح يكمل اللي بعدها: إذا المؤقت على «نهاية السورة»
  /// ما يكمل. يرجّع true إذا المؤقت هو اللي وقّف.
  static bool takeEndOfSurah() {
    if (choice.value != -1) return false;
    unawaited(_finish());
    return true;
  }

  static Future<void> _fadeThenStop() async {
    _stopping = true;
    _volume ??= volume();
    const steps = 12;
    for (var i = steps - 1; i >= 0; i--) {
      await setVolume(_volume! * i / steps);
      await Future<void>.delayed(_endFade ~/ steps);
    }
    _stopping = false;
    await _finish();
  }

  static Future<void> _finish() async {
    _stopping = true;
    try {
      await pause();
    } catch (_) {}
    _stopping = false;
    await cancel();
  }

  /// للاختبار: يرجّع كل شي لأوله
  @visibleForTesting
  static void debugReset() {
    _tick?.cancel();
    _tick = null;
    _deadline = null;
    _surah = null;
    _volume = null;
    _stopping = false;
    choice.value = null;
    left.value = null;
    _unlisten();
  }
}
