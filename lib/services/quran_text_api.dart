import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/media_config.dart';

/// التفسير والترجمات من alquran.cloud.
/// كل سورة تنجاب مرة وحدة وتنحفظ على الجهاز، وبعدها تشتغل بدون نت.
class QuranTextApi {
  QuranTextApi._();

  static final Map<String, List<String>> _memory = {};

  static TextEdition edition(String id) =>
      [...MediaConfig.translations, ...MediaConfig.tafsirs].firstWhere(
        (e) => e.id == id,
        orElse: () => TextEdition(id, id, id, id.split('.').first, id),
      );

  static Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/quran_text');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  /// نص كل آيات السورة بهاي النسخة (الفهرس ٠ = الآية ١)
  static Future<List<String>> surah(String editionId, int surah) async {
    final key = '$editionId/$surah';
    final cached = _memory[key];
    if (cached != null) return cached;
    final file = File('${(await _dir()).path}/${editionId}_$surah.json');
    if (file.existsSync()) {
      final list = List<String>.from(
        jsonDecode(await file.readAsString()) as List,
      );
      _memory[key] = list;
      return list;
    }
    final res = await http
        .get(Uri.parse('${MediaConfig.quranTextApi}/surah/$surah/$editionId'))
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final list = parseSurah(utf8.decode(res.bodyBytes));
    await file.writeAsString(jsonEncode(list));
    _memory[key] = list;
    return list;
  }

  @visibleForTesting
  static List<String> parseSurah(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final ayahs = (data['data'] as Map)['ayahs'] as List;
    final out = List<String>.filled(ayahs.length, '');
    for (final a in ayahs) {
      final m = Map<String, dynamic>.from(a as Map);
      final n = (m['numberInSurah'] as num).toInt();
      if (n >= 1 && n <= out.length) out[n - 1] = '${m['text']}'.trim();
    }
    return out;
  }

  /// كل النسخ اللي يوفرها المصدر من نوع [type] (translation أو tafsir)،
  /// حتى المستخدم بأي بلد يلگى لغته. تنحفظ على الجهاز.
  static Future<List<TextEdition>> allEditions(String type) async {
    final file = File('${(await _dir()).path}/_editions_$type.json');
    String body;
    try {
      final res = await http
          .get(
            Uri.parse(
              '${MediaConfig.quranTextApi}/edition?format=text&type=$type',
            ),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      body = utf8.decode(res.bodyBytes);
      await file.writeAsString(body);
    } catch (e) {
      if (!file.existsSync()) {
        return type == 'tafsir'
            ? MediaConfig.tafsirs
            : MediaConfig.translations;
      }
      body = await file.readAsString();
    }
    return parseEditions(body);
  }

  @visibleForTesting
  static List<TextEdition> parseEditions(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final out = <TextEdition>[];
    for (final e in (data['data'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(e as Map);
      final id = '${m['identifier']}';
      final known = [
        ...MediaConfig.translations,
        ...MediaConfig.tafsirs,
      ].where((x) => x.id == id);
      if (known.isNotEmpty) {
        out.add(known.first);
        continue;
      }
      final lang = '${m['language']}';
      out.add(
        TextEdition(
          id,
          '${m['name']}',
          '${m['englishName']}',
          lang,
          '${m['englishName']}',
          rtl: m['direction'] == 'rtl',
        ),
      );
    }
    return out;
  }

  /// ينزّل النسخة كاملة (كل القرآن) مرة وحدة حتى تشتغل بدون نت
  static Future<void> downloadAll(String editionId) async {
    final res = await http
        .get(Uri.parse('${MediaConfig.quranTextApi}/quran/$editionId'))
        .timeout(const Duration(minutes: 3));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final dir = await _dir();
    for (final su in ((data['data'] as Map)['surahs'] as List)) {
      final m = Map<String, dynamic>.from(su as Map);
      final n = (m['number'] as num).toInt();
      final list = parseSurah(
        jsonEncode({
          'data': {'ayahs': m['ayahs']},
        }),
      );
      await File(
        '${dir.path}/${editionId}_$n.json',
      ).writeAsString(jsonEncode(list));
      _memory['$editionId/$n'] = list;
    }
  }

  /// هل النسخة منزّلة كاملة على الجهاز؟
  static Future<bool> isDownloaded(String editionId) async {
    final dir = await _dir();
    for (var n = 1; n <= 114; n++) {
      if (!File('${dir.path}/${editionId}_$n.json').existsSync()) return false;
    }
    return true;
  }

  static Future<String> ayah(String editionId, int surahNo, int ayah) async {
    final list = await surah(editionId, surahNo);
    return ayah >= 1 && ayah <= list.length ? list[ayah - 1] : '';
  }

  /// حجم الملفات المحفوظة بالميغا
  static Future<double> cacheSizeMb() async {
    final d = await _dir();
    var total = 0;
    for (final f in d.listSync()) {
      if (f is File) total += f.lengthSync();
    }
    return total / (1024 * 1024);
  }

  static Future<void> clearCache() async {
    _memory.clear();
    final d = await _dir();
    if (d.existsSync()) await d.delete(recursive: true);
  }
}
