import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// حالة تنزيل صفحات المصحف المطبوع
enum PrintedState {
  /// ما نقدر ننزلها بهذا الجهاز (مثلاً ما نعرف مجلد التطبيق)
  unavailable,

  /// متوفرة للتنزيل وبعد ما نزلت
  notDownloaded,

  /// تنزل هسه
  downloading,

  /// (ما تنستعمل هسه، باقية حتى الشاشات القديمة تبقى تشتغل)
  needsConfirm,

  /// التنزيل فشل أو انلغى
  failed,

  /// الصفحات موجودة وجاهزة
  ready,
}

/// صفحات مصحف المدينة المطبوع (مجمع الملك فهد لطباعة المصحف الشريف).
///
/// الصفحات صور من ملف المجمع الرسمي نفسه بدون أي تعديل، محفوظة على GitHub
/// (ملفات إصدار مستودع الجودي). التطبيق ينزّلها بس لمن المستخدم يختار تنزيلها،
/// ويتأكد من بصمة (SHA-256) كل صفحة من القائمة اللي جوه التطبيق، فأي صفحة
/// مو مطابقة تنرفض. ما ينزل شي عند فتح التطبيق، والتطبيق يشتغل عادي بدونها.
class PrintedMushaf {
  PrintedMushaf._();

  static const int pageCount = 604;

  /// مكان الصفحات على الإنترنت
  static const String baseUrl =
      'https://github.com/ahmed-aljoudi/aljoudi-app/releases/download';

  static const String _manifestAsset =
      'assets/data/printed_mushaf_manifest.json';

  static final ValueNotifier<PrintedState> state = ValueNotifier(
    PrintedState.notDownloaded,
  );

  /// نسبة التنزيل من 0 إلى 1
  static final ValueNotifier<double> progress = ValueNotifier(0);

  /// حجم التنزيل بالبايت (من القائمة)
  static int totalBytes = 0;

  static String? _dir;

  /// للاختبارات: مجلد صفحات جاهز بدل الإنترنت
  @visibleForTesting
  static String? debugDir;

  /// للاختبارات: بدل الإنترنت
  @visibleForTesting
  static http.Client? debugClient;

  /// للاختبارات: بدل مجلد التطبيق
  @visibleForTesting
  static String? debugStoreDir;

  static bool get ready => state.value == PrintedState.ready;

  static String _name(int page) => 'p${page.toString().padLeft(3, '0')}.webp';

  /// ملف صورة الصفحة (1..604)
  static File pageFile(int page) => File('$_dir/mushaf/${_name(page)}');

  static _Manifest? _manifest;

  /// للاختبارات: قائمة بصمات بدل اللي جوه التطبيق (null يرجّع الأصلية)
  @visibleForTesting
  static void debugSetManifest(
    Map<String, String>? sha, {
    String tag = 'test',
  }) {
    _manifest = sha == null
        ? null
        : _Manifest(version: 1, tag: tag, bytes: 0, sha: sha);
  }

  static Future<_Manifest> _loadManifest() async {
    final m = _manifest;
    if (m != null) return m;
    final raw = jsonDecode(await rootBundle.loadString(_manifestAsset)) as Map;
    final out = _Manifest(
      version: (raw['version'] as num).toInt(),
      tag: raw['tag'] as String,
      bytes: (raw['bytes'] as num).toInt(),
      sha: {
        for (final e in (raw['sha256'] as Map).entries)
          e.key as String: e.value as String,
      },
    );
    _manifest = out;
    totalBytes = out.bytes;
    return out;
  }

  static Future<String?> _store() async {
    final t = debugStoreDir;
    if (t != null) return t;
    try {
      return (await getApplicationSupportDirectory()).path;
    } catch (_) {
      return null;
    }
  }

  /// الصفحات كاملة؟ (info.json بنفس نسخة القائمة، و604 صفحة)
  static Future<bool> _complete(String dir, {int? version}) async {
    try {
      final f = File('$dir/mushaf/info.json');
      if (!await f.exists()) return false;
      final info = jsonDecode(await f.readAsString()) as Map;
      if (info['pages'] != pageCount) return false;
      if (version != null && info['version'] != version) return false;
      for (final p in [1, 2, 302, 604]) {
        if (!await File('$dir/mushaf/${_name(p)}').exists()) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// نشوف الصفحات نازلة لو لا (لما يفتح الاختيار أو المصحف، مو عند فتح التطبيق)
  static Future<void> refresh() async {
    if (_running) return;
    final test = debugDir;
    if (test != null) {
      _dir = test;
      state.value = await _complete(test)
          ? PrintedState.ready
          : PrintedState.unavailable;
      return;
    }
    try {
      final m = await _loadManifest();
      final root = await _store();
      if (root == null) {
        state.value = PrintedState.unavailable;
        return;
      }
      if (await _complete(root, version: m.version)) {
        _dir = root;
        state.value = PrintedState.ready;
        progress.value = 1;
      } else if (!await _online(m)) {
        // الصفحات بعدها مو مرفوعة (أو ماكو نت): نكول «قريباً» بدل زر يفشل.
        // أول ما تنرفع، الزر يطلع وحده بدون تحديث للتطبيق.
        state.value = PrintedState.unavailable;
      } else if (state.value != PrintedState.failed) {
        state.value = PrintedState.notDownloaded;
      }
    } catch (_) {
      state.value = PrintedState.unavailable;
    }
  }

  /// الصفحات موجودة على الإنترنت؟ (نسأل عن أول صفحة بس)
  static Future<bool> _online(_Manifest m) async {
    final client = debugClient ?? http.Client();
    try {
      final r = await client
          .head(Uri.parse('$baseUrl/${m.tag}/${_name(1)}'))
          .timeout(const Duration(seconds: 8));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      if (debugClient == null) client.close();
    }
  }

  static bool _running = false;
  static bool _cancel = false;

  /// ينزّل الصفحات (يكمل من وين وقف إذا انقطع)، وكل صفحة تتأكد بصمتها
  static Future<void> download() async {
    if (debugDir != null || ready || _running) return;
    _running = true;
    _cancel = false;
    state.value = PrintedState.downloading;
    final client = debugClient ?? http.Client();
    try {
      final m = await _loadManifest();
      final root = await _store();
      if (root == null) throw StateError('no dir');
      final dir = Directory('$root/mushaf');
      await dir.create(recursive: true);
      // صفحات قديمة من نسخة ثانية: ما نعتمدها
      final info = File('${dir.path}/info.json');
      if (await info.exists()) await info.delete();

      final pages = List.generate(pageCount, (i) => i + 1);
      var done = 0;
      progress.value = 0;
      var next = 0;
      Future<void> worker() async {
        while (!_cancel && next < pages.length) {
          final page = pages[next++];
          await _fetchPage(client, m, dir.path, page);
          done++;
          progress.value = done / pageCount;
        }
      }

      await Future.wait([for (var i = 0; i < 4; i++) worker()]);
      if (_cancel) throw const _Cancelled();
      await info.writeAsString(
        jsonEncode({
          'pages': pageCount,
          'version': m.version,
          'source': 'KFGQPC Madinah Mushaf (Hafs) 1441',
        }),
      );
      _dir = root;
      progress.value = 1;
      state.value = PrintedState.ready;
    } on _Cancelled {
      state.value = PrintedState.notDownloaded;
      progress.value = 0;
    } catch (_) {
      state.value = _cancel ? PrintedState.notDownloaded : PrintedState.failed;
    } finally {
      if (debugClient == null) client.close();
      _running = false;
    }
  }

  static Future<void> _fetchPage(
    http.Client client,
    _Manifest m,
    String dir,
    int page,
  ) async {
    final name = _name(page);
    final want = m.sha[name];
    if (want == null) throw StateError('no hash $name');
    final file = File('$dir/$name');
    // نازلة قبل وسليمة: ما ننزلها مرة ثانية
    if (await file.exists()) {
      if (sha256.convert(await file.readAsBytes()).toString() == want) return;
      await file.delete();
    }
    Object? last;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (_cancel) throw const _Cancelled();
      try {
        final r = await client
            .get(Uri.parse('$baseUrl/${m.tag}/$name'))
            .timeout(const Duration(seconds: 60));
        if (r.statusCode != 200) throw HttpException('${r.statusCode}');
        final bytes = r.bodyBytes;
        if (sha256.convert(bytes).toString() != want) {
          throw const FormatException('sha256');
        }
        final part = File('$dir/$name.part');
        await part.writeAsBytes(bytes, flush: true);
        await part.rename(file.path);
        return;
      } catch (e) {
        last = e;
        await Future<void>.delayed(Duration(seconds: 2 * (attempt + 1)));
      }
    }
    throw last ?? StateError('download $name');
  }

  static Future<void> cancel() async {
    _cancel = true;
    state.value = PrintedState.notDownloaded;
    progress.value = 0;
  }

  /// يمسح الصفحات من الموبايل (يرجع يقدر ينزلها بعدين)
  static Future<void> remove() async {
    if (debugDir != null) return;
    _cancel = true;
    try {
      final root = await _store();
      if (root != null) {
        final dir = Directory('$root/mushaf');
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    } catch (_) {}
    _dir = null;
    state.value = PrintedState.notDownloaded;
    progress.value = 0;
  }
}

class _Manifest {
  const _Manifest({
    required this.version,
    required this.tag,
    required this.bytes,
    required this.sha,
  });
  final int version;
  final String tag;
  final int bytes;
  final Map<String, String> sha;
}

class _Cancelled implements Exception {
  const _Cancelled();
}
