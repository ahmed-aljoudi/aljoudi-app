import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// نموذج ترتيل للتعرّف على التلاوة على الموبايل نفسه (بدون نت).
///
/// من ١.١٥.٠: نموذج quran-asr-tiny (رخصة MIT، Abdou على Hugging Face)،
/// بدل نماذج Tarteel القديمة (صفحتها كتبت إنها قديمة ومؤرشفة وما توصي بيها).
/// أخف (١٩ ميغا) وأسرع، وما يزيد كلمات ما انقرت (أحمد ٢٦ ك١ البند ١: «بدّله»).
/// الملف ما ينحط بالتطبيق: ينزل مرة وحدة إذا الشخص اختاره، ويتأكد من
/// بصمته (sha256) قبل ما يشتغل.
class TarteelModel {
  const TarteelModel({
    required this.id,
    required this.file,
    required this.bytes,
    required this.sha256,
    required this.nameKey,
    required this.hintKey,
    this.directUrl,
  });

  /// رابط ثابت للملف (بنسخة محددة) بدل مجلدنا على GitHub
  final String? directUrl;

  /// tiny أو base
  final String id;
  final String file;
  final int bytes;
  final String sha256;

  /// مفتاح الاسم والوصف بالنصوص
  final String nameKey;
  final String hintKey;

  double get megabytes => bytes / 1000000;

  String get url => directUrl ?? '${TarteelModels.host}/$file';
}

class TarteelModels {
  TarteelModels._();

  /// مكان الملفات: فرع tarteel-models بمستودع الجودي على GitHub (مفتوح
  /// للكل، وبعيد عن main حتى ما يثقّل البناء). بيه الملفين وملف الرخصة.
  static const host =
      'https://raw.githubusercontent.com/ahmed-aljoudi/aljoudi-app/tarteel-models';

  /// النموذج بنسخة ثابتة (commit) من صفحته، حتى الملف ما يتغير بدون علمنا
  static const asr = TarteelModel(
    id: 'asr',
    file: 'quran-asr-tiny.int8.onnx',
    bytes: 18850806,
    sha256: '58de6db034bb4f6516b3bc1c68e7a0ac4e77abffe603a550ee87b39dcd0c7ac6',
    nameKey: 'tarteel_asr',
    hintKey: 'tarteel_asr_hint',
    directUrl:
        'https://huggingface.co/Abdou/quran-asr-tiny/resolve/'
        'a291b33fd5a31cc4f212363ee1ba2d56d9710b49/model.int8.onnx',
  );

  static const all = [asr];

  static TarteelModel byId(String id) => asr;

  /// ملفات نماذج Tarteel القديمة (٤٣ و٨٢ ميغا): نمسحها حتى ترجع المساحة
  static const oldFiles = [
    'ggml-tarteel-tiny-ar-quran-q8_0.bin',
    'ggml-tarteel-base-ar-quran-q8_0.bin',
  ];

  static Future<void> purgeOld() async {
    try {
      final d = await _dir();
      for (final n in oldFiles) {
        final f = File('${d.path}/$n');
        if (f.existsSync()) await f.delete();
      }
    } catch (_) {}
  }

  /// للفحص: مجلد بدل مجلد التطبيق
  @visibleForTesting
  static Directory? debugDir;

  static Future<Directory> _dir() async {
    final d =
        debugDir ??
        Directory('${(await getApplicationSupportDirectory()).path}/tarteel');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static Future<File> fileOf(TarteelModel m) async =>
      File('${(await _dir()).path}/${m.file}');

  /// الملف نازل وكامل (الحجم مضبوط). البصمة تنفحص وقت التنزيل.
  static Future<bool> isReady(TarteelModel m) async {
    final f = await fileOf(m);
    return f.existsSync() && f.lengthSync() == m.bytes;
  }

  /// مسار الملف إذا نازل، وإلا null
  static Future<String?> pathIfReady(TarteelModel m) async =>
      await isReady(m) ? (await fileOf(m)).path : null;

  /// النموذج اللي دا ينزل هسه ونسبته (٠ لحد ١)
  static final ValueNotifier<Map<String, double>> progress = ValueNotifier({});

  static final Map<String, bool> _cancel = {};

  static void cancel(TarteelModel m) => _cancel[m.id] = true;

  /// للفحص: عميل http بديل
  @visibleForTesting
  static http.Client Function() clientFactory = http.Client.new;

  /// ينزّل النموذج ويتأكد من بصمته. يرجّع null إذا نجح، أو سبب الفشل:
  /// 'net' (النت أو الموقع)، 'check' (البصمة ما طابقت)، 'cancel'.
  static Future<String?> download(TarteelModel m) async {
    if (progress.value.containsKey(m.id)) return null;
    if (await isReady(m)) return null;
    _cancel[m.id] = false;
    progress.value = {...progress.value, m.id: 0};
    final client = clientFactory();
    final dest = await fileOf(m);
    final part = File('${dest.path}.part');
    try {
      final req = http.Request('GET', Uri.parse(m.url))
        ..headers['User-Agent'] = 'Aljoodi/1.0 (free Islamic app)';
      final res = await client.send(req).timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) return 'net';
      final sink = part.openWrite();
      final digest = _DigestSink();
      final hasher = sha256.startChunkedConversion(digest);
      var got = 0;
      var cancelled = false;
      try {
        // إذا سكت النت ٣٠ ثانية نوقف (بدل ما يبقى معلّق)
        await for (final chunk in res.stream.timeout(
          const Duration(seconds: 30),
        )) {
          if (_cancel[m.id] == true) {
            cancelled = true;
            break;
          }
          sink.add(chunk);
          hasher.add(chunk);
          got += chunk.length;
          progress.value = {
            ...progress.value,
            m.id: (got / m.bytes).clamp(0, 0.99),
          };
        }
      } finally {
        await sink.close();
        hasher.close();
      }
      if (cancelled) return 'cancel';
      if (got != m.bytes || digest.value.toString() != m.sha256) {
        return 'check';
      }
      if (dest.existsSync()) dest.deleteSync();
      part.renameSync(dest.path);
      return null;
    } catch (e) {
      debugPrint('tarteel download: $e');
      return 'net';
    } finally {
      client.close();
      if (part.existsSync()) part.deleteSync();
      progress.value = {...progress.value}..remove(m.id);
      _cancel.remove(m.id);
    }
  }

  /// يمسح ملف النموذج من الموبايل
  static Future<void> delete(TarteelModel m) async {
    final f = await fileOf(m);
    if (f.existsSync()) f.deleteSync();
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}
