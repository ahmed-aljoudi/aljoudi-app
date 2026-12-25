// ٢٥ ك١ ٢٠٢٦ (صورة أحمد من 1.14.3، خط مصحف المدينة ويا ألوان التجويد): الدائرة
// المنقطة بقت على الألف الصغيرة بـ ذَٰلِكَ وٱلصَّلَوٰةَ. السبب: نص خدمة
// التجويد بترميز ثاني عن نص المجمع اللي ينرسم بيه خط المدينة. الحل: الألوان
// تنحط على نص المجمع نفسه، كل حرف ويا علاماته بلون واحد. هذا الفحص يمر على
// كل آيات القرآن (٦٢٣٦) بأكثر من شكل لنص التجويد.
import 'dart:math';

import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter_test/flutter_test.dart';

final _mark = RegExp(
  r'[\p{M}\p{Cf}\p{Lm}\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]',
  unicode: true,
);
bool _letter(int c) =>
    (c >= 0x0621 && c <= 0x063A) ||
    (c >= 0x0641 && c <= 0x064A) ||
    (c >= 0x0671 && c <= 0x06D3) ||
    c == 0x06D5;

const _codes = ['n', 'h', 'l', 'g', 'q', 'a', 'f', 'm', 'p', 'o', 'w'];

/// يسوّي نص تجويد يشبه نص الخدمة من نص المجمع: سكون عادي بدل سكون
/// المجمع، تطويل قبل الألف الصغيرة، وأحكام على حروف وعلى «ـٰ» لوحدها
String _tajweedLike(String hafs, Random r, {required bool tatweel}) {
  var t = hafs.replaceAll('\u06E1', '\u0652').replaceAll('\u06E2', '\u06E2');
  if (tatweel) t = t.replaceAll('\u0670', '\u0640\u0670');
  final b = StringBuffer();
  final runes = t.runes.toList();
  for (var i = 0; i < runes.length; i++) {
    final c = runes[i];
    if (c == 0x0640 && i + 1 < runes.length && runes[i + 1] == 0x0670) {
      b.write('[n[\u0640\u0670]');
      i++;
      continue;
    }
    if (c == 0x0670) {
      b.write('[n[\u0670]');
      continue;
    }
    if (_letter(c) && r.nextInt(6) == 0) {
      // الحرف ويا علاماته بحكم
      var j = i + 1;
      while (j < runes.length &&
          !_letter(runes[j]) &&
          runes[j] != 0x20 &&
          runes[j] != 0x0670 &&
          runes[j] != 0x0640) {
        j++;
      }
      b.write('[${_codes[r.nextInt(_codes.length)]}[');
      b.write(String.fromCharCodes(runes.sublist(i, j)));
      b.write(']');
      i = j - 1;
      continue;
    }
    b.writeCharCode(c);
  }
  return b.toString();
}

void main() {
  test(
    'خط مصحف المدينة ويا الألوان: نص المجمع نفسه، وولا لون يبدي بعلامة',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await QuranService.loadHafs();
      QuranService.useUthmani = true;
      expect(QuranService.uthmaniOn, isTrue);
      final r = Random(7);
      final bad = <String>[];
      var checked = 0, colouredSmallAlif = 0;
      for (var s = 1; s <= 114; s++) {
        final n = QuranService.surah(s).verses.length;
        for (var a = 1; a <= n; a++) {
          final hafs = QuranService.display(s, a, stripBasmala: true);
          for (final tat in [true, false]) {
            final src = _tajweedLike(hafs, r, tatweel: tat);
            final parsed = Tajweed.parse(src);
            final pieces = Tajweed.forDisplay(parsed, s, a);
            checked++;
            if (parsed.any((x) => x.rule != null) &&
                pieces.every((x) => x.rule == null)) {
              bad.add('$s:$a بدون ألوان');
              continue;
            }
            if (Tajweed.plain(pieces) != hafs) bad.add('$s:$a النص تغيّر');
            for (var i = 0; i < pieces.length; i++) {
              final t = pieces[i].text;
              if (t.isEmpty) bad.add('$s:$a قطعة فاضية');
              if (i > 0 && _mark.hasMatch(String.fromCharCode(t.runes.first))) {
                bad.add('$s:$a تبدي بعلامة: $t');
              }
              if (pieces[i].rule != null && t.contains('\u0670')) {
                colouredSmallAlif++;
              }
              if (t.contains('\u0640') && !hafs.contains('\u0640')) {
                bad.add('$s:$a تطويل مو من نص المجمع');
              }
            }
          }
        }
      }
      expect(checked, 6236 * 2);
      expect(bad, isEmpty, reason: '${bad.length}\n${bad.take(30).join('\n')}');
      // المدّ يبقى ملوّن (على حرفه كامل)
      expect(colouredSmallAlif, greaterThan(1000));
    },
  );

  test(
    'ذَٰلِكَ وٱلصَّلَوٰةَ بنص الخدمة: الألف الصغيرة ويا حرفها بقطعة وحدة',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await QuranService.loadHafs();
      QuranService.useUthmani = true;
      for (final (s, a, src) in [
        (
          2,
          2,
          'ذَ[n[ـٰ]لِكَ [h:1[ٱ][l[ل]ْكِتَ[n[ـٰ]بُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى لِّلْمُتَّقِينَ',
        ),
        (
          2,
          3,
          '[h:1[ٱ]لَّذِينَ يُؤْمِنُونَ بِ[h:2[ٱ][l[ل]ْغَيْبِ وَيُقِيمُونَ [h:3[ٱ][l[ل]صَّلَ[s[و][n[ـٰ]ةَ وَمِمَّا رَزَقْنَ[n[ـٰ]هُمْ يُنفِقُونَ',
        ),
      ]) {
        final p = Tajweed.forDisplay(Tajweed.parse(src), s, a);
        expect(Tajweed.plain(p), QuranService.display(s, a));
        for (final x in p) {
          if (x.text.contains('\u0670')) {
            // الألف الصغيرة ما تكون أول شي بقطعتها أبد
            expect(
              _mark.hasMatch(String.fromCharCode(x.text.runes.first)),
              isFalse,
            );
          }
        }
        expect(p.any((x) => x.rule != null), isTrue);
      }
      // الخطوط الثانية تبقى على نص التجويد مثل ما هو
      QuranService.useUthmani = false;
      final other = Tajweed.forDisplay(Tajweed.parse('ذَ[n[ـٰ]لِكَ'), 2, 2);
      expect(Tajweed.plain(other), 'ذَٰلِكَ');
    },
  );
}
