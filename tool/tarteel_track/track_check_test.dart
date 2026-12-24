// فحص المتابعة المباشرة بالترتيل على تسجيلات حقيقية، بالنموذج الحقيقي
// (يشتغل عن طريق بايثون onnxruntime بهالجهاز). نفس حالات eval3.py:
//   flutter test tool/tarteel_track/track_check_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/services/tajweed_check/hear.dart';
import 'package:aljoodi/services/tajweed_check/tajweed_checker.dart';
import 'package:aljoodi/services/tarteel_track.dart';
import 'package:flutter_test/flutter_test.dart';

const _data = '/home/user/scratch/tjgen/tajweed_hafs.jsonl.gz';
const _m = '/mnt/project-files/الجودي/نموذج_تجويد';

List<String>? _lines;
List<TrackWord> wordsOf(List<(int, int)> refs) {
  _lines ??= utf8
      .decode(gzip.decode(File(_data).readAsBytesSync()))
      .split('\n');
  final out = <TrackWord>[];
  for (final (s, a) in refs) {
    final j = (jsonDecode(_lines![s]) as List)[a - 1] as List;
    final full = j[0] as List;
    final ph = full[0] as String;
    final spans = full[1] as List;
    for (var w = 0; w < spans.length; w++) {
      final sp = spans[w] as List;
      final labels = [
        for (final ch in ph.substring(sp[0] as int, sp[1] as int).split(''))
          TajweedChecker.phonemes.indexOf(ch) + 1,
      ];
      expect(labels.contains(0), isFalse, reason: '$s:$a');
      out.add(TrackWord(out.length, labels, ayahStart: w == 0));
    }
  }
  return out;
}

Float32List wav(String p) {
  final b = File(p).readAsBytesSync();
  var o = 12;
  final d = ByteData.sublistView(b);
  while (String.fromCharCodes(b.sublist(o, o + 4)) != 'data') {
    o += 8 + d.getUint32(o + 4, Endian.little);
  }
  final n = d.getUint32(o + 4, Endian.little) ~/ 2;
  return Float32List.fromList([
    for (var i = 0; i < n; i++)
      d.getInt16(o + 8 + i * 2, Endian.little) / 32768,
  ]);
}

late Process _py;
late Stream<List<int>> _out;
final _buf = <int>[];
StreamIterator<List<int>>? _it;
Future<List<double>> infer(Float32List mel, int frames) async {
  final h = ByteData(4)..setInt32(0, frames, Endian.little);
  _py.stdin.add(h.buffer.asUint8List());
  _py.stdin.add(mel.buffer.asUint8List(mel.offsetInBytes, mel.lengthInBytes));
  await _py.stdin.flush();
  Future<void> need(int n) async {
    while (_buf.length < n) {
      await _it!.moveNext();
      _buf.addAll(_it!.current);
    }
  }

  await need(4);
  final cnt = ByteData.sublistView(
    Uint8List.fromList(_buf.sublist(0, 4)),
  ).getInt32(0, Endian.little);
  await need(4 + cnt * 4);
  final f = Uint8List.fromList(
    _buf.sublist(4, 4 + cnt * 4),
  ).buffer.asFloat32List();
  _buf.removeRange(0, 4 + cnt * 4);
  return [for (final v in f) v.toDouble()];
}

Future<Map<String, Object>> track(Float32List a, List<(int, int)> refs) async {
  final words = wordsOf(refs);
  final t = LiveTracker(words, infer: infer);
  const hop = 5120; // 0.32 ثانية
  final erred = <int>[], review = <int>[], wrong = <int>[];
  final emit = <int, double>{};
  for (var i = 0; i < a.length; i += hop) {
    t.add(Float32List.sublistView(a, i, (i + hop).clamp(0, a.length)));
    final last = i + hop >= a.length;
    final r = await t.step(flush: last);
    for (final h in r.hits) {
      emit[h.index] = t.heardSeconds;
      if (h.erred) {
        erred.add(h.index);
      } else if (h.score < trackReview) {
        review.add(h.index);
      }
    }
    if (r.wrongAt != null) wrong.add(r.wrongAt!);
  }
  return {
    'n': words.length,
    'confirmed': t.confirmed,
    'erred': erred,
    'review': review,
    'wrong': wrong,
    'emit': emit,
  };
}

void main() {
  setUpAll(() async {
    _py = await Process.start('python3', ['/home/user/exp/lpserver.py']);
    _out = _py.stdout;
    _it = StreamIterator(_out);
    _py.stderr.transform(utf8.decoder).listen(stderr.write);
  });
  tearDownAll(() => _py.kill());

  final clean = '$_m/test_ghafir26/ghafir26_clean_29.5-48.6s.wav';
  Float32List cut() {
    final c = wav(clean);
    return Float32List.fromList([
      ...c.sublist(0, (3.78 * sampleRate).round()),
      ...c.sublist((4.55 * sampleRate).round()),
    ]);
  }

  Float32List repeat() {
    final c = wav(clean);
    return Float32List.fromList([
      ...c.sublist(0, (5.4 * sampleRate).round()),
      ...Float32List(sampleRate),
      ...c.sublist(3 * sampleRate),
    ]);
  }

  final cases = <(String, Float32List Function(), List<(int, int)>)>[
    ('ghafir', () => wav(clean), [(40, 26)]),
    (
      'infitar',
      () => wav('/home/user/exp/wav/130ab9db.wav'),
      [for (var a = 1; a <= 10; a++) (82, a)],
    ),
    ('tawba2', () => wav('/home/user/exp/wav/572ac9a2.wav'), [(9, 2)]),
    ('cut', cut, [(40, 26)]),
    ('wrong_ayah', () => wav(clean), [(40, 27)]),
    ('repeat', repeat, [(40, 26)]),
    (
      'mixed',
      () => wav('$_m/test_ghafir26/ghafir26_mixed_59.8-84.2s.wav'),
      [(40, 26)],
    ),
  ];
  for (final (name, audio, refs) in cases) {
    test(name, () async {
      final sw = Stopwatch()..start();
      final r = await track(audio(), refs);
      // ignore: avoid_print
      print(
        '== $name: ${r['confirmed']}/${r['n']} | erred ${r['erred']} | '
        'review ${r['review']} | wrong ${r['wrong']} | ${sw.elapsed.inSeconds}s',
      );
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
