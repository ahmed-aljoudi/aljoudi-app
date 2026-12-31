// أحمد ٣١ ك١: «شارك كصورة» للأدعية والأحاديث والأذكار، ويا المصدر دائمًا.
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/quran/ayah_card_screen.dart';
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

  Future<void> pump(WidgetTester t, Widget home) async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(400, 900));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 100));
  }

  test('label in every language', () {
    for (final l in kLanguages) {
      expect(Strings.get(l.code, 'share_as_image'), isNot('share_as_image'));
    }
  });

  testWidgets('a dhikr opens the card with its source', (t) async {
    final c = adhkarById('morning')!;
    await pump(t, AdhkarListScreen(category: c));
    final btn = find.byKey(const ValueKey('dhikr_image')).first;
    await t.ensureVisible(btn);
    await t.pumpAndSettle();
    await t.tap(btn);
    await t.pumpAndSettle();
    expect(find.byType(AyahCardScreen), findsOneWidget);
    final ref = t.widget<Text>(find.byKey(const ValueKey('card_reference')));
    expect(ref.data, isNotEmpty);
  });

  testWidgets('hadith card: quotes and source, not Quran brackets', (t) async {
    await pump(
      t,
      const AyahCardScreen(
        text: 'لَا تَغْضَبْ',
        reference: 'رواه البخاري (٦١١٦)',
        quran: false,
        hadith: true,
      ),
    );
    expect(find.text('«لَا تَغْضَبْ»'), findsOneWidget);
    expect(find.text('رواه البخاري (٦١١٦)'), findsOneWidget);
    expect(find.text(Strings.get('ar', 'share_as_image')), findsOneWidget);
  });
}
