import 'dart:async';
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
        for (final l in {for (final v in qencInfo.values) v['iso'] ?? ''})
          ...mukhtasarTranslations(l),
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

  @visibleForTesting
  static void clearMemory() {
    _memory.clear();
    qencVersions.clear();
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
      // QuranEnc: إذا طلع إصدار أحدث نجيبه (شرط من شروطهم)، وإذا ماكو نت
      // نبقى على النسخة اللي بالموبايل
      if (isQenc(editionId) && await _qencStale(editionId, surah)) {
        try {
          final fresh = await _fetchQenc(editionId, surah);
          await file.writeAsString(jsonEncode(fresh));
          await _markQenc(editionId, surah);
          _memory[key] = fresh;
          return fresh;
        } catch (_) {}
      }
      _memory[key] = list;
      return list;
    }
    final List<String> list;
    if (isQenc(editionId)) {
      list = await _fetchQenc(editionId, surah);
    } else if (isLibrary(editionId)) {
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
    if (isQenc(editionId)) await _markQenc(editionId, surah);
    _memory[key] = list;
    return list;
  }

  static Future<List<String>> _fetchQenc(String editionId, int surah) async {
    final key = editionId.substring(LibraryConfig.qencPrefix.length);
    final List<String> list;
    final res = await http
        .get(
          Uri.parse(
            '${LibraryConfig.qencApi}/translation/sura/$key/$surah'
            '?without_footnotes_symbols=1',
          ),
        )
        .timeout(const Duration(seconds: 40));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final count = QuranService.isLoaded
        ? QuranService.surah(surah).ayahCount
        : 0;
    list = parseQencSurah(utf8.decode(res.bodyBytes), count);
    if (list.every((e) => e.isEmpty)) throw const HttpException('empty');
    await _qencVersion(key);
    return list;
  }

  /// إصدار QuranEnc اللي انحفظت بيه السورة على الموبايل
  static Future<File> _qencMarkFile(String editionId, int surah) async =>
      File('${(await _dir()).path}/${editionId}_$surah.v');

  static Future<void> _markQenc(String editionId, int surah) async {
    final v =
        qencVersions[editionId.substring(LibraryConfig.qencPrefix.length)];
    if (v == null || v.isEmpty) return;
    try {
      await (await _qencMarkFile(editionId, surah)).writeAsString(v);
    } catch (_) {}
  }

  /// السورة المحفوظة أقدم من آخر إصدار نعرفه؟
  static Future<bool> _qencStale(String editionId, int surah) async {
    final key = editionId.substring(LibraryConfig.qencPrefix.length);
    await _qencVersion(key, offline: true);
    // نتأكد من آخر إصدار بالخلفية (كل ٣٠ يوم)، بدون ما ننتظر النت
    unawaited(_qencVersion(key));
    final v = qencVersions[key];
    if (v == null || v.isEmpty) return false;
    final f = await _qencMarkFile(editionId, surah);
    return !f.existsSync() || f.readAsStringSync().trim() != v;
  }

  /// من QuranEnc.com (المختصر وغيره)
  static bool isQenc(String editionId) =>
      editionId.startsWith(LibraryConfig.qencPrefix);

  /// ملف سورة من QuranEnc: {"result":[{"aya":"1","translation":"..."}]}
  @visibleForTesting
  static List<String> parseQencSurah(String body, int ayahCount) {
    final raw = jsonDecode(body);
    final items = raw is Map ? (raw['result'] as List? ?? const []) : const [];
    final texts = <int, String>{};
    var maxAyah = 0;
    for (final it in items) {
      if (it is! Map) continue;
      final n = int.tryParse('${it['aya']}') ?? 0;
      if (n < 1) continue;
      final t = '${it['translation'] ?? ''}'.trim();
      if (t.isEmpty) continue;
      texts[n] = t;
      if (n > maxAyah) maxAyah = n;
    }
    final len = ayahCount > 0 ? ayahCount : maxAyah;
    return [for (var n = 1; n <= len; n++) texts[n] ?? ''];
  }

  /// رقم الإصدار (شرط من شروط QuranEnc): ينجاب مرة ويتحفظ
  static final Map<String, String> qencVersions = {};

  /// [offline]: نقرا المحفوظ بس بدون نت. القائمة تتحدث كل ٣٠ يوم حتى
  /// نعرف إذا طلع إصدار أحدث.
  static Future<void> _qencVersion(String key, {bool offline = false}) async {
    try {
      final d = (await _dir()).path;
      final f = File('$d/_qenc_versions.json');
      final fi = File('$d/_qenc_info.json');
      if (qencVersions.isEmpty && f.existsSync()) {
        qencVersions.addAll(
          Map<String, String>.from(jsonDecode(await f.readAsString()) as Map),
        );
      }
      if (qencInfo.isEmpty && fi.existsSync()) {
        final m = jsonDecode(await fi.readAsString()) as Map;
        m.forEach(
          (k, v) => qencInfo['$k'] = Map<String, String>.from(v as Map),
        );
      }
      if (offline) return;
      final old =
          f.existsSync() &&
          DateTime.now().difference(f.lastModifiedSync()).inDays >= 30;
      if (qencVersions.containsKey(key) && !old) return;
      final res = await http
          .get(Uri.parse('${LibraryConfig.qencApi}/translations/list/ar'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final list = data is Map ? (data['translations'] as List? ?? []) : [];
      for (final t in list) {
        if (t is Map && t['key'] != null) {
          qencVersions['${t['key']}'] = '${t['version'] ?? ''}';
          qencInfo['${t['key']}'] = {
            'iso': '${t['language_iso_code'] ?? ''}',
            'title': '${t['title'] ?? ''}',
          };
        }
      }
      await f.writeAsString(jsonEncode(qencVersions));
      await fi.writeAsString(jsonEncode(qencInfo));
    } catch (_) {}
  }

  /// لغة كل ترجمة بـ QuranEnc واسمها، من قائمتهم الرسمية نفسها
  static final Map<String, Map<String, String>> qencInfo = {};

  /// نجيب قائمة QuranEnc (مرة كل ٣٠ يوم) حتى نعرف ترجمات المختصر وإصداراتها
  static Future<void> loadQencList() => _qencVersion('arabic_mokhtasar');

  /// ترجمات «المختصر في تفسير القرآن الكريم» بلغة [lang]، مثل ما ينشرها
  /// مركز تفسير ويا QuranEnc (من قائمتهم، بدون تخمين أسماء)
  static List<TextEdition> mukhtasarTranslations(String lang) => [
    for (final e in qencInfo.entries)
      if (e.key.contains('mokhtasar') &&
          e.key != 'arabic_mokhtasar' &&
          e.value['iso'] == lang)
        TextEdition(
          '${LibraryConfig.qencPrefix}${e.key}',
          e.value['title'] ?? e.key,
          e.value['title'] ?? e.key,
          lang,
          LibraryConfig.mukhtasarCredit,
        ),
  ];

  /// سطر المصدر تحت التفسير: الاسم، وبـ QuranEnc رقم الإصدار إذا انعرف
  static String credit(TextEdition e) {
    if (!isQenc(e.id)) return e.author;
    final v = qencVersions[e.id.substring(LibraryConfig.qencPrefix.length)];
    return v == null || v.isEmpty ? e.author : '${e.author}، الإصدار $v';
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
    if (isLibrary(editionId) || isQenc(editionId)) {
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
      final v = File('${dir.path}/${editionId}_$n.v');
      if (v.existsSync()) await v.delete();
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
