import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/l10n/strings_core_en.dart';
import 'package:aljoodi/l10n/strings_en.dart';
import 'package:aljoodi/utils/arabic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _newLangs = ['pt', 'zh', 'uz', 'ps', 'az', 'ml', 'ta', 'sq', 'bs', 'it'];

void main() {
  final en = {...kCoreStringsEn, ...kStringsEn};
  final ph = RegExp(r'\{\w+\}');

  test(
    'every language covers every English key with the same placeholders',
    () {
      for (final l in kLanguages) {
        if (l.code == 'ar' || l.code == 'en') continue;
        if (!_newLangs.contains(l.code)) continue;
        for (final e in en.entries) {
          final t = Strings.get(l.code, e.key);
          expect(
            ph.allMatches(t).map((m) => m[0]).toSet(),
            ph.allMatches(e.value).map((m) => m[0]).toSet(),
            reason: '${l.code}:${e.key}',
          );
        }
      }
    },
  );

  test('the ten new languages are listed with the right direction', () {
    for (final c in _newLangs) {
      expect(kLanguages.any((l) => l.code == c), isTrue, reason: c);
      expect(Strings.isRtl(c), c == 'ps', reason: c);
      expect(
        Strings.get(c, 'home_settings'),
        isNot(Strings.get('en', 'home_settings')),
        reason: c,
      );
    }
    expect(isArabicBase('ps'), isTrue);
    expect(Strings.get('zh', 'prayer_fajr'), '晨礼');
    expect(Strings.get('ps', 'prayer_fajr'), 'سهار');
  });

  test('dates show in the person\'s language, English when no data', () async {
    await initializeDateFormatting();
    final d = DateTime(2026, 12, 18);
    expect(Arabic.weekdayFor(d, 'pt'), 'sexta-feira');
    expect(Arabic.gregorianFor(d, 'it'), '18 dicembre 2026');
    expect(Arabic.weekdayFor(d, 'tr'), 'Cuma');
    expect(Arabic.weekdayFor(d, 'en'), 'Friday');
    expect(Arabic.weekdayFor(d, 'ha'), isNotEmpty);
  });
}
