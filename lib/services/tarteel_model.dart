import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// نموذج ترتيل للتعرّف على التلاوة على الموبايل نفسه (بدون نت).
///
/// المصدر: نماذج Tarteel AI المفتوحة (whisper-tiny-ar-quran و
/// whisper-base-ar-quran) برخصة Apache-2.0، محوّلة لصيغة whisper.cpp.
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
  });

  /// tiny أو base
  final String id;
  final String file;
  final int bytes;
  final String sha256;

  /// مفتاح الاسم والوصف بالنصوص
  final String nameKey;
  final String hintKey;

  double get megabytes => bytes / 1000000;

  String get url => '${TarteelModels.host}/$file';
}

class TarteelModels {
  TarteelModels._();

  /// مكان الملفات: فرع tarteel-models بمستودع الجودي على GitHub (مفتوح
  /// للكل، وبعيد عن main حتى ما يثقّل البناء). بيه الملفين وملف الرخصة.
  static const host =
      'https://raw.githubusercontent.com/ahmed-aljoudi/aljoudi-app/tarteel-models';

  static const tiny = TarteelModel(
    id: 'tiny',
    file: 'ggml-tarteel-tiny-ar-quran-q8_0.bin',
    bytes: 43537433,
    sha256: 'a462608089cfd8f42bd2c328ecb8f61058c1ad43d18eacff4d659a2df260e1fb',
    nameKey: 'tarteel_tiny',
    hintKey: 'tarteel_tiny_hint',
  );

  static const base = TarteelModel(
    id: 'base',
    file: 'ggml-tarteel-base-ar-quran-q8_0.bin',
    bytes: 81768585,
    sha256: '5b0ebb9d2df64a0b2326c21d2f4a9ffbee4390302f50f474a5811eff7b018f7a',
    nameKey: 'tarteel_base',
    hintKey: 'tarteel_base_hint',
  );

  static const all = [tiny, base];

  static TarteelModel byId(String id) =>
      all.firstWhere((m) => m.id == id, orElse: () => tiny);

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
      final res = await client.send(req);
      if (res.statusCode != 200) return 'net';
      final sink = part.openWrite();
      final digest = _DigestSink();
      final hasher = sha256.startChunkedConversion(digest);
      var got = 0;
      var cancelled = false;
      try {
        await for (final chunk in res.stream) {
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
