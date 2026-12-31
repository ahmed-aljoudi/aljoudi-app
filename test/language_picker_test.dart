// أحمد ٣١ ك١: اختيار اللغة واضح، وكل لغة بكتابتها هي.
import 'package:aljoodi/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every language has its Arabic and English name', () {
    for (final l in kLanguages) {
      expect(kLanguageNamesAr[l.code], isNotNull, reason: l.code);
      expect(kLanguageNamesEn[l.code], isNotNull, reason: l.code);
    }
    expect(kLanguages.length, 27);
  });
}
