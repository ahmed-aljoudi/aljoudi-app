// أحمد ٣١ ك١: «ملاحظتي» على الآيات المحفوظة بـ«محفوظاتي»، وتدخل بالنسخة
// الاحتياطية. الحذف ضغطتين ويا تأكيد.
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/quran/bookmarks_screen.dart';
import 'package:aljoodi/services/backup_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(QuranService.load);

  test('saved, trimmed, empty deletes, in backup', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = SettingsService(p);
    expect(s.ayahNote(13, 28), isNull);
    await s.setAyahNote(13, 28, '  أرجعلها كل ما يضيق صدري ');
    expect(SettingsService(p).ayahNote(13, 28), 'أرجعلها كل ما يضيق صدري');
    await s.setAyahNote(13, 28, '   ');
    expect(SettingsService(p).ayahNote(13, 28), isNull);
    expect(BackupService.deviceOnly, isNot(contains('ayahNotes')));
  });

  test('strings in every language', () {
    for (final l in kLanguages) {
      for (final k in [
        'anote_title',
        'anote_write',
        'anote_hint',
        'anote_private',
        'anote_delete',
        'anote_delete_msg',
        'common_cancel',
        'common_save',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });

  testWidgets('write, edit, delete with confirmation', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await s.toggleFavAyah(13, 28, page: 252);
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: BookmarksScreen(onOpen: (_) async {}),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('anote_add_13:28')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('anote_field')), 'تطمّنّي');
    await t.tap(find.byKey(const ValueKey('anote_save')));
    await t.pumpAndSettle();
    expect(s.ayahNote(13, 28), 'تطمّنّي');
    expect(find.text('تطمّنّي'), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('anote_13:28')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('anote_delete')));
    await t.pumpAndSettle();
    // التأكيد: «لا» يخليها
    await t.tap(find.text(Strings.get('ar', 'confirm_no')).last);
    await t.pumpAndSettle();
    expect(s.ayahNote(13, 28), 'تطمّنّي');
    await t.tap(find.byKey(const ValueKey('anote_delete')));
    await t.pumpAndSettle();
    await t.tap(find.text(Strings.get('ar', 'confirm_yes')).last);
    await t.pumpAndSettle();
    expect(s.ayahNote(13, 28), isNull);
    expect(find.byKey(const ValueKey('anote_add_13:28')), findsOneWidget);
  });
}
