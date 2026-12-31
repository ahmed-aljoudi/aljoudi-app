// أحمد ٣١ ك١: «مذكراتي» بـ«محفوظاتي»: على الجهاز فقط، وما تدخل بالنسخة
// الاحتياطية إلا إذا اختار. الحذف ضغطتين ويا تأكيد.
import 'dart:convert';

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

  test('saved; left out of backup unless chosen; restore keeps it', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = SettingsService(p);
    await s.saveJournalEntry(
      JournalEntry('1', DateTime(2026, 12, 31), ' هلا '),
    );
    await s.saveJournalEntry(JournalEntry('2', DateTime(2026, 12, 31), '  '));
    expect(SettingsService(p).journal.single.text, 'هلا');
    expect(s.journalInBackup, isFalse);

    final off = BackupService.encode(p);
    expect(off, isNot(contains('هلا')));
    await s.setJournalInBackup(true);
    final on = BackupService.encode(p);
    expect(on, contains('هلا'));

    // نسخة بدون مذكرات ما تمسح المذكرات اللي بالجهاز
    final data = (jsonDecode(off) as Map)['data'] as Map;
    expect(data.containsKey('journal'), isFalse);
    expect(await BackupService.restore(p, off), greaterThan(0));
    expect(SettingsService(p).journal.single.text, 'هلا');
  });

  test('strings in every language', () {
    for (final l in kLanguages) {
      for (final k in [
        'journal_title',
        'journal_open_hint',
        'journal_private',
        'journal_backup',
        'journal_backup_hint',
        'journal_new',
        'journal_hint',
        'journal_empty',
        'journal_delete',
        'journal_delete_msg',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });

  testWidgets('open from «محفوظاتي», write, edit, delete', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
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
    expect(find.text(Strings.get('ar', 'bookmarks_empty')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('open_journal')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('journal_new')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('journal_field')), 'الحمد لله');
    await t.tap(find.byKey(const ValueKey('journal_save')));
    await t.pumpAndSettle();
    expect(s.journal.single.text, 'الحمد لله');
    final id = s.journal.single.id;

    await t.tap(find.byKey(ValueKey('journal_$id')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('journal_field')), 'تعديل');
    await t.tap(find.byKey(const ValueKey('journal_save')));
    await t.pumpAndSettle();
    expect(s.journal.single.text, 'تعديل');
    expect(s.journal.single.id, id);

    await t.tap(find.byKey(ValueKey('journal_$id')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('journal_delete')));
    await t.pumpAndSettle();
    await t.tap(find.text(Strings.get('ar', 'confirm_yes')).last);
    await t.pumpAndSettle();
    expect(s.journal, isEmpty);
  });
}
