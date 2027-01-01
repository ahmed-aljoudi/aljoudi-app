import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/ayah_reciters.dart';
import 'player_service.dart';
import 'quran_service.dart';

/// تنزيل جاري: لأي قارئ، شنو ينزل، وكم خلص
class AyahDownload {
  AyahDownload(this.reciterId, this.label, this.total);
  final String reciterId;
  final String label;
  final int total;
  int done = 0;
  int failed = 0;
  bool cancelled = false;
}

/// أصوات القرّاء آية بآية على الجهاز، حتى التلاوة والتكرار يشتغلون بلا نت.
/// المصدر نفسه اللي نسمع منه: cdn.islamic.network (من everyayah). شروطهم
/// تسمح بالتنزيل للاستعمال الشخصي والتعليمي، والحقوق تبقى للقرّاء.
///
/// كل آية ملف: `<المجلد>/<القارئ>/<رقم الآية>.mp3`. ملف ينزل نص ما ينحفظ:
/// يتسمّى `.part` وبعد ما يخلص يتغيّر اسمه.
class AyahAudioStore {
  AyahAudioStore._();

  @visibleForTesting
  static Directory? debugDir;

  @visibleForTesting
  static http.Client Function() clientFactory = http.Client.new;

  static Directory? _root;

  /// اتصال جديد للتنزيل (الاختبار يبدّله)
  static http.Client newClient() => clientFactory();

  /// مجلد الأصوات (ينعرف مرة وحدة عند تشغيل التطبيق)
  static Future<Directory> root() async {
    if (debugDir != null) return debugDir!;
    return _root ??= Directory(
      '${(await getApplicationSupportDirectory()).path}/ayah_audio',
    );
  }

  /// يجهّز المجلد حتى [localFile] تشتغل بدون انتظار
  static Future<void> init() async {
    try {
      final d = await root();
      if (!d.existsSync()) d.createSync(recursive: true);
    } catch (_) {}
  }

  static Directory? get _known => debugDir ?? _root;

  /// ملف الآية إذا نازل (null = مو نازل، فنسمعها من النت)
  static File? localFile(String reciterId, int global) {
    final d = _known;
    if (d == null) return null;
    final f = File('${d.path}/$reciterId/$global.mp3');
    try {
      return f.existsSync() && f.lengthSync() > 0 ? f : null;
    } catch (_) {
      return null;
    }
  }

  /// كم آية من السورة نازلة لهذا القارئ
  static int surahCount(String reciterId, int surah) {
    final d = _known;
    if (d == null) return 0;
    final dir = Directory('${d.path}/$reciterId');
    if (!dir.existsSync()) return 0;
    final base = PlayerService.globalAyah(surah, 0);
    final n = QuranService.surah(surah).ayahCount;
    var c = 0;
    for (var a = 1; a <= n; a++) {
      if (File('${dir.path}/${base + a}.mp3').existsSync()) c++;
    }
    return c;
  }

  /// كل الآيات النازلة وحجمها بالبايت لهذا القارئ
  static (int, int) usage(String reciterId) {
    final d = _known;
    if (d == null) return (0, 0);
    final dir = Directory('${d.path}/$reciterId');
    if (!dir.existsSync()) return (0, 0);
    var n = 0, bytes = 0;
    for (final e in dir.listSync()) {
      if (e is File && e.path.endsWith('.mp3')) {
        n++;
        try {
          bytes += e.lengthSync();
        } catch (_) {}
      }
    }
    return (n, bytes);
  }

  /// التنزيل اللي شغّال هسه (واحد بالمرة)
  static final ValueNotifier<AyahDownload?> current = ValueNotifier(null);

  /// يتغيّر كل ما خلص تنزيل أو انمسح شي، حتى الشاشات تتحدث
  static final ValueNotifier<int> changed = ValueNotifier(0);

  /// ينزّل آيات بالترتيب (٤ بالمرة). يرجّع عدد اللي ما نزلت (٠ = كلها نزلت).
  static Future<int> download(
    AyahReciter reciter,
    List<(int, int)> ayahs, {
    required String label,
    bool saveData = false,
  }) async {
    if (current.value != null) return -1;
    final root0 = await root();
    final dir = Directory('${root0.path}/${reciter.id}');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final todo = [
      for (final (s, a) in ayahs)
        if (localFile(reciter.id, PlayerService.globalAyah(s, a)) == null)
          PlayerService.globalAyah(s, a),
    ];
    final job = AyahDownload(reciter.id, label, todo.length);
    current.value = job;
    final client = clientFactory();
    var i = 0;
    Future<void> worker() async {
      while (!job.cancelled) {
        if (i >= todo.length) return;
        final g = todo[i++];
        final ok = await _one(
          client,
          reciter.url(g, saveData: saveData),
          dir,
          g,
        );
        if (ok) {
          job.done++;
        } else {
          job.failed++;
        }
        current.value = null;
        current.value = job;
      }
    }

    try {
      await Future.wait([for (var w = 0; w < 4; w++) worker()]);
    } finally {
      client.close();
      current.value = null;
      changed.value++;
    }
    return job.cancelled ? -1 : job.failed;
  }

  /// أكبر حجم لصوت آية وحدة (أطول آية أقل من هذا بكثير)
  static const int maxAyahBytes = 20 * 1024 * 1024;

  static Future<bool> _one(
    http.Client client,
    String url,
    Directory dir,
    int g,
  ) async {
    final part = File('${dir.path}/$g.part');
    for (var tryNo = 0; tryNo < 2; tryNo++) {
      try {
        // ١ ك٢ ٢٠٢٧ (فحص): ينكتب للملف وهو ينزل (مو كله بالذاكرة)، وبحد
        // أعلى للحجم، والناقص ينمسح
        final res = await client
            .send(http.Request('GET', Uri.parse(url)))
            .timeout(const Duration(seconds: 40));
        if (res.statusCode != 200 || (res.contentLength ?? 0) > maxAyahBytes) {
          await res.stream.drain<void>().catchError((_) {});
          continue;
        }
        final out = part.openWrite();
        final head = <int>[];
        var n = 0;
        var tooBig = false;
        try {
          await for (final chunk in res.stream.timeout(
            const Duration(seconds: 40),
          )) {
            n += chunk.length;
            if (n > maxAyahBytes) {
              tooBig = true;
              break;
            }
            if (head.length < 3) head.addAll(chunk.take(3 - head.length));
            out.add(chunk);
          }
        } finally {
          await out.close();
        }
        // ملف الصوت لازم يكون mp3 حقيقي، مو صفحة خطأ
        final mp3 =
            !tooBig &&
            n > 1000 &&
            head.length == 3 &&
            ((head[0] == 0x49 && head[1] == 0x44 && head[2] == 0x33) ||
                (head[0] == 0xFF && (head[1] & 0xE0) == 0xE0));
        if (!mp3) {
          if (part.existsSync()) part.deleteSync();
          continue;
        }
        await part.rename('${dir.path}/$g.mp3');
        return true;
      } catch (_) {
        try {
          if (part.existsSync()) part.deleteSync();
        } catch (_) {}
      }
    }
    return false;
  }

  /// ينزّل آية وحدة للتلفون (للحفظ وقت الاستماع). true = صارت بالجهاز
  static Future<bool> saveOne(
    http.Client client,
    AyahReciter reciter,
    int global, {
    bool saveData = false,
  }) async {
    if (localFile(reciter.id, global) != null) return true;
    try {
      final dir = Directory('${(await root()).path}/${reciter.id}');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return await _one(
        client,
        reciter.url(global, saveData: saveData),
        dir,
        global,
      );
    } catch (_) {
      return false;
    }
  }

  /// يوقف التنزيل الجاري (اللي نزل يبقى)
  static void cancel() => current.value?.cancelled = true;

  /// يمسح سورة لهذا القارئ
  static Future<void> deleteSurah(String reciterId, int surah) async {
    final d = await root();
    final base = PlayerService.globalAyah(surah, 0);
    for (var a = 1; a <= QuranService.surah(surah).ayahCount; a++) {
      final f = File('${d.path}/$reciterId/${base + a}.mp3');
      try {
        if (f.existsSync()) f.deleteSync();
      } catch (_) {}
    }
    changed.value++;
  }

  /// يمسح كل أصوات هذا القارئ
  static Future<void> deleteReciter(String reciterId) async {
    final d = Directory('${(await root()).path}/$reciterId');
    try {
      if (d.existsSync()) d.deleteSync(recursive: true);
    } catch (_) {}
    changed.value++;
  }
}
