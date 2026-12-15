import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'media_api.dart';

/// تنزيل التلاوات للاستماع بدون نت (اختياري، سورة سورة).
/// الملفات تنحفظ داخل التطبيق بس، وتنمسح من الإعدادات أو من صفحة القارئ.
class AudioDownloads {
  AudioDownloads._();

  /// السور اللي دا تنزل هسه ونسبة التنزيل (من ٠ لحد ١)
  static final ValueNotifier<Map<String, double>> progress = ValueNotifier({});

  /// يتغيّر كل ما ينزل أو ينمسح ملف، حتى الشاشات تتحدث
  static final ValueNotifier<int> changed = ValueNotifier(0);

  static String _key(int reciterId, Moshaf m) => '${reciterId}_${m.id}';
  static String progressKey(int reciterId, Moshaf m, int surah) =>
      '${_key(reciterId, m)}_$surah';

  static Future<Directory> _root() async {
    final d = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/recitations',
    );
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static Future<File> _file(int reciterId, Moshaf m, int surah) async {
    final d = Directory('${(await _root()).path}/${_key(reciterId, m)}');
    if (!d.existsSync()) d.createSync(recursive: true);
    return File('${d.path}/${surah.toString().padLeft(3, '0')}.mp3');
  }

  /// السور المنزّلة لهذا القارئ ونوع التلاوة
  static Future<Set<int>> downloaded(int reciterId, Moshaf m) async {
    if (kIsWeb) return {};
    final d = Directory('${(await _root()).path}/${_key(reciterId, m)}');
    if (!d.existsSync()) return {};
    final out = <int>{};
    for (final f in d.listSync()) {
      final name = f.uri.pathSegments.last;
      if (name.endsWith('.mp3')) {
        final n = int.tryParse(name.replaceAll('.mp3', ''));
        if (n != null) out.add(n);
      }
    }
    return out;
  }

  /// مسار الملف إذا منزّل، وإلا null
  static Future<String?> localPath(int reciterId, Moshaf m, int surah) async {
    if (kIsWeb) return null;
    final f = await _file(reciterId, m, surah);
    return f.existsSync() ? f.path : null;
  }

  static Future<void> download(int reciterId, Moshaf m, int surah) async {
    final key = progressKey(reciterId, m, surah);
    if (progress.value.containsKey(key)) return;
    final target = await _file(reciterId, m, surah);
    final part = File('${target.path}.part');
    progress.value = {...progress.value, key: 0};
    final client = http.Client();
    try {
      final res = await client.send(
        http.Request('GET', Uri.parse(m.surahUrl(surah))),
      );
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final total = res.contentLength ?? 0;
      var got = 0;
      final sink = part.openWrite();
      await for (final chunk in res.stream) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0) {
          progress.value = {...progress.value, key: got / total};
        }
      }
      await sink.close();
      await part.rename(target.path);
      changed.value++;
    } finally {
      client.close();
      if (part.existsSync()) part.deleteSync();
      progress.value = {...progress.value}..remove(key);
    }
  }

  static Future<void> delete(int reciterId, Moshaf m, int surah) async {
    final f = await _file(reciterId, m, surah);
    if (f.existsSync()) f.deleteSync();
    changed.value++;
  }

  static Future<double> sizeMb() async {
    if (kIsWeb) return 0;
    var total = 0;
    for (final f in (await _root()).listSync(recursive: true)) {
      if (f is File) total += f.lengthSync();
    }
    return total / (1024 * 1024);
  }

  static Future<void> deleteAll() async {
    final d = await _root();
    if (d.existsSync()) d.deleteSync(recursive: true);
    changed.value++;
  }
}
