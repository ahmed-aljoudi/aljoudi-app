import 'dart:io';

import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// «صوت مع مصحف»: الضغطة المطوّلة على آية ما بيها «التفسير»
/// (التفسير صار قسم وحده بالاستماع)، والقراءة العادية يبقى بيها.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  Future<void> pump(WidgetTester tester, {required bool listening}) async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.binding.setSurfaceSize(const Size(412, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: VerseSheet(
                  listening: listening,
                  surah: 2,
                  ayah: 8,
                  text: QuranService.verse(2, 8),
                  reference: QuranService.reference(2, 8, 8),
                  onShare: (_) async {},
                  onCopy: () async {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('صوت مع مصحف: ماكو زر التفسير ولا تبويبه', (tester) async {
    await pump(tester, listening: true);
    expect(find.byKey(const ValueKey('verse_quick_tafsir')), findsNothing);
    for (final k in [
      'verse_quick_listen',
      'verse_reciter_line',
      'verse_quick_rules',
      'verse_quick_translation',
      'verse_quick_repeat',
      'verse_quick_share',
      'fav_ayah_btn',
    ]) {
      expect(find.byKey(ValueKey(k)), findsOneWidget, reason: k);
    }
    // الترجمة تفتح النافذة الكاملة: بيها «الآية» و«الترجمة» بس
    await tester.tap(find.byKey(const ValueKey('verse_quick_translation')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('التفسير'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('القراءة العادية: التفسير المكتوب يبقى، والصوتي ما يطلع', (
    tester,
  ) async {
    await pump(tester, listening: false);
    expect(find.byKey(const ValueKey('verse_quick_tafsir')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('verse_quick_tafsir')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('التفسير'), findsWidgets);
    expect(find.byKey(const ValueKey('audio_tafsir')), findsNothing);
    expect(find.text('اسمع تفسير السورة'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  test('المصحف يمرر «صوت مع مصحف» للنافذة', () {
    final src = File(
      'lib/screens/quran/quran_reader_screen.dart',
    ).readAsStringSync();
    expect(
      src.contains('VerseSheet(\n        listening: widget.listening,'),
      isTrue,
    );
    // ولا زر تفسير بشريط الاستماع داخل المصحف
    expect(src.toLowerCase().contains('tafsir'), isFalse);
    // التفسير بالصوت بقسم «التفسير» بالاستماع بس
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.contains('/l10n/')) continue;
      final t = f.readAsStringSync();
      if (t.contains('audioTafsirFor(') || t.contains('playTafsirSection(')) {
        expect(
          f.path.endsWith('listen_screen.dart') ||
              f.path.endsWith('media_api.dart') ||
              f.path.endsWith('player_service.dart'),
          isTrue,
          reason: f.path,
        );
      }
    }
  });
}
