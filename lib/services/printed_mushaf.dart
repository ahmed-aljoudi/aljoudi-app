import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// حالة تنزيل صفحات المصحف المطبوع
enum PrintedState {
  /// النسخة ما منزلة من Google Play (نسخة تجربة): الصفحات ما تتوفر
  unavailable,

  /// متوفرة للتنزيل وبعد ما نزلت
  notDownloaded,

  /// تنزل هسه
  downloading,

  /// تنتظر موافقة النزول بالبيانات (مو واي فاي)
  needsConfirm,

  /// التنزيل فشل أو انلغى
  failed,

  /// الصفحات موجودة وجاهزة
  ready,
}

/// صفحات مصحف المدينة المطبوع (مجمع الملك فهد لطباعة المصحف الشريف).
/// تنزل من Google Play بس لمن يختارها، وتنقرا من مجلد على الموبايل.
/// الصفحات صور من ملف المجمع الرسمي نفسه، بدون أي تعديل.
class PrintedMushaf {
  PrintedMushaf._();

  static const MethodChannel _ch = MethodChannel('aljoodi/printed_mushaf');
  static const int pageCount = 604;

  static final ValueNotifier<PrintedState> state = ValueNotifier(
    PrintedState.notDownloaded,
  );

  /// نسبة التنزيل من 0 إلى 1
  static final ValueNotifier<double> progress = ValueNotifier(0);

  /// حجم التنزيل بالبايت (إذا Google Play عطاه)
  static int totalBytes = 0;

  static String? _dir;

  /// للاختبارات: مجلد صفحات جاهز بدل Google Play
  @visibleForTesting
  static String? debugDir;

  static bool get ready => state.value == PrintedState.ready;

  /// ملف صورة الصفحة (1..604)
  static File pageFile(int page) =>
      File('$_dir/mushaf/p${page.toString().padLeft(3, '0')}.webp');

  /// الصفحات كاملة؟ (info.json موجود وعدد الصفحات 604)
  static Future<bool> _complete(String dir) async {
    try {
      final f = File('$dir/mushaf/info.json');
      if (!await f.exists()) return false;
      final info = jsonDecode(await f.readAsString()) as Map;
      if (info['pages'] != pageCount) return false;
      for (final p in [1, 2, 302, 604]) {
        if (!await File(
          '$dir/mushaf/p${p.toString().padLeft(3, '0')}.webp',
        ).exists()) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// نشوف الصفحات نازلة لو لا (أول ما يفتح التطبيق ولما يفتح الاختيار)
  static Future<void> refresh() async {
    final test = debugDir;
    if (test != null) {
      _dir = test;
      state.value = await _complete(test)
          ? PrintedState.ready
          : PrintedState.unavailable;
      return;
    }
    try {
      final path = await _ch.invokeMethod<String>('path');
      if (path != null && await _complete(path)) {
        _dir = path;
        state.value = PrintedState.ready;
        progress.value = 1;
        return;
      }
      await _readState();
    } catch (_) {
      state.value = PrintedState.unavailable;
    }
  }

  static Future<void> _readState() async {
    final m = await _ch.invokeMapMethod<String, dynamic>('state');
    final st = m?['status'] as String? ?? 'none';
    final total = (m?['total'] as num?)?.toInt() ?? 0;
    final done = (m?['done'] as num?)?.toInt() ?? 0;
    if (total > 0) totalBytes = total;
    progress.value = total > 0 ? (done / total).clamp(0.0, 1.0) : 0;
    state.value = switch (st) {
      'none' || 'unknown' => PrintedState.unavailable,
      'pending' || 'downloading' || 'transferring' => PrintedState.downloading,
      'wifi' || 'confirm' => PrintedState.needsConfirm,
      'failed' || 'canceled' => PrintedState.failed,
      // خلص التنزيل: نجيب المجلد
      'completed' => PrintedState.downloading,
      _ => PrintedState.notDownloaded,
    };
    if (st == 'completed') {
      final path = await _ch.invokeMethod<String>('path');
      if (path != null && await _complete(path)) {
        _dir = path;
        state.value = PrintedState.ready;
        progress.value = 1;
      } else {
        state.value = PrintedState.failed;
      }
    }
  }

  static Timer? _poll;

  /// يبدي التنزيل ويتابعه لحد ما يخلص
  static Future<void> download() async {
    if (debugDir != null || ready) return;
    try {
      state.value = PrintedState.downloading;
      final ok = await _ch.invokeMethod<bool>('fetch') ?? false;
      if (!ok) {
        state.value = PrintedState.failed;
        return;
      }
      _poll?.cancel();
      _poll = Timer.periodic(const Duration(milliseconds: 700), (t) async {
        try {
          await _readState();
        } catch (_) {
          state.value = PrintedState.failed;
        }
        final v = state.value;
        if (v == PrintedState.ready || v == PrintedState.failed) t.cancel();
        if (v == PrintedState.needsConfirm) {
          t.cancel();
          final yes = await _ch.invokeMethod<bool>('confirm') ?? false;
          if (yes) {
            await download();
          } else {
            state.value = PrintedState.notDownloaded;
          }
        }
      });
    } catch (_) {
      state.value = PrintedState.failed;
    }
  }

  static Future<void> cancel() async {
    _poll?.cancel();
    try {
      await _ch.invokeMethod('cancel');
    } catch (_) {}
    state.value = PrintedState.notDownloaded;
    progress.value = 0;
  }

  /// يمسح الصفحات من الموبايل (يرجع يقدر ينزلها بعدين)
  static Future<void> remove() async {
    if (debugDir != null) return;
    try {
      await _ch.invokeMethod('remove');
    } catch (_) {}
    _dir = null;
    state.value = PrintedState.notDownloaded;
    progress.value = 0;
  }
}
