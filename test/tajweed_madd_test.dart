import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:flutter_test/flutter_test.dart';

final _mark = RegExp(
  r'[\p{M}\p{Cf}\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]',
  unicode: true,
);

// ٢٥ ك١ (صور أحمد من 1.14.2): الدائرة بقت على الألف الصغيرة بعد حرف ما يتصل
// (ذَٰلِكَ، ٱلصَّلَوٰةَ، إِسْرَٰٓءِيلَ، ٱلرَّٰكِعِينَ، ٱلصِّرَٰطَ). خدمة التجويد تكتب
// المدّ «[n[ـٰ]» بتطويل. هذا الفحص يلوّن كل ألف صغيرة بالقرآن بالشكلين، ويفحص
// القطع نفسها اللي تنرسم: ولا قطعة تبدي بعلامة أو تطويل، ولا تطويل بعد حرف
// ما يتصل، ولا فاصل لون قبل «حرف ما يتصل + ألف صغيرة».
const _nonJoin = 'ءآأؤإاةدذرزوٱ';
bool _isNonJoin(String c) => _nonJoin.contains(c);

List<String> problems(List<TajweedPiece> p) {
  final out = <String>[];
  final all = Tajweed.plain(p);
  for (var i = 1; i < all.length; i++) {
    if (all[i] == '\u0640') {
      var j = i - 1;
      while (j >= 0 && _mark.hasMatch(all[j])) {
        j--;
      }
      if (j < 0 || _isNonJoin(all[j])) out.add('tatweel');
    }
  }
  for (var i = 1; i < p.length; i++) {
    final t = p[i].text;
    if (t.isEmpty) continue;
    if (_mark.hasMatch(t[0])) out.add('starts:$t');
    final rest = t.substring(1);
    if (_isNonJoin(t[0]) &&
        rest.isNotEmpty &&
        rest.split('').every((c) => _mark.hasMatch(c)) &&
        rest.contains('\u0670') &&
        p[i].rule != p[i - 1].rule) {
      out.add('split:$t');
    }
  }
  return out;
}

void main() {
  test('المدّ «ـٰ» بكل القرآن: ولا دائرة منقطة', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.loadHafs();
    final bad = <String>[];
    var checked = 0;
    for (final uthmani in [true, false]) {
      QuranService.useUthmani = uthmani;
      for (var s = 1; s <= 114; s++) {
        final n = QuranService.surah(s).verses.length;
        for (var a = 1; a <= n; a++) {
          final t = QuranService.display(s, a);
          if (!t.contains('\u0670')) continue;
          for (final src in [
            t.replaceAll('\u0670', '[n[\u0640\u0670]'),
            t.replaceAll('\u0670', '[n[\u0670]'),
            t.replaceAllMapped(
              RegExp('(.)([\u064B-\u0652]*)\u0670'),
              (m) => '${m[1]}${m[2]}[n[\u0640\u0670]',
            ),
          ]) {
            final p = Tajweed.parse(src);
            checked++;
            final pr = problems(p);
            final plainNoTat = Tajweed.plain(p).replaceAll('\u0640', '');
            final tNoTat = t.replaceAll('\u0640', '');
            if (pr.isNotEmpty || plainNoTat != tNoTat) {
              bad.add('$s:$a ${pr.take(2)}');
              break;
            }
          }
        }
      }
    }
    QuranService.useUthmani = true;
    expect(checked, greaterThan(1000));
    expect(bad, isEmpty, reason: bad.take(10).join('\n'));
  });
}
