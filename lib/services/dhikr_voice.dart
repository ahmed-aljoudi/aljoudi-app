import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

import 'player_service.dart';

/// صوت عربي من أصوات قارئ الموبايل
class TtsVoice {
  const TtsVoice(this.name, this.locale);
  final String name;
  final String locale;

  /// إذا اسم الصوت يبيّن رجالي أو نسائي (بعض الموبايلات تكتبها)
  String? get gender {
    final n = name.toLowerCase();
    if (n.contains('female') || n.contains('woman')) return 'female';
    if (n.contains('male') || n.contains('man')) return 'male';
    return null;
  }
}

/// قراءة الذكر بصوت قارئ الموبايل (تحويل النص إلى كلام).
/// يشتغل بدون نت، والصوت من الموبايل نفسه، وما يطلع شي برة الموبايل.
class DhikrVoice {
  DhikrVoice._();

  static FlutterTts? _tts;
  static String _voice = '';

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

  /// الأصوات العربية الموجودة بالموبايل
  static Future<List<TtsVoice>> arabicVoices() async {
    try {
      final t = await _get();
      final raw = await t.getVoices;
      final out = <TtsVoice>[];
      if (raw is List) {
        for (final v in raw) {
          if (v is! Map) continue;
          final name = '${v['name'] ?? ''}';
          final locale = '${v['locale'] ?? ''}';
          if (name.isEmpty) continue;
          if (!locale.toLowerCase().startsWith('ar')) continue;
          out.add(TtsVoice(name, locale));
        }
      }
      out.sort((a, b) => a.name.compareTo(b.name));
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// نقرأ النص. ترجع false إذا الموبايل ما بيه صوت عربي.
  /// [voice] اسم الصوت المختار (فارغ = صوت الموبايل)، و[pitch] طبقة الصوت.
  static Future<bool> speak(
    String text, {
    String voice = '',
    double pitch = 1.0,
  }) async {
    try {
      // رجع لصوت الموبايل الافتراضي: نبدأ قارئ جديد حتى ينسى الصوت القديم
      if (voice.isEmpty && _voice.isNotEmpty) {
        final old = _tts;
        _tts = null;
        try {
          await old?.stop();
        } catch (_) {}
      }
      final t = await _get();
      final ok = await t.isLanguageAvailable('ar');
      if (ok != true) return false;
      await t.stop();
      await t.setLanguage('ar');
      if (voice.isNotEmpty) {
        final match = (await arabicVoices()).where((v) => v.name == voice);
        if (match.isNotEmpty) {
          await t.setVoice({
            'name': match.first.name,
            'locale': match.first.locale,
          });
        }
      }
      await t.setPitch(pitch);
      _voice = voice;
      playing.value = text;
      await t.speak(text);
      return true;
    } catch (_) {
      playing.value = null;
      return false;
    }
  }

  static StreamSubscription<ProcessingState>? _clipSub;
  static bool _clip = false;

  /// يشغّل تسجيل حقيقي لدعاء (ملف داخل التطبيق). [key] نص الذكر
  /// حتى الزر يعرف شنو شغّال. ترجع false إذا الملف ما اشتغل.
  static Future<bool> playRecording(
    String asset,
    String key, {
    String title = '',
  }) async {
    try {
      await stop();
      _clip = true;
      playing.value = key;
      await _clipSub?.cancel();
      _clipSub = PlayerService.player.processingStateStream.listen((st) {
        if (st == ProcessingState.completed && playing.value == key) {
          playing.value = null;
          _clip = false;
        }
      });
      await PlayerService.playClip(asset, title);
      return true;
    } catch (_) {
      playing.value = null;
      _clip = false;
      return false;
    }
  }

  static Future<void> stop() async {
    playing.value = null;
    try {
      await _tts?.stop();
    } catch (_) {}
    if (_clip) {
      _clip = false;
      await _clipSub?.cancel();
      _clipSub = null;
      try {
        await PlayerService.stop();
      } catch (_) {}
    }
  }
}
