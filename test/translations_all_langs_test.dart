// أحمد ٣١ ك١: «اوك ضيفها كل شي»: ترجمة معاني لكل لغة واجهة (QuranEnc)،
// وحديث اليوم بالرئيسية، ودعاء أنس بالاسم الأعظم.
import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/data/chosen_duas.dart';
import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'every UI language (but Arabic) has a suggested QuranEnc translation',
    () {
      for (final l in kLanguages) {
        if (l.code == 'ar') continue;
        final id = SettingsService.kSuggestedTranslation[l.code];
        expect(id, isNotNull, reason: l.code);
        expect(
          MediaConfig.translations.any((e) => e.id == id),
          isTrue,
          reason: l.code,
        );
        expect(id!.startsWith('qenc:'), isTrue);
      }
      for (final e in MediaConfig.translations) {
        expect(e.author, contains('QuranEnc.com'), reason: e.id);
      }
      final ids = MediaConfig.translations.map((e) => e.id).toList();
      expect(ids.toSet().length, ids.length);
    },
  );

  test('daily hadith card can be hidden like the other home cards', () {
    expect(kHomeCards, contains('card_hadith'));
  });

  test("Anas's greatest-name dua sits next to Buraydah's", () {
    final i = kChosenDuas.indexWhere((d) => (d.source ?? '').contains('بريدة'));
    expect(i, isNonNegative);
    expect(kChosenDuas[i + 1].source, contains('أنس بن مالك'));
    expect(kChosenDuas[i + 1].text, contains('الْمَنَّانُ'));
  });
}
