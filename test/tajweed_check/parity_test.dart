// نفس نتائج نموذج التجويد الأصلي (بايثون) على آية غافر ٢٦: القراءة
// الصحيحة ١٨/١٨، ٣ أغلاط حركات، الكلمة الساقطة، والقراءة المخلوطة بكلام.
// مخرجات النموذج (logprobs) محفوظة بالملف، فالفحص ما يحتاج النموذج نفسه.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/services/tajweed_check/hear.dart';
import 'package:aljoodi/services/tajweed_check/imam.dart';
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
  const kinds = [
    'madd',
    'qalqalah',
    'ikhfa',
    'iqlab',
    'ghunnah',
    'idgham_ghunnah',
    'shadda',
    'idgham',
  ];
  final rules = ['', ...maddRules.keys];
  final phonemes = (fx['phonemes'] as List).cast<String>();
  TajweedAyah ayahOf(String k) =>
      TajweedAyah.fromJson((fx['refs'] as Map)[k] as List, kinds, rules);

  test('log-mel matches Whisper features', () {
    final m = fx['mel'] as Map;
    final pcm = (m['pcm'] as List).cast<int>();
    final x = Float32List.fromList([for (final v in pcm) v / 32768]);
    final (mel, frames) = logMel(x);
    expect(frames, m['frames']);
    final want = (m['mel'] as List).cast<num>();
    var worst = 0.0;
    for (var i = 0; i < want.length; i++) {
      final d = (mel[i] - want[i]).abs();
      if (d > worst) worst = d;
    }
    expect(worst, lessThan(2e-3));
  });

  for (final c in (fx['cases'] as List).cast<Map>()) {
    test('ghafir 26 ${c['name']}: same words and remarks as the original', () {
      final lp = [for (final v in c['lp'] as List) (v as num).toDouble()];
      final h = decodeCtc(
        lp,
        c['frames'] as int,
        phonemes,
        c['samples'] as int,
      );
      expect(h.text, c['heard']);
      final pp = (c['probs'] as List).cast<num>();
      for (var i = 0; i < pp.length; i++) {
        expect(h.probs[i], closeTo(pp[i], 1e-4));
      }
      final tt = (c['times'] as List).cast<num>();
      for (var i = 0; i < tt.length; i++) {
        expect(h.times[i], closeTo(tt[i], 1e-6));
      }
      final ayah = ayahOf(c['ref'] as String);
      final ref = recited(ayah, h.text);
      expect(ref.length, c['ref_words']);
      expect(ref.index, (c['ref_index'] as List).cast<int>());
      final res = listen(
        ref,
        h.text,
        heardProbs: h.probs,
        minProb: 0.3,
        minProbJali: 0.7,
        langs: const ['ar', 'en'],
        heardTimes: h.times,
      );
      final want = (c['words'] as List).cast<Map>();
      expect(res.length, want.length);
      for (var k = 0; k < want.length; k++) {
        final w = want[k], r = res[k];
        expect(r.index, w['index'], reason: 'word $k');
        expect(r.ok, w['ok'], reason: 'word $k');
        expect(r.stop, w['stop'], reason: 'word $k');
        expect(
          [for (final n in r.notes) n.msg['ar']],
          (w['notes'] as List).cast<String>(),
          reason: 'word $k',
        );
        expect(
          [for (final n in r.notes) n.msg['en']],
          (w['notes_en'] as List).cast<String>(),
          reason: 'word $k',
        );
        expect(
          [
            for (final m in r.madd) [m.$1, m.$2],
          ],
          w['madd'],
          reason: 'word $k',
        );
      }
    });
  }

  test('the three checks the coordinator asked for', () {
    final cases = {
      for (final c in (fx['cases'] as List).cast<Map>()) c['name']: c,
    };
    int bad(Map c) =>
        (c['words'] as List).where((w) => !(w as Map)['ok']).length;
    expect(bad(cases['clean']!), 0); // ١٨/١٨ صحيحة
    expect(bad(cases['harakat']!), 3); // ٣ أغلاط حركات
    expect(((cases['skipped']!['words'] as List)[3] as Map)['notes'], [
      'لم تُقرأ هذه الكلمة',
    ]);
  });
}
