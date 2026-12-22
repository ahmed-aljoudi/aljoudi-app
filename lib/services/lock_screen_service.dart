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
