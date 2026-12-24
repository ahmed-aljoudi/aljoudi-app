import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// المصحف المطبوع (صور الصفحات) انشال من التطبيق بطلب أحمد ٢٤ ك١ 2026:
/// المصحف صار المكتوب بس. هذا يمسح الصور اللي نزلت قبل بالتلفون حتى
/// المساحة ترجع، ويطفّي الاختيار القديم. (الكود القديم بتاريخ git)
class PrintedMushaf {
  /// للاختبار: مجلد بدل مجلد التطبيق
  @visibleForTesting
  static String? debugStoreDir;

  static Future<void> purgeOld(SharedPreferences prefs) async {
    try {
      if (prefs.getBool('printedMushaf') ?? false) {
        await prefs.setBool('printedMushaf', false);
      }
      await prefs.remove('printedZoom');
      final root =
          debugStoreDir ?? (await getApplicationSupportDirectory()).path;
      final dir = Directory('$root/mushaf');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}
