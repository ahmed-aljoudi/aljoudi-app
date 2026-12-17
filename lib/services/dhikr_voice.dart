import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// قراءة الذكر بصوت قارئ الموبايل (تحويل النص إلى كلام).
/// يشتغل بدون نت، والصوت من الموبايل نفسه، وما يطلع شي برة الموبايل.
class DhikrVoice {
  DhikrVoice._();

  static FlutterTts? _tts;

  /// النص اللي ينقرى هسه (حتى الزر يتحول لـ «وقّف»)
  static final ValueNotifier<String?> playing = ValueNotifier(null);

  static Future<FlutterTts> _get() async {
    final t = _tts;
    if (t != null) return t;
    final n = FlutterTts();
    n.setCompletionHandler(() => playing.value = null);
    n.setCancelHandler(() => playing.value = null);
    n.setErrorHandler((_) => playing.value = null);
    await n.setSpeechRate(0.4);
    _tts = n;
    return n;
  }

  /// نقرأ النص. ترجع false إذا الموبايل ما بيه صوت عربي.
  static Future<bool> speak(String text) async {
    try {
      final t = await _get();
      final ok = await t.isLanguageAvailable('ar');
      if (ok != true) return false;
      await t.setLanguage('ar');
      await t.stop();
      playing.value = text;
      await t.speak(text);
      return true;
    } catch (_) {
      playing.value = null;
      return false;
    }
  }

  static Future<void> stop() async {
    playing.value = null;
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}
