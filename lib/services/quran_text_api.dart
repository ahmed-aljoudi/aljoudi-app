import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/library_config.dart';
import '../config/media_config.dart';
import '../utils/html_text.dart';
import 'quran_service.dart';

/// التفسير والترجمات من alquran.cloud.
/// كل سورة تنجاب مرة وحدة وتنحفظ على الجهاز، وبعدها تشتغل بدون نت.
class QuranTextApi {
  QuranTextApi._();

  static final Map<String, List<String>> _memory = {};

  static TextEdition edition(String id) =>
      [
        ...MediaConfig.translations,
        ...MediaConfig.tafsirs,
        ...LibraryConfig.tafsirs,
      ].firstWhere(
        (e) => e.id == id,
        orElse: () => TextEdition(id, id, id, id.split('.').first, id),
      );

  static Future<Directory> _dir() async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/quran_text');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  /// للاختبار والمعاينة فقط: نحط نص سورة بالذاكرة بدون نت
  @visibleForTesting
  static void seed(String editionId, int surah, List<String> ayahs) =>
      _memory['$editionId/$surah'] = ayahs;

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
    final List<String> list;
    if (isLibrary(editionId)) {
      final slug = editionId.substring(LibraryConfig.tafsirPrefix.length);
      final res = await http
          .get(Uri.parse('${LibraryConfig.tafsirApi}/$slug/$surah.json'))
          .timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final count = QuranService.isLoaded
          ? QuranService.surah(surah).ayahCount
          : 0;
      list = parseLibrarySurah(utf8.decode(res.bodyBytes), count);
      if (list.every((e) => e.isEmpty)) throw const HttpException('empty');
    } else {
      final res = await http
          .get(Uri.parse('${MediaConfig.quranTextApi}/surah/$surah/$editionId'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      list = parseSurah(utf8.decode(res.bodyBytes));
    }
    await file.writeAsString(jsonEncode(list));
    _memory[key] = list;
    return list;
  }

  /// تفسير من المكتبة (مو من alquran.cloud)
  static bool isLibrary(String editionId) =>
      editionId.startsWith(LibraryConfig.tafsirPrefix);

  /// علامة تعني «تفسير هاي الآية ويا الآية رقم كذا» حتى ما يتكرر النص
  static const String _sameAs = '\u0000';

  /// ملف سورة من tafsir_api: قائمة {surah, ayah, text}.
  /// بعض التفاسير تشرح كم آية سوة، فالآيات اللي بلا نص تأشر على أول آية بالمجموعة.
  @visibleForTesting
  static List<String> parseLibrarySurah(String body, int ayahCount) {
    final raw = jsonDecode(body);
    final items = raw is List
        ? raw
        : (raw is Map ? (raw['ayahs'] as List? ?? const []) : const []);
    final texts = <int, String>{};
    var maxAyah = 0;
    for (final it in items) {
      if (it is! Map) continue;
      final n = (it['ayah'] as num?)?.toInt() ?? 0;
      if (n < 1) continue;
      final t = HtmlText.toText('${it['text'] ?? ''}');
      if (t.isEmpty) continue;
      texts[n] = t;
      if (n > maxAyah) maxAyah = n;
    }
    final len = ayahCount > 0 ? ayahCount : maxAyah;
    final out = List<String>.filled(len, '');
    int? last;
    for (var n = 1; n <= len; n++) {
      final t = texts[n];
      if (t != null) {
        out[n - 1] = t;
        last = n;
      } else if (last != null) {
        out[n - 1] = '$_sameAs$last';
      }
    }
    return out;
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
            ? [...MediaConfig.tafsirs, ...LibraryConfig.tafsirs]
            : MediaConfig.translations;
      }
      body = await file.readAsString();
    }
    final list = parseEditions(body);
    if (type == 'tafsir') {
      list.addAll(
        LibraryConfig.tafsirs.where((e) => !list.any((x) => x.id == e.id)),
      );
    }
    return list;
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

  /// ينزّل النسخة كاملة (كل القرآن) مرة وحدة حتى تشتغل بدون نت.
  /// [onProgress] من ٠ لـ ١.
  static Future<void> downloadAll(
    String editionId, {
    void Function(double)? onProgress,
  }) async {
    if (isLibrary(editionId)) {
      for (var n = 1; n <= 114; n++) {
        await surah(editionId, n);
        onProgress?.call(n / 114);
      }
      return;
    }
    onProgress?.call(0.05);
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
    onProgress?.call(1);
  }

  /// كم سورة منزّلة من هاي النسخة
  static Future<int> downloadedCount(String editionId) async {
    final dir = await _dir();
    var c = 0;
    for (var n = 1; n <= 114; n++) {
      if (File('${dir.path}/${editionId}_$n.json').existsSync()) c++;
    }
    return c;
  }

  /// حجم نسخة وحدة على الموبايل بالميغا
  static Future<double> editionSizeMb(String editionId) async {
    final dir = await _dir();
    var total = 0;
    for (var n = 1; n <= 114; n++) {
      final f = File('${dir.path}/${editionId}_$n.json');
      if (f.existsSync()) total += f.lengthSync();
    }
    return total / (1024 * 1024);
  }

  /// يمسح نسخة وحدة من الموبايل
  static Future<void> deleteEdition(String editionId) async {
    _memory.removeWhere((k, _) => k.startsWith('$editionId/'));
    final dir = await _dir();
    for (var n = 1; n <= 114; n++) {
      final f = File('${dir.path}/${editionId}_$n.json');
      if (f.existsSync()) await f.delete();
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
    return resolve(list, ayah);
  }

  /// لو تفسير الآية مكتوب ويا آية قبلها يرجع رقم أول آية بالمجموعة
  static int? groupStart(List<String> list, int ayah) {
    if (ayah < 1 || ayah > list.length) return null;
    final t = list[ayah - 1];
    return t.startsWith(_sameAs) ? int.tryParse(t.substring(1)) : null;
  }

  /// نص الآية من قائمة السورة، ولو مشروحة ويا اللي قبلها يرجع شرح المجموعة
  static String resolve(List<String> list, int ayah) {
    if (ayah < 1 || ayah > list.length) return '';
    final t = list[ayah - 1];
    if (t.startsWith(_sameAs)) {
      final n = int.tryParse(t.substring(1)) ?? 0;
      return n >= 1 && n < ayah ? list[n - 1] : '';
    }
    return t;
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
