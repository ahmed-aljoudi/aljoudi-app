import 'package:flutter/services.dart';

import 'settings_service.dart';
import 'system_service.dart';

/// «شاشة الجودي» فوق قفل الموبايل (أندرويد): خدمة صغيرة تبين إشعار الصلاة
/// القادمة بخط كبير، وكل ما ينطفي الموبايل تجهّز الشاشة حتى تطلع أول ما
/// يشتغل. تحتاج إذن «الظهور فوق التطبيقات» مرة وحدة.
class LockScreenService {
  LockScreenService._();
  static const _ch = MethodChannel('aljoodi/lock_screen');

  /// عنده إذن الظهور فوق التطبيقات؟
  static Future<bool> canShow() async {
    if (!SystemService.android) return false;
    try {
      return await _ch.invokeMethod<bool>('canOverlay') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// يفتح صفحة إذن «الظهور فوق التطبيقات» للتطبيق
  static Future<void> askPermission() async {
    try {
      await _ch.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  /// ٢٨ ك١ (أحمد): هل خدمة «شاشة الجودي» شغّالة هسه، ووقت آخر مرة ظهرت
  /// فعلاً. بعض التلفونات تسكّرها حتى توفّر البطارية.
  static Future<LockScreenStatus> status() async {
    if (!SystemService.android) return const LockScreenStatus(true, null);
    try {
      final m = await _ch.invokeMapMethod<String, Object?>('status');
      final last = (m?['lastShown'] as num?)?.toInt() ?? 0;
      return LockScreenStatus(
        m?['running'] == true,
        last > 0 ? DateTime.fromMillisecondsSinceEpoch(last) : null,
      );
    } catch (_) {
      // نسخة قديمة أو خطأ: ما نبين تنبيه غلط
      return const LockScreenStatus(true, null);
    }
  }

  /// يشغّل أو يطفي الخدمة حسب الإعداد
  static Future<void> apply(SettingsService s) async {
    if (!SystemService.android) return;
    try {
      if (s.lockScreenOn && await canShow()) {
        await _ch.invokeMethod('start');
      } else {
        await _ch.invokeMethod('stop');
      }
    } catch (_) {}
  }
}

/// حالة «شاشة الجودي»: الخدمة شغّالة؟ ومتى آخر مرة ظهرت؟
class LockScreenStatus {
  const LockScreenStatus(this.running, this.lastShown);
  final bool running;
  final DateTime? lastShown;
}
