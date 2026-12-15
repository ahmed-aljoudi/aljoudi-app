import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/l10n/strings_ckb.dart';
import 'package:aljoodi/l10n/strings_core_en.dart';
import 'package:aljoodi/l10n/strings_en.dart';
import 'package:flutter_test/flutter_test.dart';

Set<String> _ph(String s) =>
    RegExp(r'\{(\w+)\}').allMatches(s).map((m) => m.group(1)!).toSet();

void main() {
  final en = {...kCoreStringsEn, ...kStringsEn};

  test('Kurdish has every key with the same placeholders', () {
    for (final e in en.entries) {
      expect(kStringsCkb.containsKey(e.key), isTrue, reason: e.key);
      expect(_ph(kStringsCkb[e.key]!), _ph(e.value), reason: e.key);
    }
  });

  test('Kurdish is right-to-left and uses Arabic as its base', () {
    expect(Strings.isRtl('ckb'), isTrue);
    expect(isArabicBase('ckb'), isTrue);
    expect(Strings.get('ckb', 'prayer_fajr'), 'بەیانی');
    expect(Strings.get('ckb', 'no_such_key_xyz'), 'no_such_key_xyz');
  });
}
