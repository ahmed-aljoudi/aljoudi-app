import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/media_config.dart';

/// توقيت الآيات بتلاوة السورة كاملة (mp3quran.net): متى تبدي ومتى تخلص كل
/// آية بالملف، حتى المصحف يلوّن الآية اللي القارئ يقراها ويقلب الصفحة وحده.
/// يشتغل بس للقرّاء اللي موقعهم عنده توقيت تلاواتهم، والباقي يبقى مثل ما هو.
/// نقرا الأشكال بحذر، وأي غلط بالنت أو بالبيانات = بلا توقيت، بدون رسالة.
class AyatTiming {
  AyatTiming._();

  /// آية وحدة: رقمها ووقت بدايتها ونهايتها بالملف (ملّي ثانية)
  static List<(int, int, int)> parse(Object? data) {
    final list = data is Map
        ? (data['ayat_timing'] ?? data['timing'] ?? data['data'])
        : data;
    if (list is! List) return const [];
    final out = <(int, int, int)>[];
    for (final e in list) {
      if (e is! Map) continue;
      final a = int.tryParse('${e['ayah'] ?? e['aya'] ?? ''}');
      final s = num.tryParse('${e['start_time'] ?? e['start'] ?? ''}');
      final t = num.tryParse('${e['end_time'] ?? e['end'] ?? ''}');
      // الآية ٠ = البسملة أو المقدمة، ما تتلوّن
      if (a == null || a <= 0 || s == null || t == null || t <= s) continue;
      out.add((a, s.toInt(), t.toInt()));
    }
    out.sort((x, y) => x.$2.compareTo(y.$2));
    return out;
  }

  /// القرّاء اللي عندهم توقيت: رقم القراءة ورابط مجلّد ملفاتها
  static List<(int, String)> parseReads(Object? data) {
    final list = data is Map ? (data['reads'] ?? data['data']) : data;
    if (list is! List) return const [];
    final out = <(int, String)>[];
    for (final e in list) {
      if (e is! Map) continue;
      final id = int.tryParse('${e['id'] ?? ''}');
      final f = '${e['folder_url'] ?? e['server'] ?? ''}';
      if (id == null || f.isEmpty) continue;
      out.add((id, f));
    }
    return out;
  }

  /// نفس المجلّد؟ (بدون http/https و/ بالآخر وحالة الحروف)
  static String norm(String url) {
    var u = url.trim().toLowerCase();
    u = u.replaceFirst(RegExp(r'^https?://'), '');
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  static int? readFor(List<(int, String)> reads, String server) {
    final k = norm(server);
    for (final (id, f) in reads) {
      if (norm(f) == k) return id;
    }
    return null;
  }

  /// الآية اللي بهذا الوقت، أو null (قبل أول آية أو بين آيتين بالسكتة)
  static int? ayahAt(List<(int, int, int)> t, int ms) {
    int? last;
    for (final (a, s, e) in t) {
      if (ms < s) break;
      last = a;
      if (ms < e) return a;
    }
    // بالسكتة بين آيتين تبقى الآية اللي خلصت ملوّنة
    return last;
  }

  static List<(int, String)>? _reads;

  static Future<Object?> _get(String path, String cache) async {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/$cache.json');
    if (file.existsSync() &&
        DateTime.now().difference(file.lastModifiedSync()).inDays < 30) {
      return jsonDecode(await file.readAsString());
    }
    try {
      final res = await http
          .get(Uri.parse('${MediaConfig.mp3QuranApi}$path'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final body = utf8.decode(res.bodyBytes);
      final data = jsonDecode(body);
      await file.writeAsString(body);
      return data;
    } catch (e) {
      debugPrint('ayat timing $path: $e');
      if (file.existsSync()) return jsonDecode(await file.readAsString());
      return null;
    }
  }

  /// توقيت سورة لمصحف (رابط ملفاته)، أو فاضي إذا ما متوفر
  static Future<List<(int, int, int)>> forSurah(
    String server,
    int surah,
  ) async {
    try {
      _reads ??= parseReads(await _get('/ayat_timing/reads', 'timing_reads'));
      final id = readFor(_reads!, server);
      if (id == null) return const [];
      return parse(
        await _get('/ayat_timing?surah=$surah&read=$id', 'timing_${id}_$surah'),
      );
    } catch (_) {
      return const [];
    }
  }
}
