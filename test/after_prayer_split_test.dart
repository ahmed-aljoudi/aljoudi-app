import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// أذكار بعد كل صلاة لوحدها: الفجر، الظهر، العصر، المغرب، العشاء
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  AdhkarCategory cat(String id) => kAdhkar.firstWhere((c) => c.id == id);
  int countOf(AdhkarCategory c, int surah) =>
      c.items.firstWhere((d) => d.quran?.surah == surah).count;
  bool has(AdhkarCategory c, String part) =>
      c.items.any((d) => (d.text ?? '').contains(part));

  test('خمس صلوات، كل وحدة بقسمها، والأقسام القديمة راحت', () {
    for (final id in kAfterPrayerIds) {
      expect(cat(id).group, AdhkarGroup.prayer);
    }
    expect(kAdhkar.any((c) => c.id == 'after_prayer'), isFalse);
    expect(kAdhkar.any((c) => c.id == 'after_fajr_maghrib'), isFalse);
  });

  test('المعوذات ٣ بالفجر والمغرب، ومرة بالظهر والعصر والعشاء', () {
    for (final s in [112, 113, 114]) {
      expect(countOf(cat('after_fajr'), s), 3);
      expect(countOf(cat('after_maghrib'), s), 3);
      expect(countOf(cat('after_dhuhr'), s), 1);
      expect(countOf(cat('after_asr'), s), 1);
      expect(countOf(cat('after_isha'), s), 1);
    }
  });

  test('التهليل ١٠ للفجر والمغرب بس، و«علماً نافعاً» للفجر بس', () {
    const tah = 'يُحْيِي وَيُمِيتُ';
    const ilm = 'عِلْمًا نَافِعًا';
    expect(has(cat('after_fajr'), tah), isTrue);
    expect(has(cat('after_maghrib'), tah), isTrue);
    expect(has(cat('after_fajr'), ilm), isTrue);
    for (final id in ['after_dhuhr', 'after_asr', 'after_isha']) {
      expect(has(cat(id), tah), isFalse, reason: id);
      expect(has(cat(id), ilm), isFalse, reason: id);
    }
    expect(has(cat('after_maghrib'), ilm), isFalse);
  });

  test('الاستغفار ٣ مرات لوحده، مو ملزوق ويا «أنت السلام»', () {
    for (final id in kAfterPrayerIds) {
      final first = cat(id).items.first;
      expect(first.text, 'أَسْتَغْفِرُ اللَّهَ.');
      expect(first.count, 3);
      expect(cat(id).items[1].text, startsWith('اللَّهُمَّ أَنْتَ السَّلَامُ'));
    }
  });

  test('المعرّفات القديمة تتحول للجديدة', () {
    expect(adhkarById('after_prayer')!.id, 'after_dhuhr');
    expect(
      adhkarById('after_fajr_maghrib', now: DateTime(2026, 1, 1, 5))!.id,
      'after_fajr',
    );
    expect(
      adhkarById('after_fajr_maghrib', now: DateTime(2026, 1, 1, 18))!.id,
      'after_maghrib',
    );
    expect(adhkarById('nothing'), isNull);
  });

  testWidgets('تبويبات الصلوات تنقلك بين أذكار كل صلاة، وزر الصوت موجود', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(412, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: AdhkarListScreen(category: cat('after_dhuhr')),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('أذكار بعد الظهر'), findsOneWidget);
    expect(find.byKey(const ValueKey('dhikr_listen')), findsWidgets);
    // ١.١٥.١ (أحمد: «الدائره لي حددتها كل مضمونها شيلة»): لا أزرار صلوات ولا
    // زر «التسبيح خطوة خطوة» فوق القائمة، بس أذكار هالصلاة
    expect(find.byKey(const ValueKey('prayer_tab_after_fajr')), findsNothing);
    expect(find.text('التسبيح بعد الصلاة خطوة خطوة'), findsNothing);

    await s.setAdhkarAudio(false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('dhikr_listen')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  // ملاحظة أحمد: صفة 33/33/34 وصفة 10/10/10 مو ضرورية، بطاقة التسبيح تكفي
  test('صفتي التسبيح الإضافيتين انشالت من أذكار كل الصلوات', () {
    for (final id in kAfterPrayerIds) {
      final c = cat(id);
      for (final d in [...c.items, ...c.more]) {
        expect((d.title ?? '').contains('صفة ثانية للتسبيح'), isFalse);
        expect((d.title ?? '').contains('صفة ثالثة للتسبيح'), isFalse);
        expect((d.text ?? '').contains('(١٠)'), isFalse);
        expect((d.text ?? '').contains('(٣٤)'), isFalse);
      }
    }
  });
}
