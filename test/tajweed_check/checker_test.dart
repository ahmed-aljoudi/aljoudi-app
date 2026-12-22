import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/services/tajweed_check/tajweed_checker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fx =
      jsonDecode(
            utf8.decode(
              gzip.decode(
                File(
                  'test/tajweed_check/fixtures/tajweed_ghafir26.json.gz',
                ).readAsBytesSync(),
              ),
            ),
          )
          as Map<String, dynamic>;
  final cases = {
    for (final c in (fx['cases'] as List).cast<Map>()) c['name'] as String: c,
  };

  Future<TajweedResult> run(String name) {
    final c = cases[name]!;
    final lp = [for (final v in c['lp'] as List) (v as num).toDouble()];
    TajweedChecker.debugInfer = (_, _) async => lp;
    TajweedChecker.debugSurah = (s) => [
      for (var a = 1; a <= 26; a++) (fx['refs'] as Map)[c['ref']],
    ];
    return TajweedChecker.check(
      Float32List((c['samples'] as int) - 12800),
      40,
      26,
    );
  }

  tearDown(() {
    TajweedChecker.debugInfer = null;
    TajweedChecker.debugSurah = null;
  });

  test('the app pipeline gives 18 of 18 on the clean recitation', () async {
    final r = await run('clean');
    expect(r.words.length, 18);
    expect(r.okCount, 18);
    expect(r.silent, isFalse);
  });

  test('the skipped word is caught as not read', () async {
    final r = await run('skipped');
    expect(r.words[3].ok, isFalse);
    expect(r.words[3].jali, isTrue);
    expect(r.words[3].notes.single.msg['ar'], 'لم تُقرأ هذه الكلمة');
    expect(r.okCount, 17);
  });

  test('a repeated passage folds back onto the ayah words', () async {
    final r = await run('mixed');
    expect(r.words.length, 18);
    expect(r.words.where((w) => w.ok).length, lessThan(18));
  });

  test('long recordings are cut at a quiet point under 28 seconds', () {
    final a = Float32List(16000 * 70);
    for (var i = 0; i < a.length; i++) {
      a[i] = (i ~/ 16000) % 9 == 8 ? 0 : 0.3; // سكتة ثانية كل ٩ ثواني
    }
    final parts = TajweedChecker.splitLong(a);
    expect(parts.first.$1, 0);
    expect(parts.last.$2, a.length);
    for (var k = 0; k < parts.length; k++) {
      expect(parts[k].$2 - parts[k].$1, lessThanOrEqualTo(28 * 16000));
      if (k > 0) expect(parts[k].$1, parts[k - 1].$2);
      if (k < parts.length - 1) expect(a[parts[k].$2], 0); // القطع بالسكتة
    }
  });
}
