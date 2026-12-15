import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/media_config.dart';

/// نوع التلاوة
enum RecitationType { murattal, mujawwad, muallim, other }

/// مصحف صوتي واحد لقارئ (مثلاً: حفص عن عاصم - مرتل)
class Moshaf {
  final int id;
  final String name;
  final String server;
  final Set<int> surahs;
  const Moshaf(this.id, this.name, this.server, this.surahs);

  RecitationType get type {
    if (name.contains('معلم')) return RecitationType.muallim;
    if (name.contains('مجود')) return RecitationType.mujawwad;
    if (name.contains('مرتل')) return RecitationType.murattal;
    return RecitationType.other;
  }

  /// رابط ملف السورة، مثل https://server8.mp3quran.net/afs/001.mp3
  String surahUrl(int surah) {
    final base = server.endsWith('/') ? server : '$server/';
    return '$base${surah.toString().padLeft(3, '0')}.mp3';
  }
}

class Reciter {
  final int id;
  final String name;
  final List<Moshaf> moshafs;
  const Reciter(this.id, this.name, this.moshafs);

  bool get isIraqi => MediaConfig.iraqReciterIds.contains(id);

  bool hasType(RecitationType t) => moshafs.any((m) => m.type == t);

  /// المصحف الافتراضي: حفص المرتل إذا موجود
  Moshaf get defaultMoshaf => moshafs.firstWhere(
    (m) => m.name.contains('حفص') && m.type == RecitationType.murattal,
    orElse: () => moshafs.firstWhere(
      (m) => m.type == RecitationType.murattal,
      orElse: () => moshafs.first,
    ),
  );
}

class LiveStation {
  final int id;
  final String name;
  final String url;
  final bool isVideo;
  const LiveStation(this.id, this.name, this.url, {this.isVideo = false});
}

/// يجيب قوائم القرّاء والإذاعات من mp3quran.net، ويحفظ نسخة على الجهاز
/// حتى تشتغل القوائم حتى لو النت ضعيف.
class MediaApi {
  MediaApi._();

  static List<Reciter>? _reciters;
  static List<LiveStation>? _radios;
  static List<LiveStation>? _tv;

  static Future<Map<String, dynamic>> _getJson(
    String path,
    String cacheName, {
    bool refresh = false,
  }) async {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/$cacheName.json');
    final fresh =
        file.existsSync() &&
        DateTime.now().difference(file.lastModifiedSync()).inDays < 7;
    if (!refresh && fresh) {
      return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    }
    try {
      final res = await http
          .get(Uri.parse('${MediaConfig.mp3QuranApi}$path'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final body = utf8.decode(res.bodyBytes);
      final data = jsonDecode(body) as Map<String, dynamic>;
      await file.writeAsString(body);
      return data;
    } catch (e) {
      debugPrint('media api $path: $e');
      if (file.existsSync()) {
        return jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      }
      rethrow;
    }
  }

  static Future<List<Reciter>> reciters({bool refresh = false}) async {
    if (_reciters != null && !refresh) return _reciters!;
    final data = await _getJson(
      '/reciters?language=ar',
      'reciters',
      refresh: refresh,
    );
    _reciters = parseReciters(data);
    return _reciters!;
  }

  @visibleForTesting
  static List<Reciter> parseReciters(Map<String, dynamic> data) {
    final list = <Reciter>[];
    for (final r in (data['reciters'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(r as Map);
      final moshafs = <Moshaf>[];
      for (final x in (m['moshaf'] as List? ?? const [])) {
        final mm = Map<String, dynamic>.from(x as Map);
        final surahs = '${mm['surah_list'] ?? ''}'
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toSet();
        if (surahs.isEmpty || mm['server'] == null) continue;
        moshafs.add(
          Moshaf(
            (mm['id'] as num).toInt(),
            '${mm['name']}',
            '${mm['server']}',
            surahs,
          ),
        );
      }
      if (moshafs.isEmpty) continue;
      list.add(
        Reciter((m['id'] as num).toInt(), '${m['name']}'.trim(), moshafs),
      );
    }
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  /// القرّاء المشهورين بالترتيب المكتوب بملف الإعدادات
  static List<Reciter> featured(List<Reciter> all) {
    final out = <Reciter>[];
    for (final n in MediaConfig.featuredReciterNames) {
      final key = _norm(n);
      for (final r in all) {
        if (_norm(r.name).contains(key) && !out.contains(r)) {
          out.add(r);
          break;
        }
      }
    }
    return out;
  }

  static List<Reciter> iraqi(List<Reciter> all) {
    final out = <Reciter>[];
    for (final id in MediaConfig.iraqReciterIds) {
      final r = all.where((x) => x.id == id);
      if (r.isNotEmpty) out.add(r.first);
    }
    return out;
  }

  static String _norm(String s) => s
      .replaceAll(' ', '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  static List<Reciter> search(List<Reciter> all, String q) {
    final k = _norm(q.trim());
    if (k.isEmpty) return all;
    return all.where((r) => _norm(r.name).contains(k)).toList();
  }

  static List<LiveStation> searchStations(List<LiveStation> all, String q) {
    final k = _norm(q.trim());
    if (k.isEmpty) return all;
    return all.where((r) => _norm(r.name).contains(k)).toList();
  }

  static Future<List<LiveStation>> radios({bool refresh = false}) async {
    if (_radios != null && !refresh) return _radios!;
    final data = await _getJson(
      '/radios?language=ar',
      'radios',
      refresh: refresh,
    );
    final list = <LiveStation>[];
    for (final r in (data['radios'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(r as Map);
      if (m['url'] == null) continue;
      list.add(
        LiveStation(
          (m['id'] as num).toInt(),
          '${m['name']}'.trim(),
          '${m['url']}',
        ),
      );
    }
    _radios = list;
    return list;
  }

  static Future<List<LiveStation>> liveTv({bool refresh = false}) async {
    if (_tv != null && !refresh) return _tv!;
    final data = await _getJson('/live-tv', 'live_tv', refresh: refresh);
    final list = <LiveStation>[];
    for (final r in (data['livetv'] as List? ?? const [])) {
      final m = Map<String, dynamic>.from(r as Map);
      if (m['url'] == null) continue;
      list.add(
        LiveStation(
          (m['id'] as num).toInt(),
          '${m['name']}'.trim(),
          '${m['url']}',
          isVideo: true,
        ),
      );
    }
    _tv = list;
    return list;
  }
}
