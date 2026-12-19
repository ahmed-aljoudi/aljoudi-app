import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// خط أميري قرآن: «ئِ» تنرسم بهمزة تحت (طابركم، أوليك)، وعلامة الوقف بعد
/// فراغ تطيح بمكان ثاني. نصحح النص قبل الرسم بس.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('يس ١٩: طائركم وأئن بهمزة فوگ، والوقف لاصق بالكلمة', () {
    final v = QuranService.verse(36, 19);
    final f = AppTheme.amiriQuranFix(v);
    expect(f, isNot(contains('\u0626')));
    expect(f, contains('طَاىِ\u0654رُكُمْ'));
    expect(f, contains('أَىِ\u0654نْ'));
    expect(f, contains('مَعَكُمْۚ'));
    expect(f, isNot(contains(' ۚ')));
    // اللؤلؤ (الواقعة ٢٣): الواو بفاصل حتى الهمزة تبقى فوگ
    expect(
      AppTheme.amiriQuranFix(QuranService.verse(56, 23)),
      contains('و\u0650\u034F\u0654'),
    );
  });

  test('الهمزة بغير الكسرة ما تتغيّر، والخطوط الثانية ما تتغيّر', () {
    expect(AppTheme.amiriQuranFix('سَيِّئَةٌ بِئْسَ'), 'سَيِّئَةٌ بِئْسَ');
    final old = AppTheme.quranFont;
    AppTheme.quranFont = 'NotoNaskhArabic';
    expect(AppTheme.qt('طَائِرُكُمْ مَعَكُمْ ۚ'), 'طَائِرُكُمْ مَعَكُمْ ۚ');
    AppTheme.quranFont = 'AmiriQuran';
    expect(AppTheme.qt('طَائِرُكُمْ'), isNot(contains('\u0626')));
    AppTheme.quranFont = old;
  });
}
