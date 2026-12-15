import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// أيقونة من أيقونات التطبيق اللي يقدر المستخدم يختارها
class AppIconOption {
  final String
  id; // لازم يطابق activity-alias بـ AndroidManifest.xml و MainActivity.kt
  final String nameKey; // مفتاح الاسم بالترجمات
  final String preview; // صورة المعاينة داخل التطبيق
  const AppIconOption(this.id, this.nameKey, this.preview);
}

/// تغيير أيقونة التطبيق من داخل الإعدادات (أندرويد فقط).
class AppIconService {
  AppIconService._();
  static const _channel = MethodChannel('aljoodi/app_icon');

  static const List<AppIconOption> options = [
    AppIconOption('default', 'icon_default', 'assets/images/icon_default.png'),
    AppIconOption(
      'qubba_name',
      'icon_qubba_name',
      'assets/images/icon_qubba_name.png',
    ),
    AppIconOption('qubba', 'icon_qubba', 'assets/images/icon_qubba.png'),
    AppIconOption('jabal', 'icon_jabal', 'assets/images/icon_jabal.png'),
    AppIconOption('mushaf', 'icon_mushaf', 'assets/images/icon_mushaf.png'),
    AppIconOption('name', 'icon_name', 'assets/images/icon_name.png'),
  ];

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String> current() async {
    if (!supported) return 'default';
    try {
      return await _channel.invokeMethod<String>('get') ?? 'default';
    } catch (_) {
      return 'default';
    }
  }

  static Future<bool> set(String id) async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('set', {'name': id}) ?? false;
    } catch (_) {
      return false;
    }
  }
}
