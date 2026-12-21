import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/data/prayer_types.dart';
import 'package:aljoodi/data/wasaya.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('وصايا نبوية: كل بطاقة إلها عنوان بكل اللغات وكل نص بمصدره', () {
    expect(kHomeTiles.any((t) => t.id == 'wasaya'), isTrue);
    expect(kWasaya.map((w) => w.id), ['last', 'seven', 'siwak', 'duas']);
    for (final w in kWasaya) {
      for (final lang in [for (final l in kLanguages) l.code]) {
        expect(Strings.get(lang, w.titleKey), isNot(w.titleKey), reason: lang);
        expect(Strings.get(lang, w.descKey), isNot(w.descKey), reason: lang);
      }
      for (final p in w.proofs) {
        expect(p.text.trim(), isNotEmpty);
        expect(p.source.trim(), isNotEmpty, reason: w.id);
      }
    }
    final seven = kWasaya.firstWhere((w) => w.id == 'seven');
    expect(seven.items.length, 7);
    expect(seven.items2.length, 7);
    final duas = kWasaya.firstWhere((w) => w.id == 'duas');
    expect(duas.proofs.length, 10);
  });

  test('ما بيه ذكر لأي مذهب، ولا آيات مكتوبة باليد', () {
    final all = [
      for (final w in kWasaya)
        for (final p in w.proofs) '${p.text} ${p.source}',
      for (final g in kPrayerGroups)
        for (final t in g.items)
          for (final p in t.proofs) '${p.text} ${p.source}',
    ].join(' ');
    for (final word in ['مذهب', 'حنفي', 'مالكي', 'شافعي', 'حنبلي', 'جعفري']) {
      expect(all.contains(word), isFalse, reason: word);
    }
    expect(all.contains('﴿'), isFalse);
  });
}
