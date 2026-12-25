import 'dart:io';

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

  test('a colored piece never starts with a mark (no dotted circle)', () {
    // مثل اللي بصورة أحمد (البقرة ٤٠-٤٣): الألف الصغيرة ملوّنة وحدها
    const cases = {
      'وَأَقِيمُوا۟ ٱلصَّلَو[n[ٰ]ةَ وَءَاتُوا۟ ٱلزَّكَو[n[ٰ]ةَ':
          'وَأَقِيمُوا۟ ٱلصَّلَوٰةَ وَءَاتُوا۟ ٱلزَّكَوٰةَ',
      'مَعَ ٱلرَّ[n[ٰ]كِعِينَ': 'مَعَ ٱلرَّٰكِعِينَ',
      'يَـٰبَنِىٓ إِسْرَ[p[ٰٓ]ءِيلَ': 'يَـٰبَنِىٓ إِسْرَٰٓءِيلَ',
    };
    final mark = RegExp(r'^[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]');
    cases.forEach((src, plain) {
      final p = Tajweed.parse(src);
      expect(Tajweed.plain(p), plain, reason: 'text must not change');
      for (var i = 1; i < p.length; i++) {
        expect(mark.hasMatch(p[i].text), isFalse, reason: '$src piece $i');
      }
      // ٢٥ ك١: المدّ بعد حرف ما يتصل (و، ر) ينعرض بدون لون، حتى ماكو دائرة
    });
  });

  test('the rule sheet shows and plays the pressed ayah, not the example', () {
    // «شرح الأحكام» بالضغطة المطوّلة يفتح الحكم على نفس الآية
    final sheet = File('lib/screens/quran/verse_sheet.dart').readAsStringSync();
    expect(sheet.contains('at: (widget.surah, widget.ayah),'), isTrue);
    final card = File(
      'lib/screens/quran/tajweed_screen.dart',
    ).readAsStringSync();
    expect('widget.at ?? widget.rule.example'.allMatches(card).length, 2);
    expect(card.contains('widget.at ?? r.example'), isTrue);
  });
}
