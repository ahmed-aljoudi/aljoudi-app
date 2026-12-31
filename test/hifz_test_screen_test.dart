// أحمد ٣١ ك١: «اختبار الحفظ» زر جديد داخل «صحّح ترتيلي». الكلمات تتغطّى
// على الشاشة بس، ونص القرآن نفسه ما يتغيّر.
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/tarteel/hifz_test_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(QuranService.load);

  test('words join back to the exact ayah text, marks never hidden', () {
    for (final s in [1, 2, 36, 112, 114]) {
      final n = QuranService.surah(s).verses.length;
      final w = hifzWords(s, 1, n);
      for (var a = 1; a <= n; a++) {
        final joined = w.where((x) => x.ayah == a).map((x) => x.text).join(' ');
        expect(
          joined,
          QuranService.verse(
            s,
            a,
            stripBasmala: true,
          ).split(' ').where((x) => x.isNotEmpty).join(' '),
        );
      }
      expect(
        w.where((x) => x.text == '\u06DE').every((x) => !x.hideable),
        isTrue,
      );
    }
  });

  test('strings in every language', () {
    for (final l in kLanguages) {
      for (final k in [
        'hifz_test',
        'hifz_easy',
        'hifz_medium',
        'hifz_hard',
        'hifz_hint',
        'hifz_shuffle',
        'hifz_reveal_all',
        'hifz_note',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
      expect(
        Strings.get(l.code, 'hifz_range', {'a': 1, 'b': 10}),
        contains('10'),
      );
      expect(
        Strings.get(l.code, 'hifzt_progress', {'n': 2, 't': 9}),
        contains('9'),
      );
    }
  });

  test('tile is inside «صحّح ترتيلي»', () {
    final src = File(
      'lib/screens/tarteel/tarteel_home_screen.dart',
    ).readAsStringSync();
    expect(src, contains("Key('tarteel_tile_hifz_test')"));
  });

  testWidgets('hide by level, tap to reveal, reveal all, pages', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(400, 1200));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: HifzTestScreen(surah: 36, seed: 7),
          ),
        ),
      ),
    );
    final words = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey &&
          '${(w.key as ValueKey).value}'.startsWith('hifz_word_'),
    );
    final medium = words.evaluate().length;
    expect(medium, greaterThan(0));
    await t.tap(find.byKey(const ValueKey('hifz_level_2')));
    await t.pump();
    expect(words.evaluate().length, greaterThan(medium));
    await t.tap(words.first);
    await t.pump();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('hifz_reveal_all')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final p = t.widget<Text>(find.byKey(const ValueKey('hifz_progress')));
    expect(p.data, startsWith('كشفت ١ '));
    await t.ensureVisible(find.byKey(const ValueKey('hifz_reveal_all')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('hifz_reveal_all')));
    await t.pump();
    expect(find.byIcon(Icons.visibility_rounded), findsNothing);
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('hifz_range')),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.byKey(const ValueKey('hifz_next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('hifz_next')));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const ValueKey('hifz_range'))).data,
      contains('٢٠'),
    );
  });
}
