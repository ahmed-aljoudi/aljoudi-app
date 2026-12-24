import 'dart:typed_data';

import 'package:aljoodi/services/tarteel_track.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ctcAlign follows labels and stops where audio stops', () {
    // ٣ أصناف: فراغ، أ، ب. الصوت: أ أ فراغ ب
    const c = 3;
    List<double> row(int k) => [
      for (var i = 0; i < c; i++) i == k ? -0.01 : -9.0,
    ];
    final lp = [...row(1), ...row(1), ...row(0), ...row(2)];
    final (best, path) = ctcAlign(lp, 4, c, [1, 2, 1], [0]);
    expect(best, 3); // خلّص الحرف الثاني (ب)
    expect(path.first, 1);
  });

  test('mushafGroups joins the vocative يا', () {
    expect(mushafGroups(['يَا', 'أَيُّهَا', 'النَّاسُ']), [
      [0, 1],
      [2],
    ]);
    expect(
      fitGroups(
        [
          [0],
          [1],
          [2],
        ],
        ['لَوْ', 'مَا', 'تَأْتِينَا'],
        2,
      ),
      [
        [0, 1],
        [2],
      ],
    );
  });

  test(
    'a skipped word between good words is a mistake, then it carries on',
    () async {
      // ٤ كلمات بحرف واحد لكل وحدة؛ النموذج يسمع ١ ٢ (بدون ٣) ٤ بعدين سكوت
      const c = 6;
      List<double> row(int k) => [
        for (var i = 0; i < c; i++) i == k ? -0.01 : -12.0,
      ];
      final heard = [0, 0, 1, 1, 0, 2, 2, 0, 4, 4, 0, 5, 5, 0, 0, 0];
      final t = LiveTracker(
        [
          for (var i = 0; i < 5; i++) TrackWord(i, [i + 1], ayahStart: i == 0),
        ],
        infer: (mel, frames) async => [for (final k in heard) ...row(k)],
        classes: c,
      );
      t.add(Float32List(16000));
      final r = await t.step(flush: true);
      expect([for (final h in r.hits) h.index], [0, 1, 2, 3, 4]);
      expect(r.hits[2].erred, isTrue);
      expect(r.hits.where((h) => h.erred).length, 1);
    },
  );
}
