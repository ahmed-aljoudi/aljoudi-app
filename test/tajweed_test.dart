import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parse splits colored pieces and keeps plain text', () {
    const src = 'أُ[s[وْ]لَ[o[ـٰٓ]ئِكَ عَلَىٰ هُ[a:21[دًى م]ّ';
    final p = Tajweed.parse(src);
    expect(Tajweed.plain(p), 'أُوْلَـٰٓئِكَ عَلَىٰ هُدًى مّ');
    expect(p.where((x) => x.rule != null).map((x) => x.rule!.code).toList(), [
      's',
      'o',
      'a',
    ]);
  });

  test('malformed markup falls back to plain text', () {
    final p = Tajweed.parse('abc [x[def');
    expect(Tajweed.plain(p), 'abc [x[def');
  });

  test('basmala is detected and stripped, other first ayahs untouched', () {
    final withB = Tajweed.parse(
      'بِسْمِ [h:1[ٱ]للَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ قُلْ هُوَ',
    );
    expect(Tajweed.startsWithBasmala(withB), isTrue);
    expect(Tajweed.plain(Tajweed.stripBasmala(withB)).trim(), 'قُلْ هُوَ');
    final noB = Tajweed.parse('قُلْ هُوَ ٱللَّهُ أَحَدٌ');
    expect(Tajweed.startsWithBasmala(noB), isFalse);
  });

  test('every rule has a unique code and a valid example', () {
    final codes = kTajweedRules.map((r) => r.code).toSet();
    expect(codes.length, kTajweedRules.length);
    for (final r in kTajweedRules) {
      expect(r.example.$1, inInclusiveRange(1, 114));
      expect(r.example.$2, greaterThan(0));
    }
  });
}
