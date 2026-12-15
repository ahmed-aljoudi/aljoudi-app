import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/l10n/strings_core_en.dart';
import 'package:aljoodi/l10n/strings_en.dart';
import 'package:aljoodi/l10n/strings_tr.dart';
import 'package:aljoodi/utils/arabic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Turkish covers every English key with the same placeholders', () {
    final en = {...kCoreStringsEn, ...kStringsEn};
    final ph = RegExp(r'\{\w+\}');
    for (final e in en.entries) {
      final tr = kStringsTr[e.key];
      expect(tr, isNotNull, reason: e.key);
      expect(
        ph.allMatches(tr!).map((m) => m[0]).toSet(),
        ph.allMatches(e.value).map((m) => m[0]).toSet(),
        reason: e.key,
      );
    }
  });

  test('Turkish is listed, left to right, with Turkish dates', () {
    expect(kLanguages.any((l) => l.code == 'tr'), isTrue);
    expect(Strings.isRtl('tr'), isFalse);
    expect(Strings.get('tr', 'prayer_fajr'), 'Sabah');
    final d = DateTime(2026, 12, 18);
    expect(Arabic.weekdayFor(d, 'tr'), 'Cuma');
    expect(Arabic.gregorianFor(d, 'tr'), '18 Aralık 2026');
  });
}
