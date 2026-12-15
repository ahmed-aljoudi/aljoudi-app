import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// قسم من أقسام موسوعة الأحاديث
class HadithCategory {
  final String id;
  final String title;
  final int count;
  final String? parentId;
  const HadithCategory(this.id, this.title, this.count, this.parentId);

  factory HadithCategory.fromJson(Map<String, dynamic> m) => HadithCategory(
    '${m['id']}',
    '${m['title'] ?? ''}'.trim(),
    int.tryParse('${m['hadeeths_count'] ?? 0}') ?? 0,
    m['parent_id'] == null ? null : '${m['parent_id']}',
  );
}

class HadithSummary {
  final String id;
  final String title;
  const HadithSummary(this.id, this.title);
}

class HadithPage {
  final List<HadithSummary> items;
  final int page;
  final int lastPage;
  const HadithPage(this.items, this.page, this.lastPage);
}

class WordMeaning {
  final String word, meaning;
  const WordMeaning(this.word, this.meaning);
}

/// حديث كامل ويا الشرح والفوائد ومعاني الكلمات
class HadithDetail {
  final String id, title, text, textAr, attribution, grade, explanation;
  final String reference;
  final List<String> hints;
  final List<WordMeaning> words;
  const HadithDetail({
    required this.id,
    required this.title,
    required this.text,
    required this.textAr,
    required this.attribution,
    required this.grade,
    required this.explanation,
    required this.reference,
    required this.hints,
    required this.words,
  });

  factory HadithDetail.fromJson(Map<String, dynamic> m) {
    String s(String k) => '${m[k] ?? ''}'.trim();
    List<String> list(String k) => (m[k] is List)
        ? [
            for (final x in m[k] as List) '$x'.trim(),
          ].where((e) => e.isNotEmpty).toList()
        : const [];
    final words = <WordMeaning>[];
    final raw = m['words_meanings'] ?? m['words_meanings_ar'];
    if (raw is List) {
      for (final w in raw) {
        if (w is Map) {
          final word = '${w['word'] ?? ''}'.trim();
          final meaning = '${w['meaning'] ?? ''}'.trim();
          if (word.isNotEmpty) words.add(WordMeaning(word, meaning));
        }
      }
    }
    final text = s('hadeeth');
    return HadithDetail(
      id: s('id'),
      title: s('title'),
      text: text,
      textAr: m.containsKey('hadeeth_ar') ? s('hadeeth_ar') : text,
      attribution: s('attribution'),
      grade: s('grade'),
      explanation: s('explanation'),
      reference: s('reference'),
      hints: list('hints'),
      words: words,
    );
  }
}

/// موسوعة الأحاديث النبوية (HadeethEnc.com): أحاديث مختارة ويا الدرجة والشرح،
/// بأكثر من ٧٠ لغة. اللي ينفتح ينحفظ على الجهاز ويشتغل بعدين بدون نت.
class HadithApi {
  HadithApi._();

  static const base = 'https://hadeethenc.com/api/v1';
  static const source = 'HadeethEnc.com';

  static const Set<String> _langs = {
    'ar',
    'en',
    'ur',
    'es',
    'id',
    'ug',
    'bn',
    'fr',
    'tr',
    'ru',
    'bs',
    'si',
    'hi',
    'zh',
    'fa',
    'vi',
    'tl',
    'ku',
    'ha',
    'pt',
    'ml',
    'te',
    'sw',
    'ta',
    'my',
    'th',
    'de',
    'ja',
    'ps',
    'as',
    'sq',
    'sv',
    'am',
    'nl',
    'gu',
    'ky',
    'ne',
    'yo',
    'lt',
    'prs',
    'sr',
    'so',
    'tg',
    'rw',
    'ro',
    'hu',
    'cs',
    'mg',
    'it',
    'om',
    'kn',
    'wo',
    'bg',
    'az',
    'el',
    'uz',
    'uk',
    'ka',
    'ln',
    'mk',
    'km',
    'pa',
    'mr',
    'da',
    'kmr',
    'ms',
  };

  /// لغة الموسوعة المناسبة للغة الواجهة
  static String langFor(String uiLang) {
    if (uiLang == 'ckb') return 'ku';
    return _langs.contains(uiLang) ? uiLang : 'en';
  }

  static Future<Directory> _dir() async {
    final b = await getApplicationSupportDirectory();
    final d = Directory('${b.path}/hadith');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static final Map<String, Object?> _memory = {};

  /// يجيب الرابط من الذاكرة أو الجهاز، وإذا ما موجود من النت ويحفظه
  static Future<Object?> _get(String path) async {
    if (_memory.containsKey(path)) return _memory[path];
    final name = path.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
    final file = File('${(await _dir()).path}/$name.json');
    if (file.existsSync()) {
      try {
        final v = jsonDecode(await file.readAsString());
        _memory[path] = v;
        return v;
      } catch (_) {}
    }
    final res = await http
        .get(Uri.parse('$base/$path'))
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final body = utf8.decode(res.bodyBytes);
    final v = jsonDecode(body);
    await file.writeAsString(body);
    _memory[path] = v;
    return v;
  }

  /// كل الأقسام (الرئيسية والفرعية)
  static Future<List<HadithCategory>> categories(String lang) async =>
      parseCategories(await _get('categories/list/?language=$lang'));

  static Future<HadithPage> list(
    String lang,
    String categoryId,
    int page,
  ) async => parseList(
    await _get(
      'hadeeths/list/?language=$lang&category_id=$categoryId&page=$page&per_page=20',
    ),
  );

  static Future<HadithDetail> one(String lang, String id) async {
    final v = await _get('hadeeths/one/?language=$lang&id=$id');
    return HadithDetail.fromJson(Map<String, dynamic>.from(v as Map));
  }

  @visibleForTesting
  static List<HadithCategory> parseCategories(Object? v) => [
    for (final m in (v as List? ?? const []))
      if (m is Map) HadithCategory.fromJson(Map<String, dynamic>.from(m)),
  ];

  @visibleForTesting
  static HadithPage parseList(Object? v) {
    final m = Map<String, dynamic>.from(v as Map);
    final meta = Map<String, dynamic>.from((m['meta'] ?? const {}) as Map);
    return HadithPage(
      [
        for (final x in (m['data'] as List? ?? const []))
          if (x is Map)
            HadithSummary('${x['id']}', '${x['title'] ?? ''}'.trim()),
      ],
      int.tryParse('${meta['current_page'] ?? 1}') ?? 1,
      int.tryParse('${meta['last_page'] ?? 1}') ?? 1,
    );
  }

  /// حجم المحفوظ ومسحه
  static Future<double> cacheSizeMb() async {
    var total = 0;
    final d = await _dir();
    for (final f in d.listSync()) {
      if (f is File) total += f.lengthSync();
    }
    return total / (1024 * 1024);
  }

  static Future<void> clearCache() async {
    _memory.clear();
    final d = await _dir();
    if (d.existsSync()) d.deleteSync(recursive: true);
  }
}
