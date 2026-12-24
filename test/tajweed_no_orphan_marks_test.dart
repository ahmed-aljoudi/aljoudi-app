// فحص دائم قبل كل بناء (أحمد ٢٤ ك١: الدائرة المنقطة لا تتكرر):
// كل آيات القرآن (٦٢٣٦) بالنصين (العادي ورسم حفص)، نلوّن كل علامة لوحدها
// وكل حرف لوحده (أسوأ تقطيع ممكن لألوان التجويد)، ونتأكد إن ولا قطعة
// تبدي بعلامة أو حرف خفي، وإن النص يبقى نفسه حرف بحرف.
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter_test/flutter_test.dart';

final _mark = RegExp(
  r'[\p{M}\p{Cf}\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]',
  unicode: true,
);

/// يلوّن كل مجموعة علامات متتالية لوحدها: ذَ[n[ٰ]لِكَ
String tagMarks(String t) {
  final b = StringBuffer();
  var i = 0;
  while (i < t.length) {
    if (_mark.hasMatch(t[i])) {
      var j = i;
      while (j < t.length && _mark.hasMatch(t[j])) {
        j++;
      }
      b.write('[n[${t.substring(i, j)}]');
      i = j;
    } else {
      b.write(t[i]);
      i++;
    }
  }
  return b.toString();
}

/// يلوّن كل علامة لوحدها حتى لو ورا بعض: [n[َ][m[ٰ]
String tagEachMark(String t) {
  final b = StringBuffer();
  for (var i = 0; i < t.length; i++) {
    b.write(_mark.hasMatch(t[i]) ? '[m[${t[i]}]' : t[i]);
  }
  return b.toString();
}

/// يلوّن كل حرف (غير الفراغ) لوحده
String tagLetters(String t) {
  final b = StringBuffer();
  for (var i = 0; i < t.length; i++) {
    final c = t[i];
    b.write(c == ' ' || _mark.hasMatch(c) ? c : '[h[$c]');
  }
  return b.toString();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.loadHafs();
  });

  test('ولا آية بالقرآن تطلع بيها علامة منفصلة (دائرة منقطة)', () {
    var ayat = 0;
    final bad = <String>[];
    for (final uthmani in [false, true]) {
      QuranService.useUthmani = uthmani;
      for (var s = 1; s <= 114; s++) {
        final n = QuranService.surah(s).verses.length;
        for (var a = 1; a <= n; a++) {
          final t = QuranService.display(s, a);
          ayat++;
          for (final src in [tagMarks(t), tagEachMark(t), tagLetters(t)]) {
            final p = Tajweed.parse(src);
            if (Tajweed.plain(p) != t || Tajweed.hasOrphanMark(p)) {
              bad.add('$s:$a ${uthmani ? 'hafs' : 'simple'}');
              break;
            }
          }
        }
      }
    }
    QuranService.useUthmani = false;
    expect(ayat, 6236 * 2);
    expect(bad, isEmpty, reason: bad.take(10).join(', '));
  });

  test('الحالات اللي طلعت بصورة أحمد (البقرة ٢ و٣) وحروف خفية', () {
    for (final src in [
      'ذَ[n[ٰ]لِكَ ٱلْكِتَ[n[ـٰ]بُ',
      'ٱلصَّلَو[n[ٰ]ةَ',
      'ذَ\u200D[n[ٰ]لِكَ', // ZWJ قبل الألف الصغيرة
      'ذَ[n[\u034Fٰ]لِكَ', // CGJ أول القطعة
      'ذ[a[َ][n[ٰ]لِكَ', // علامتين ملوّنتين ورا بعض
    ]) {
      final p = Tajweed.parse(src);
      expect(Tajweed.hasOrphanMark(p), isFalse, reason: src);
      expect(p.any((x) => x.rule != null), isTrue, reason: src);
    }
  });
}
