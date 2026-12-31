// أحمد ٣١ ك١: «اي ضيفها»: ترجمات «حصن المسلم» من IslamHouse.com تحت كل ذكر
// بلغة المستخدم، كما نُشرت، ويا المصدر ورابط الصفحة.
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/data/hisn_translations.dart';
import 'package:aljoodi/data/opendua_data.dart';
import 'package:aljoodi/data/places.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('every translation belongs to one of our own dhikr texts', () {
    final ours = <String>{
      for (final c in [...kAdhkar, ...kPlaceHome, ...kPlaceMosque])
        for (final d in [...c.items, ...c.more])
          if (d.text != null && d.quran == null) openDuaKey(d.text!),
    };
    final ui = {for (final l in kLanguages) l.code};
    expect(kHisnMeanings.length, 19);
    for (final e in kHisnMeanings.entries) {
      expect(ui, contains(e.key), reason: 'not an app language: ${e.key}');
      expect(e.value.length, greaterThan(60), reason: e.key);
      for (final k in e.value.keys) {
        expect(ours, contains(k), reason: '${e.key}: $k');
      }
    }
  });

  test('texts are clean: no footnote numbers, no Latin transliteration', () {
    final fn = RegExp(r'[\[［]\d+[\]］]');
    final translit = RegExp(
      r'^\W*(allah[uü]mm[ae]|all[āa]humm|subh[āa]n|alhamd|astaghfir|eûzu)',
      caseSensitive: false,
    );
    final arabicRun = RegExp('[\u0621-\u064A]{3,}');
    for (final e in kHisnMeanings.entries) {
      for (final v in e.value.values) {
        expect(v.trim(), isNotEmpty);
        expect(fn.hasMatch(v), isFalse, reason: '${e.key}: $v');
        expect(translit.hasMatch(v), isFalse, reason: '${e.key}: $v');
        if (!const {'fa', 'ps', 'ur'}.contains(e.key)) {
          expect(arabicRun.hasMatch(v), isFalse, reason: '${e.key}: $v');
        }
      }
    }
  });

  test('page link and version for the credit', () {
    expect(hisnPageUrl('tr'), 'https://islamenc.com/tr/books/24');
    expect(kHisnVersion, '5.0');
    for (final l in kLanguages) {
      expect(Strings.get(l.code, 'dl_adhan_source'), isNot('dl_adhan_source'));
    }
  });

  Future<void> pump(WidgetTester t, String lang) async {
    SharedPreferences.setMockInitialValues({'language': lang});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(400, 1400));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor(lang)),
          home: Directionality(
            textDirection: Strings.isRtl(lang)
                ? TextDirection.rtl
                : TextDirection.ltr,
            child: AdhkarListScreen(category: adhkarById('waking')!),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('Turkish: the Turkish meaning with its source, not English', (
    t,
  ) async {
    await pump(t, 'tr');
    expect(find.byKey(const ValueKey('dhikr_meaning_hisn')), findsWidgets);
    expect(find.byKey(const ValueKey('hisn_source')), findsWidgets);
    expect(find.text('Kaynak: IslamHouse.com'), findsWidgets);
    final shown = t
        .widgetList<Text>(find.byKey(const ValueKey('dhikr_meaning_hisn')))
        .map((w) => w.data)
        .toSet();
    expect(shown.every(kHisnMeanings['tr']!.values.contains), isTrue);
  });

  testWidgets('English keeps OpenDua; Arabic shows no meaning', (t) async {
    await pump(t, 'en');
    expect(find.byKey(const ValueKey('dhikr_meaning_hisn')), findsNothing);
    expect(find.byKey(const ValueKey('dhikr_meaning')), findsWidgets);
    await pump(t, 'ar');
    expect(find.byKey(const ValueKey('dhikr_meaning_hisn')), findsNothing);
    expect(find.byKey(const ValueKey('dhikr_meaning')), findsNothing);
  });

  testWidgets('German (no IslamHouse translation): English OpenDua stays', (
    t,
  ) async {
    await pump(t, 'de');
    expect(find.byKey(const ValueKey('dhikr_meaning_hisn')), findsNothing);
    expect(find.byKey(const ValueKey('dhikr_meaning')), findsWidgets);
  });
}
