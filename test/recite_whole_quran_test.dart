import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/screens/quran/hifz_screen.dart' show hifzWords;
import 'package:aljoodi/services/recite_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

/// نقرأ كل القرآن بالنص الإملائي (مثل ما يكتبه التعرّف على الكلام تقريباً)
/// ونتأكد إنه يطابق رسم المصحف اللي نعرضه بالتسميع.
void main() {
  test('كل آيات القرآن تطابق لما تنقرأ صح', () {
    final simple = jsonDecode(
      File('assets/data/quran.json').readAsStringSync(),
    );
    final hafs = File('assets/data/quran_hafs.txt').readAsLinesSync();
    var i = 0, ok = 0, total = 0;
    final bad = <String>[];
    for (final s in simple['surahs'] as List) {
      final verses = (s['verses'] as List).cast<String>();
      for (var a = 0; a < verses.length; a++, i++) {
        var plain = verses[a];
        // التعرّف على الكلام يطلّع بدون تشكيل
        plain = plain.replaceAll(
          RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
          '',
        );
        final n = s['n'] as int;
        if (a == 0 &&
            n != 1 &&
            n != 9 &&
            plain.startsWith('بسم الله الرحمن الرحيم')) {
          plain = plain.substring('بسم الله الرحمن الرحيم'.length).trim();
        }
        final words = hifzWords(hafs[i]);
        final r = matchRecitation(words, plain, allowBasmala: false);
        total++;
        if (r.matched == words.length && r.wrong == 0) {
          ok++;
        } else if (bad.length < 15) {
          bad.add(
            '$n:${a + 1} ${r.matched}/${words.length} -> ${words.length > r.matched ? words[r.matched] : ''} | $plain',
          );
        }
      }
    }
    // ignore: avoid_print
    print('$ok / $total\n${bad.join('\n')}');
    expect(ok / total, greaterThan(0.99));
  });
}
