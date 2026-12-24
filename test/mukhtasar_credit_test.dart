import 'package:aljoodi/config/library_config.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:flutter_test/flutter_test.dart';

/// مركز تفسير وافق ٢٤ ك١ 2026: النص بدون تغيير، ويا اسم المركز والإصدار،
/// ونتبع تحديثاتهم. الترجمات من قائمة QuranEnc الرسمية (بدون تخمين أسماء).
void main() {
  test('سطر المصدر بالضبط مثل ما طلب المركز، ويا رقم الإصدار', () {
    QuranTextApi.qencVersions['arabic_mokhtasar'] = '1.0.9';
    final c = QuranTextApi.credit(LibraryConfig.mukhtasar);
    expect(
      c,
      startsWith(
        'المختصر في تفسير القرآن الكريم – مركز تفسير للدراسات القرآنية',
      ),
    );
    expect(c, contains('الإصدار 1.0.9'));
  });

  test('ترجمة المختصر بلغة التطبيق تطلع من قائمة QuranEnc نفسها', () {
    QuranTextApi.qencInfo
      ..clear()
      ..addAll({
        'arabic_mokhtasar': {'iso': 'ar', 'title': 'المختصر'},
        'english_mokhtasar': {'iso': 'en', 'title': 'المختصر بالإنجليزية'},
        'english_saheeh': {'iso': 'en', 'title': 'صحيح انترناشونال'},
      });
    final en = QuranTextApi.mukhtasarTranslations('en');
    expect(en.map((e) => e.id), ['qenc:english_mokhtasar']);
    expect(en.first.author, LibraryConfig.mukhtasarCredit);
    expect(QuranTextApi.mukhtasarTranslations('ar'), isEmpty);
    expect(QuranTextApi.mukhtasarTranslations('tr'), isEmpty);
    expect(
      QuranTextApi.edition('qenc:english_mokhtasar').author,
      LibraryConfig.mukhtasarCredit,
    );
  });
}
