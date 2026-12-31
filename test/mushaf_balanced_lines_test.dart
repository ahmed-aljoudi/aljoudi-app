// أحمد ٣١ ك١: «القران اكو بي دائما فراغات بين الاسطر» (الأعراف ٤٦ و٨٢).
// الفقرة تنكسر أسطرها بالتساوي، ورقم الآية ما يبدي بيه سطر، والنص ما يتغيّر.
import 'package:aljoodi/widgets/balanced_paragraph.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SizedWidgetSpan marker() =>
      SizedWidgetSpan(size: const Size(30, 30), child: const SizedBox());

  test('units: marker glues to the word before it, ۞ to the word after', () {
    final u = BalancedParagraph.units([
      const TextSpan(text: 'وَهُمۡ يَطۡمَعُونَ'),
      marker(),
      const TextSpan(text: ' '),
      const TextSpan(text: '۞ وَإِذَا صُرِفَتۡ'),
      const TextSpan(text: ' ﴿٤٧﴾ '),
    ]);
    final texts = [for (final x in u) x.text];
    expect(texts, [
      'وَهُمۡ',
      'يَطۡمَعُونَ\uFFFC',
      '۞ وَإِذَا',
      'صُرِفَتۡ ﴿٤٧﴾',
    ]);
  });

  test('layout keeps every piece once and in order', () {
    final words = List.generate(40, (i) => 'كلمة$i');
    final spans = <InlineSpan>[TextSpan(text: words.join(' '))];
    final u = BalancedParagraph.units(spans);
    final lines = BalancedParagraph.layoutLines(
      u,
      200,
      (p) => balancedPlainText(p).length * 7.0,
      4,
    );
    final joined = lines.map((l) => balancedPlainText(l.pieces)).join(' ');
    expect(joined, words.join(' '));
    for (final l in lines) {
      expect(l.width, lessThanOrEqualTo(200));
    }
    expect(lines.last.last, isTrue);
  });

  test('balanced breaking avoids one very loose line', () {
    // كسر كلمة كلمة (greedy) يخلّي سطر بيه فراغ كبير؛ التوزيع يقاربهن
    final ws = [60.0, 60.0, 60.0, 130.0, 60.0, 60.0, 60.0, 60.0];
    final spans = [
      for (var i = 0; i < ws.length; i++)
        TextSpan(text: i == 0 ? 'w$i' : ' w$i'),
    ];
    final u = BalancedParagraph.units(spans);
    final lines = BalancedParagraph.layoutLines(
      u,
      260,
      (p) => ws[int.parse(balancedPlainText(p).substring(1))],
      5,
    );
    final nonLast = lines.where((l) => !l.last).toList();
    final slacks = [for (final l in nonLast) 260 - l.width];
    expect(slacks.reduce((a, b) => a > b ? a : b), lessThan(80));
  });

  testWidgets(
    'each justified line reaches both edges, marker never starts a line',
    (t) async {
      final spans = <InlineSpan>[];
      for (var a = 1; a <= 6; a++) {
        spans.add(TextSpan(text: List.filled(7 + a, 'وَٱلَّذِينَ').join(' ')));
        spans.add(marker());
        spans.add(const TextSpan(text: ' '));
      }
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            child: SizedBox(
              width: 300,
              child: BalancedParagraph(
                spans: spans,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
        ),
      );
      final paras = find
          .descendant(
            of: find.byType(BalancedParagraph),
            matching: find.byType(RichText),
          )
          .evaluate()
          .map((e) => e.renderObject! as RenderParagraph)
          .toList();
      expect(paras.length, greaterThan(3));
      for (var i = 0; i < paras.length; i++) {
        final rp = paras[i];
        final first = (rp.text as TextSpan).children!.first as TextSpan;
        expect(first.children!.first, isNot(isA<WidgetSpan>()));
        if (i == paras.length - 1) continue;
        final len = rp.text.toPlainText().length;
        final endX = rp
            .getOffsetForCaret(TextPosition(offset: len), Rect.zero)
            .dx;
        expect(endX, lessThan(2.0), reason: 'line $i ends short');
      }
    },
  );
}
