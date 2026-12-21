// «اسمع تلاوتك»: نحفظ صوت جلسة الترتيل بملف WAV على الموبايل نفسه.
// الصوت ما يطلع من الجهاز أبداً، ونخلي آخر ١٠ تلاوات بس.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class VoiceTape {
  VoiceTape._(this.file, this._raf);

  final File file;
  final RandomAccessFile _raf;
  int _bytes = 0;
  bool _closed = false;

  static const int sampleRate = 16000;
  static const int keep = 10;

  /// للفحص: مجلد بدل مجلد التطبيق
  @visibleForTesting
  static Directory? debugDir;

  static Future<Directory> dir() async {
    final base = debugDir ?? await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/tarteel_voice');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  /// يبدي ملف جديد لصفحة؛ الاسم بيه الوقت والصفحة
  static Future<VoiceTape> open(int page, {DateTime? at}) async {
    final d = await dir();
    final t = at ?? DateTime.now();
    final name = '${t.millisecondsSinceEpoch}_p$page.wav';
    final f = File('${d.path}/$name');
    final raf = await f.open(mode: FileMode.write);
    await raf.writeFrom(header(0));
    return VoiceTape._(f, raf);
  }

  int get bytes => _bytes;
  bool get isEmpty => _bytes == 0;

  /// يضيف قطعة صوت (PCM 16 بت، قناة وحدة، ١٦ كيلوهرتز)
  void add(Uint8List pcm) {
    if (_closed || pcm.isEmpty) return;
    _raf.writeFromSync(pcm);
    _bytes += pcm.length;
  }

  /// يسكّر الملف ويكتب حجمه الصحيح. الملف الفارغ ينمسح.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    try {
      await _raf.setPosition(0);
      await _raf.writeFrom(header(_bytes));
      await _raf.close();
    } catch (_) {}
    if (_bytes == 0) {
      try {
        await file.delete();
      } catch (_) {}
    } else {
      await trim();
    }
  }

  /// رأس ملف WAV لـ [dataBytes] بايت صوت
  static Uint8List header(int dataBytes) {
    final b = ByteData(44);
    void str(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        b.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    b.setUint32(4, 36 + dataBytes, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    b.setUint32(16, 16, Endian.little);
    b.setUint16(20, 1, Endian.little); // PCM
    b.setUint16(22, 1, Endian.little); // قناة وحدة
    b.setUint32(24, sampleRate, Endian.little);
    b.setUint32(28, sampleRate * 2, Endian.little);
    b.setUint16(32, 2, Endian.little);
    b.setUint16(34, 16, Endian.little);
    str(36, 'data');
    b.setUint32(40, dataBytes, Endian.little);
    return b.buffer.asUint8List();
  }

  /// التلاوات المحفوظة، الأحدث أول
  static Future<List<File>> list() async {
    final d = await dir();
    final files = d
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.wav'))
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  /// يخلي آخر [keep] تلاوات بس
  static Future<void> trim() async {
    final all = await list();
    for (final f in all.skip(keep)) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  static Future<void> deleteAll() async {
    for (final f in await list()) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }

  /// (وقت التسجيل، الصفحة، الطول) من اسم الملف وحجمه
  static (DateTime, int, Duration) info(File f) {
    final name = f.uri.pathSegments.last.replaceAll('.wav', '');
    final parts = name.split('_p');
    final at = DateTime.fromMillisecondsSinceEpoch(
      int.tryParse(parts.first) ?? 0,
    );
    final page = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final len = f.existsSync() ? f.lengthSync() - 44 : 0;
    return (
      at,
      page,
      Duration(milliseconds: len <= 0 ? 0 : len * 1000 ~/ (sampleRate * 2)),
    );
  }
}
