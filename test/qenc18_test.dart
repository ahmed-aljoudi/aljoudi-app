import 'package:aljoodi/config/library_config.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('المختصر من QuranEnc: أول تفسير بالمكتبة، والنص ينقرا كما هو', () {
    expect(LibraryConfig.tafsirs.first.id, 'qenc:arabic_mokhtasar');
    expect(QuranTextApi.isQenc('qenc:arabic_mokhtasar'), isTrue);
    expect(QuranTextApi.isLibrary('qenc:arabic_mokhtasar'), isFalse);
    const body =
        '{"result":[{"id":"1","sura":"1","aya":"1","arabic_text":"x","translation":"افتتح الله كتابه بالبسملة","footnotes":""},'
        '{"id":"2","sura":"1","aya":"3","arabic_text":"x","translation":" نص ثالث ","footnotes":""}]}';
    final l = QuranTextApi.parseQencSurah(body, 3);
    expect(l, ['افتتح الله كتابه بالبسملة', '', 'نص ثالث']);
    expect(
      QuranTextApi.credit(LibraryConfig.mukhtasar),
      contains('QuranEnc.com'),
    );
  });
}
