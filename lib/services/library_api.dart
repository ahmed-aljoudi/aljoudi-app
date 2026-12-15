import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/library_config.dart';
import '../utils/html_text.dart';

/// صفحة من كتاب: نصها، والفصول اللي بيها (روابط لصفحات تحت الكتاب)
class BookPage {
  final String title;
  final String text;
  final List<String> chapters;
  const BookPage(this.title, this.text, this.chapters);

  Map<String, dynamic> toJson() => {
    'title': title,
    'text': text,
    'chapters': chapters,
  };

  factory BookPage.fromJson(Map<String, dynamic> m) => BookPage(
    '${m['title']}',
    '${m['text']}',
    List<String>.from(m['chapters'] as List? ?? const []),
  );
}

/// كتب المكتبة من ويكي مصدر. كل صفحة تنجاب مرة وحدة وتنحفظ،
/// وبعدها تشتغل بدون نت.
class LibraryApi {
  LibraryApi._();

  static final Map<String, BookPage> _memory = {};

  static Future<Directory> _dir(String bookId) async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/library/$bookId');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static String _fileName(String title) =>
      '${base64Url.encode(utf8.encode(title)).replaceAll('=', '')}.json';

  /// يجيب صفحة من الكتاب (من الموبايل لو محفوظة، وإلا من النت)
  static Future<BookPage> page(LibraryBook book, String title) async {
    final key = '${book.id}/$title';
    final m = _memory[key];
    if (m != null) return m;
    final file = File('${(await _dir(book.id)).path}/${_fileName(title)}');
    if (file.existsSync()) {
      try {
        final p = BookPage.fromJson(
          jsonDecode(await file.readAsString()) as Map<String, dynamic>,
        );
        _memory[key] = p;
        return p;
      } catch (_) {}
    }
    final uri = Uri.parse(LibraryConfig.wikiApi).replace(
      queryParameters: {
        'action': 'parse',
        'page': title,
        'prop': 'text',
        'redirects': '1',
        'disableeditsection': '1',
        'format': 'json',
        'formatversion': '2',
      },
    );
    final res = await http
        .get(uri, headers: {'User-Agent': 'Aljoodi/1.0 (free Islamic app)'})
        .timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final p = parsePage(utf8.decode(res.bodyBytes), book.prefix, title);
    await file.writeAsString(jsonEncode(p.toJson()));
    _memory[key] = p;
    return p;
  }

  /// أول صفحة موجودة للكتاب
  static Future<BookPage> first(LibraryBook book) async {
    Object? err;
    for (final t in book.start) {
      try {
        return await page(book, t);
      } catch (e) {
        err = e;
      }
    }
    throw err ?? const HttpException('missing');
  }

  static final _anchor = RegExp(
    r'''<a\b[^>]*href="/wiki/([^"#?]+)(?:#[^"]*)?"[^>]*>[\s\S]*?</a>''',
    caseSensitive: false,
  );

  @visibleForTesting
  static BookPage parsePage(String body, String prefix, String requested) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (data['error'] != null) {
      throw HttpException('${(data['error'] as Map)['code']}');
    }
    final parse = Map<String, dynamic>.from(data['parse'] as Map);
    final title = '${parse['title'] ?? requested}';
    var html = parse['text'];
    if (html is Map) html = html['*'];
    html = '$html';
    final chapters = <String>[];
    // روابط فصول الكتاب تطلع بقائمة الفصول، ونشيلها من النص حتى ما تتكرر
    final text = HtmlText.toText(
      (html as String).replaceAllMapped(_anchor, (m) {
        String t;
        try {
          t = Uri.decodeComponent(m[1]!).replaceAll('_', ' ').trim();
        } catch (_) {
          return m[0]!;
        }
        final inBook = t == prefix || t.startsWith('$prefix/');
        if (!inBook) return m[0]!;
        if (t != title && !chapters.contains(t)) chapters.add(t);
        return '';
      }),
    );
    return BookPage(title, text, chapters);
  }

  /// اسم الفصل للعرض: آخر جزء من العنوان
  static String label(String title) {
    final i = title.lastIndexOf('/');
    return i < 0 ? title : title.substring(i + 1);
  }

  /// ينزّل الكتاب كامل (كل الفصول) حتى يشتغل بدون نت.
  /// يرجع كم صفحة نزلت. [onProgress] يعطي (اللي خلص، اللي لكيناه لحد هسه).
  static Future<int> downloadBook(
    LibraryBook book, {
    void Function(int done, int found)? onProgress,
    bool Function()? cancelled,
    int maxPages = 1500,
  }) async {
    final start = await first(book);
    final seen = <String>{start.title};
    final queue = <String>[...start.chapters];
    seen.addAll(queue);
    var done = 1;
    var failed = 0;
    onProgress?.call(done, seen.length);
    while (queue.isNotEmpty && done < maxPages) {
      if (cancelled?.call() ?? false) break;
      final t = queue.removeAt(0);
      try {
        final p = await page(book, t);
        for (final c in p.chapters) {
          if (seen.add(c)) queue.add(c);
        }
      } catch (_) {
        failed++;
        if (failed > 20) rethrow;
      }
      done++;
      onProgress?.call(done, seen.length);
    }
    await _markDownloaded(book, done);
    return done;
  }

  static Future<void> _markDownloaded(LibraryBook book, int pages) async {
    final d = await _dir(book.id);
    await File('${d.path}/_done').writeAsString('$pages');
  }

  static Future<bool> isDownloaded(LibraryBook book) async {
    final base = await getApplicationSupportDirectory();
    return File('${base.path}/library/${book.id}/_done').existsSync();
  }

  /// حجم الكتاب المحفوظ بالميغا
  static Future<double> sizeMb(LibraryBook book) async {
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/library/${book.id}');
    if (!d.existsSync()) return 0;
    var total = 0;
    for (final f in d.listSync()) {
      if (f is File) total += f.lengthSync();
    }
    return total / (1024 * 1024);
  }

  static Future<void> delete(LibraryBook book) async {
    _memory.removeWhere((k, _) => k.startsWith('${book.id}/'));
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}/library/${book.id}');
    if (d.existsSync()) await d.delete(recursive: true);
  }
}
