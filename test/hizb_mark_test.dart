// أحمد ٣١ ك١: «اية ٤٦ شنو هاي العلامتين او نجمتين» — علامة ربع الحزب (۞)
// كانت مكرّرة بملف النص. هسه علامة وحدة وبعدها مسافة، والحروف ما تتغيّر.
import 'dart:io';

import 'package:aljoodi/services/quran_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hizbMark: one mark then a space, letters untouched', () {
    expect(QuranService.hizbMark('۞۞ إِنَّ'), '۞ إِنَّ');
    expect(QuranService.hizbMark('۞يَٰٓأَيُّهَا'), '۞ يَٰٓأَيُّهَا');
    expect(QuranService.hizbMark('۞ وَإِذَا'), '۞ وَإِذَا');
    expect(QuranService.hizbMark('وَإِذَا صُرِفَتۡ'), 'وَإِذَا صُرِفَتۡ');
  });

  test('whole Hafs file: 239 quarter marks, none doubled, text same', () {
    final lines = File('assets/data/quran_hafs.txt').readAsLinesSync();
    var marks = 0;
    for (final l in lines) {
      final f = QuranService.hizbMark(l);
      expect(f.contains('۞۞'), isFalse);
      marks += '۞'.allMatches(f).length;
      // بدون العلامة والمسافات، النص نفسه حرف بحرف
      String bare(String x) => x.replaceAll('۞', '').replaceAll(' ', '');
      expect(bare(f), bare(l));
    }
    // ٦٠ حزب × ٤ أرباع، إلا أول ربع (الفاتحة)
    expect(marks, 239);
  });
}
