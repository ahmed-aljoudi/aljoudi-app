/// «اختبر تلاوتي» (كان «صحّح تجويدي»): تسمع الآية من الشخص وتطلع ملاحظات لكل كلمة (الحركات،
/// الحروف، المدود، الغنة، القلقلة، الإخفاء والإقلاب والإدغام، الكلمة
/// الساقطة). كله على الموبايل بدون نت، بعد ما ينزل النموذج مرة وحدة.
///
/// النموذج: Tajweed v2 من HisnLabs، رخصة Apache-2.0. أداة للتعلّم
/// والمراجعة، ما تغني عن المعلّم.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../tarteel_model.dart';
import 'hear.dart';
import 'imam.dart';

/// ملفات التصحيح: النموذج وبيانات النص الصوتي للقرآن كله. ينزلن من نفس
/// مكان نماذج الترتيل، وتنفحص بصمتهن قبل الاستعمال.
class TajweedFiles {
  TajweedFiles._();

  static const model = TarteelModel(
    id: 'tajweed',
    file: 'tajweed-v2-int8.onnx',
    bytes: 23173931,
    sha256: '79cca1a2fc7ef81e325a3071a5f26cfec69203ef2c63177549065cdc1022c373',
    nameKey: 'tajweed_check',
    hintKey: 'tajweed_check_hint',
  );

  static const data = TarteelModel(
    id: 'tajweed_data',
    file: 'tajweed_hafs.jsonl.gz',
    bytes: 1547230,
    sha256: 'c4fb58054306ec56f859dc767649f4785531d244cb9617b4a7f116b191d59e53',
    nameKey: 'tajweed_check',
    hintKey: 'tajweed_check_hint',
  );

  static const all = [model, data];

  static double get megabytes => (model.bytes + data.bytes) / 1000000;

  static Future<bool> ready() async =>
      await TarteelModels.isReady(model) && await TarteelModels.isReady(data);

  /// ينزّل الملفين. null إذا نجح، وإلا سبب الفشل مثل نماذج الترتيل.
  static Future<String?> download() async {
    for (final f in all) {
      final r = await TarteelModels.download(f);
      if (r != null) return r;
    }
    return null;
  }

  static Future<void> delete() async {
    await TajweedChecker.release();
    for (final f in all) {
      await TarteelModels.delete(f);
    }
  }
}

/// كلمة من الآية مع ملاحظاتها (رقم الكلمة بالمصحف)
class CheckedWord {
  const CheckedWord(this.index, this.notes, this.madd, {this.stop = false});
  final int index;
  final List<TNote> notes;
  final List<(String, int)> madd;
  final bool stop;

  bool get ok => notes.isEmpty;

  /// غلط واضح (حرف، حركة، كلمة ساقطة)
  bool get jali => notes.any((n) => n.severity == 'jali');
}

class TajweedResult {
  const TajweedResult(this.words, this.heard, {this.silent = false});
  final List<CheckedWord> words;
  final String heard;

  /// ما انسمع شي تقريبًا
  final bool silent;

  int get okCount => words.where((w) => w.ok).length;
}

class TajweedChecker {
  TajweedChecker._();

  static OrtSession? _session;
  static List<String>? _phonemes;
  static (int, List)? _surahCache;
  static List<String> _kinds = const [];
  static List<String> _rules = const [];

  /// للفحص: بدل النموذج (يرجّع logprobs مسطّحة و43 صنف لكل إطار)
  @visibleForTesting
  static Future<List<double>> Function(Float32List mel, int frames)? debugInfer;

  /// للفحص: بيانات آيات بدل الملف
  @visibleForTesting
  static List Function(int surah)? debugSurah;

  static const phonemes = [
    'ء', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص', //
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
    'ا', 'ۦ', 'ۥ', 'َ', 'ُ', 'ِ', '۪', 'ـ', 'ٲ', 'ڇ', 'ں', '۾', 'ۜ', 'ؙ',
  ];

  static Future<void> release() async {
    final s = _session;
    _session = null;
    if (s != null) {
      try {
        await s.close();
      } catch (_) {}
    }
  }

  static Future<List<double>> _infer(Float32List mel, int frames) async {
    final f = debugInfer;
    if (f != null) return f(mel, frames);
    _session ??= await OnnxRuntime().createSession(
      (await TarteelModels.fileOf(TajweedFiles.model)).path,
    );
    final a = await OrtValue.fromList(mel, [1, nMels, frames]);
    final r = await OrtValue.fromList(Int64List.fromList([0]), [1]);
    try {
      final out = await _session!.run({'mel': a, 'riwaya': r});
      final lp = out['logprobs'] ?? out.values.first;
      final flat = await lp.asFlattenedList();
      for (final v in out.values) {
        await v.dispose();
      }
      return [for (final v in flat) (v as num).toDouble()];
    } finally {
      await a.dispose();
      await r.dispose();
    }
  }

  /// النموذج على ميل جاهز (للمتابعة المباشرة بالترتيل)
  static Future<List<double>> inferMel(Float32List mel, int frames) =>
      _infer(mel, frames);

  /// بيانات آية وحدة (الحروف الصوتية لكل كلمة)، null إذا الملف ناقص
  static Future<TajweedAyah?> ayahData(int surah, int ayah) async {
    try {
      final list = await _surah(surah);
      if (ayah < 1 || ayah > list.length) return null;
      return TajweedAyah.fromJson(list[ayah - 1] as List, _kinds, _rules);
    } catch (_) {
      return null;
    }
  }

  /// آيات السورة من ملف البيانات (سطر لكل سورة)
  static Future<List> _surah(int surah) async {
    final d = debugSurah;
    if (d != null) {
      _kinds = const [
        'madd',
        'qalqalah',
        'ikhfa',
        'iqlab',
        'ghunnah',
        'idgham_ghunnah',
        'shadda',
        'idgham',
      ];
      _rules = ['', ...maddRules.keys];
      return d(surah);
    }
    final c = _surahCache;
    if (c != null && c.$1 == surah) return c.$2;
    final path = (await TarteelModels.fileOf(TajweedFiles.data)).path;
    final (meta, list) = await Isolate.run(() {
      final bytes = gzip.decode(File(path).readAsBytesSync());
      var line = 0, start = 0;
      String? meta;
      String? want;
      for (var i = 0; i < bytes.length; i++) {
        if (bytes[i] != 10) continue;
        if (line == 0) meta = utf8.decode(bytes.sublist(start, i));
        if (line == surah) {
          want = utf8.decode(bytes.sublist(start, i));
          break;
        }
        line++;
        start = i + 1;
      }
      return (jsonDecode(meta!) as Map, jsonDecode(want!) as List);
    });
    _kinds = (meta['kinds'] as List).cast<String>();
    _rules = (meta['rules'] as List).cast<String>();
    _surahCache = (surah, list);
    return list;
  }

  /// يقسّم تسجيل أطول من ٢٨ ثانية عند أهدى مكان (نَفَس) قبل الحد
  static List<(int, int)> splitLong(
    Float32List audio, {
    int maxSamples = 28 * sampleRate,
  }) {
    final out = <(int, int)>[];
    var a = 0;
    const win = 320; // ٢٠ جزء من الثانية
    while (audio.length - a > maxSamples) {
      final hi = a + maxSamples;
      final lo = a + maxSamples ~/ 2;
      var best = hi, bestE = double.infinity;
      for (var s = lo; s + win <= hi; s += win) {
        var e = 0.0;
        for (var i = s; i < s + win; i++) {
          e += audio[i] * audio[i];
        }
        if (e <= bestE) {
          bestE = e;
          best = s + win ~/ 2;
        }
      }
      out.add((a, best));
      a = best;
    }
    out.add((a, audio.length));
    return out;
  }

  /// يسمع الآية ويطلع الملاحظات. audio: عيّنات بين -١ و١ (١٦ ألف بالثانية)
  static Future<TajweedResult> check(
    Float32List audio,
    int surah,
    int ayah,
  ) async {
    _phonemes ??= phonemes;
    final text = StringBuffer();
    final probs = <double>[], times = <double>[];
    for (final (a, b) in splitLong(audio)) {
      final part = Float32List.sublistView(audio, a, b);
      final (mel, frames, samples) = await Isolate.run(() => modelInput(part));
      if (frames < 2) continue;
      final lp = await _infer(mel, frames);
      final ph = _phonemes!;
      // النموذج يطلع إطار لكل إطارين من الميل
      final out = lp.length ~/ (ph.length + 1);
      if (out == 0) continue;
      final h = await Isolate.run(() => decodeCtc(lp, out, ph, samples));
      final off = a / sampleRate;
      if (times.isNotEmpty) times.removeLast();
      text.write(h.text);
      probs.addAll(h.probs);
      times.addAll([for (final t in h.times) t + off]);
    }
    final heard = text.toString();
    final list = await _surah(surah);
    final kinds = _kinds, rules = _rules;
    final j = list[ayah - 1] as List;
    final words = await Isolate.run(() {
      final data = TajweedAyah.fromJson(j, kinds, rules);
      if (heard.length < 2) {
        return (data.wordMap, <TWord>[], data.words);
      }
      final ref = recited(data, heard);
      final res = listen(
        ref,
        heard,
        heardProbs: probs,
        minProb: 0.3,
        minProbJali: 0.7,
        heardTimes: times.length == heard.length + 1 ? times : null,
      );
      return (data.wordMap, res, data.words);
    });
    final (map, res, n) = words;
    if (res.isEmpty) {
      return TajweedResult(
        [
          for (var k = 0; k < n; k++)
            CheckedWord(map?[k] ?? k, const [], const []),
        ],
        heard,
        silent: true,
      );
    }
    // كلمة تنعاد بعد وقف: نجمع ملاحظاتها. والمصحف يكتب «لَّوۡمَا» كلمة وحدة
    final by = <int, CheckedWord>{};
    for (final w in res) {
      final i = map?[w.index] ?? w.index;
      final old = by[i];
      by[i] = old == null
          ? CheckedWord(i, [...w.notes], [...w.madd], stop: w.stop)
          : CheckedWord(
              i,
              [...old.notes, ...w.notes],
              [...old.madd, ...w.madd],
              stop: old.stop || w.stop,
            );
    }
    final count = map == null ? n : map.last + 1;
    return TajweedResult([
      for (var k = 0; k < count; k++)
        by[k] ?? CheckedWord(k, const [], const []),
    ], heard);
  }
}
