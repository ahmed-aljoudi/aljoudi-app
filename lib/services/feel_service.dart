import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// إحساس السبحة والأذكار: اهتزاز بقوة يختارها المستخدم وطقّة حبّة خفيفة.
/// بأندرويد نستعمل محرّك الاهتزاز مباشرة (أوضح)، وإذا ما نجح نرجع لاهتزاز اللمس.
class FeelService {
  FeelService._();
  static const _channel = MethodChannel('aljoodi/system');

  /// للاختبارات: كل اللي ينطلب ينكتب هنا
  @visibleForTesting
  static List<String>? debugLog;

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// اهتزاز عدّة وحدة. strength: off / light / medium
  static Future<void> tick(String strength) async {
    if (strength == 'off') return;
    await _vibrate(strength == 'medium' ? 'medium' : 'light');
  }

  /// نبضة أقوى عند الوصول للهدف (حتى لو الاهتزاز العادي مطفي ما ننبّه)
  static Future<void> pulse(String strength) async {
    if (strength == 'off') return;
    await _vibrate('pulse');
  }

  /// طقّة حبّة خفيفة
  /// طقّة خرزة: [kind] خشب أو كهرمان أو زجاج، و[volume] من ٠ لـ ١
  static Future<void> click([String kind = 'wood', double volume = 0.7]) async {
    debugLog?.add('click');
    if (debugLog != null) return;
    if (_android) {
      try {
        await _channel.invokeMethod<bool>('beadClick', {
          'kind': kind,
          'vol': volume,
        });
        return;
      } catch (_) {}
    }
    await SystemSound.play(SystemSoundType.click);
  }

  static Future<void> _vibrate(String level) async {
    debugLog?.add(level);
    if (debugLog != null) return;
    if (_android) {
      try {
        final ok = await _channel.invokeMethod<bool>('feel', {'level': level});
        if (ok == true) return;
      } catch (_) {}
    }
    switch (level) {
      case 'light':
        await HapticFeedback.lightImpact();
      case 'medium':
        await HapticFeedback.mediumImpact();
      default:
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await HapticFeedback.heavyImpact();
    }
  }
}
