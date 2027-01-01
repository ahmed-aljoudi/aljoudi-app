import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/media_config.dart';
import 'settings_service.dart';
import 'system_service.dart';

/// تنزيل أصوات الأذان بضغطة (من قائمة MediaConfig.downloadableAdhans).
/// الملف ينزل مرة وحدة، يتجهّز للتنبيه، وبعدها يشتغل بدون نت.
class AdhanDownloads {
  AdhanDownloads._();

  /// الأصوات اللي دا تنزل هسه ونسبة التنزيل (من ٠ لحد ١، و-١ = دا يتجهّز)
  static final ValueNotifier<Map<String, double>> progress = ValueNotifier({});

  /// أذانات انشالت من القائمة (١.١٥.١): نمسح نسختها المنزّلة من الجهاز،
  /// واللي كان مختارها يرجع للأذان الافتراضي (فجر الحرم / الهادئ).
  static Future<void> purgeRemoved(SettingsService s) async {
    for (final id in MediaConfig.removedDownloadIds) {
      final c = s.customSounds.where((c) => c['id'] == id).toList();
      if (c.isEmpty) continue;
      await s.removeCustomSound(id);
      final uri = c.first['uri'];
      if (uri != null && uri.isNotEmpty) await SystemService.deleteSound(uri);
    }
  }

  /// التكبير القديم («أضف صوت التكبير»، ينقص من «أذان هادئ» داخل الموبايل):
  /// ينمسح، وكل مكان جان مختاره ياخذ التكبير الرسمي (أحمد ١ ك٢ ٢٠٢٧: «امسحها»).
  static Future<void> replaceOldTakbeer(SettingsService s) async {
    final c = s.customSounds.where((c) => c['id'] == 'custom_takbeer').toList();
    if (c.isEmpty) return;
    await s.swapSoundUses('custom_takbeer', 'adhan_takbeer');
    await s.removeCustomSound('custom_takbeer');
    final uri = c.first['uri'];
    if (uri != null && uri.isNotEmpty) await SystemService.deleteSound(uri);
  }

  static bool isDownloaded(SettingsService s, DownloadableAdhan a) =>
      s.customSounds.any((c) => c['id'] == a.soundId);

  static void _set(String id, double v) =>
      progress.value = {...progress.value, id: v};

  /// ينزّل الأذان ويضيفه لقائمة الأصوات. يرجّع false إذا فشل.
  static Future<bool> download(
    SettingsService s,
    DownloadableAdhan a, {
    required bool fade,
  }) async {
    if (progress.value.containsKey(a.id) || isDownloaded(s, a)) return true;
    _set(a.id, 0);
    final client = http.Client();
    File? tmp;
    try {
      final ext = a.url.split('.').last.toLowerCase();
      tmp = File('${(await getTemporaryDirectory()).path}/adhan_${a.id}.$ext');
      final req = http.Request('GET', Uri.parse(a.url))
        ..headers['User-Agent'] = 'Aljoodi/1.0 (free Islamic app)';
      final res = await client.send(req);
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final total = res.contentLength ?? (a.sizeMb * 1024 * 1024).round();
      var got = 0;
      final sink = tmp.openWrite();
      await for (final chunk in res.stream) {
        sink.add(chunk);
        got += chunk.length;
        _set(a.id, (got / total).clamp(0, 0.99));
      }
      await sink.close();
      _set(a.id, -1);
      final uri = await SystemService.importAdhanFile(
        path: tmp.path,
        name: a.nameEn,
        fade: fade,
      );
      await s.addCustomSound(a.soundId, a.nameEn, uri);
      return true;
    } catch (e) {
      debugPrint('adhan download: $e');
      return false;
    } finally {
      client.close();
      if (tmp != null && tmp.existsSync()) tmp.deleteSync();
      progress.value = {...progress.value}..remove(a.id);
    }
  }
}
