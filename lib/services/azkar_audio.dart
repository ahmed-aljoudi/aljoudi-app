import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../data/opendua_data.dart';

/// تسجيلات الأذكار بصوت إنسان (أحمد ٣١ ك١: «الاثنين»):
/// - محمد جمعة (OpenDua، CC BY 4.0): كل ذكر لحاله، نصّه نفس نصّنا.
/// - مشاري العفاسي (IslamHouse، إذن مكتوب ٢٤ ك١): أذكار الصباح وأذكار
///   المساء كاملة كما هي، بلا تقطيع ولا مزج.
/// تنزل عند الطلب بس، وتنحفظ بالجهاز وتشتغل بعدها بدون نت، وتنمسح متى ما يريد.
/// التنزيل لملف .part وبعدين يتسمّى، فما يبقى ملف ناقص.
class AzkarAudio {
  AzkarAudio._();

  static const String afasyMorningUrl =
      'https://d1.islamhouse.com/data/ar/ih_sounds/chain_01/Mishari_Raashid/Azkar_AlSba7_w_AlMsa/ar_1434_Azkar_AlSba7.mp3';
  static const String afasyEveningUrl =
      'https://d1.islamhouse.com/data/ar/ih_sounds/chain_01/Mishari_Raashid/Azkar_AlSba7_w_AlMsa/ar_1434_Azkar_AlMsa.mp3';
  static const String afasyMorningPage =
      'https://islamhouse.com/ar/audios/92368/';
  static const String afasyEveningPage =
      'https://islamhouse.com/ar/audios/327603/';

  /// حجم ملفي العفاسي بالميغا (من صفحة IslamHouse، إصدار ١٤٣٤هـ)
  static const double afasyMorningMb = 31.8;
  static const double afasyEveningMb = 23.0;

  /// نسبة التنزيل لكل ملف (من ٠ لحد ١)
  static final ValueNotifier<Map<String, double>> progress = ValueNotifier({});

  static Future<Directory> _dir(String voice) async {
    final b = await getApplicationSupportDirectory();
    final d = Directory('${b.path}/azkar_audio/$voice');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  static String _name(String url) => url.split('/').last;

  /// الملف المحفوظ إذا موجود
  static Future<File?> saved(String voice, String url) async {
    final f = File('${(await _dir(voice)).path}/${_name(url)}');
    return f.existsSync() ? f : null;
  }

  /// ينزّل الملف ويرجّعه، أو null إذا فشل (بلا نت مثلاً)
  static Future<File?> download(String voice, String url) async {
    final have = await saved(voice, url);
    if (have != null) return have;
    if (progress.value.containsKey(url)) return null;
    progress.value = {...progress.value, url: 0};
    final client = http.Client();
    final dir = await _dir(voice);
    final part = File('${dir.path}/${_name(url)}.part');
    try {
      final req = http.Request('GET', Uri.parse(url))
        ..headers['User-Agent'] = 'Aljoodi/1.0 (free Islamic app)';
      final res = await client.send(req);
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final total = res.contentLength ?? 0;
      var got = 0;
      final sink = part.openWrite();
      await for (final chunk in res.stream) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0) {
          progress.value = {
            ...progress.value,
            url: (got / total).clamp(0, 0.99),
          };
        }
      }
      await sink.close();
      return part.renameSync('${dir.path}/${_name(url)}');
    } catch (e) {
      debugPrint('azkar audio: $e');
      if (part.existsSync()) part.deleteSync();
      return null;
    } finally {
      client.close();
      progress.value = {...progress.value}..remove(url);
    }
  }

  /// حجم المحفوظ من صوت معيّن بالميغا
  static Future<double> savedMb(String voice) async {
    final d = await _dir(voice);
    var bytes = 0;
    for (final f in d.listSync().whereType<File>()) {
      bytes += f.lengthSync();
    }
    return bytes / (1024 * 1024);
  }

  /// يمسح كل المحفوظ من صوت معيّن
  static Future<void> deleteAll(String voice) async {
    final d = await _dir(voice);
    if (d.existsSync()) d.deleteSync(recursive: true);
  }

  /// تسجيل محمد جمعة لنص هذا الذكر، إذا موجود
  static OpenDuaClip? jumahFor(String? text) => openDuaFor(text);
}
