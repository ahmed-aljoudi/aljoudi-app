import 'package:aljoodi/config/library_config.dart';
import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// ١.١٥.٠: التفاسير من الموسوعة القرآنية، والترجمات من QuranEnc
/// (أحمد ٢٦ ك١، البنود ٢ و٣ و٤: «موافق»)
void main() {
  test('كل تفسير بالمكتبة إله رقم بالموسوعة القرآنية، والسعدي مشال', () {
    for (final t in LibraryConfig.tafsirs) {
      if (t.id == LibraryConfig.mukhtasar.id) continue;
      final slug = t.id.substring(LibraryConfig.tafsirPrefix.length);
      expect(LibraryConfig.quranpediaIds[slug], isNotNull, reason: slug);
    }
    expect(LibraryConfig.tafsirs.length, 29); // المختصر + ٢٨
    expect(LibraryConfig.tafsirs.any((t) => t.id.contains('saddi')), isFalse);
    final tanwir = LibraryConfig.tafsirs.firstWhere(
      (t) => t.id.contains('tanwir'),
    );
    expect(tanwir.nameAr, contains('منسوب لابن عباس'));
    // أرقام تأكدنا منها من سجل كل كتاب
    expect(LibraryConfig.quranpediaIds['ar-tafsir-ibn-kathir'], 136);
    expect(LibraryConfig.quranpediaIds['ar-tafsir-al-tabari'], 4);
  });

  test('رد الموسوعة: النص المكرر للمجموعة يبين مرة وحدة', () {
    const body =
        '{"data":[{"key":"112:1","surah":112,"ayah":1,"tafsirs":[{"id":136,"text":"شرح أ"}]},'
        '{"key":"112:2","surah":112,"ayah":2,"tafsirs":[{"id":136,"text":"شرح ب"}]},'
        '{"key":"112:3","surah":112,"ayah":3,"tafsirs":[{"id":136,"text":"شرح ج"}]},'
        '{"key":"112:4","surah":112,"ayah":4,"tafsirs":[{"id":136,"text":"شرح ج"}]}],'
        '"meta":{"total":4}}';
    final m = QuranTextApi.parseQuranpedia(body, 136);
    expect(m.length, 4);
    final list = QuranTextApi.assembleSurah(m, 4);
    expect(QuranTextApi.resolve(list, 3), 'شرح ج');
    expect(QuranTextApi.resolve(list, 4), 'شرح ج');
    expect(QuranTextApi.groupStart(list, 4), 3);
    expect(QuranTextApi.groupStart(list, 3), isNull);
    // كتاب ثاني بنفس الرد ما ينخلط
    expect(QuranTextApi.parseQuranpedia(body, 4), isEmpty);
  });

  test('آية بلا تفسير بالكتاب تأشر على اللي قبلها', () {
    final list = QuranTextApi.assembleSurah({1: 'أ', 3: 'ج'}, 4);
    expect(QuranTextApi.resolve(list, 2), 'أ');
    expect(QuranTextApi.resolve(list, 4), 'ج');
  });

  test('الترجمات كلها من QuranEnc، والتركية والفرنسية خيارين', () {
    final ids = MediaConfig.translations.map((e) => e.id).toList();
    expect(ids.every((i) => i.startsWith(LibraryConfig.qencPrefix)), isTrue);
    expect(ids, contains('qenc:turkish_shaban'));
    expect(ids, contains('qenc:turkish_shahin'));
    expect(ids, contains('qenc:french_rashid'));
    expect(ids, contains('qenc:french_montada'));
    expect(ids, contains('qenc:kurdish_bamoki'));
    expect(ids, contains('qenc:urdu_junagarhi'));
    expect(ids, contains('qenc:english_saheeh'));
    expect(ids, contains('qenc:indonesian_affairs'));
    expect(MediaConfig.tafsirs.any((e) => e.id == 'ar.muyassar'), isFalse);
  });

  test('الاختيارات القديمة تتحول وحدها', () {
    expect(
      SettingsService.migrateTranslation('tr.diyanet', 'ar'),
      'qenc:turkish_shaban',
    );
    expect(
      SettingsService.migrateTranslation('ku.asan', 'ar'),
      'qenc:kurdish_bamoki',
    );
    expect(
      SettingsService.migrateTranslation('de.bubenheim', 'fr'),
      'qenc:french_rashid',
    );
    expect(
      SettingsService.migrateTranslation(null, 'ar'),
      'qenc:english_saheeh',
    );
    expect(
      SettingsService.migrateTranslation('qenc:spanish_garcia', 'ar'),
      'qenc:spanish_garcia',
    );
    expect(
      SettingsService.migrateTafsir('ar.muyassar'),
      'qenc:arabic_mokhtasar',
    );
    expect(
      SettingsService.migrateTafsir('lib:ar-tafseer-al-saddi'),
      'qenc:arabic_mokhtasar',
    );
    expect(SettingsService.migrateTafsir(null), 'qenc:arabic_mokhtasar');
    expect(
      SettingsService.migrateTafsir('lib:ar-tafsir-ibn-kathir'),
      'lib:ar-tafsir-ibn-kathir',
    );
    expect(SettingsService.migrateTafsir('ar.jalalayn'), 'ar.jalalayn');
  });

  test('سطر المصدر يذكر الموسوعة القرآنية', () {
    final e = LibraryConfig.tafsirs[1];
    expect(QuranTextApi.credit(e), contains('quranpedia.net'));
  });
}
