// أحمد ٣١ ك١: «ضيف عداد القضاء» داخل «إنجاز اليوم»: يكتب كم صلاة عليه
// وينقص كل ما يقضي وحدة. اختياري ومطفّى بالأصل، والشكل الأصلي ما يتغير.
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/goals/today_screen.dart';
import 'package:aljoodi/services/backup_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  test(
    'on by default (أحمد: «كلهم يطلعون»), count saved, never below zero, in backup',
    () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final s = SettingsService(p);
      expect(s.prayerQadaOn, isTrue);
      expect(s.prayerQada, 0);
      await s.setPrayerQadaOn(false);
      expect(SettingsService(p).prayerQadaOn, isFalse, reason: 'إخفاؤه ينحفظ');
      await s.setPrayerQadaOn(true);
      await s.setPrayerQada(-5);
      expect(s.prayerQada, 0);
      await s.setPrayerQada(120);
      final s2 = SettingsService(p);
      expect(s2.prayerQadaOn, isTrue);
      expect(s2.prayerQada, 120);
      expect(BackupService.deviceOnly, isNot(contains('prayerQada')));
      expect(BackupService.deviceOnly, isNot(contains('prayerQadaOn')));
    },
  );

  test('all strings in every language', () {
    for (final l in kLanguages) {
      for (final k in [
        'pqada_title',
        'pqada_hint',
        'pqada_one',
        'pqada_type',
        'pqada_hide',
        'pqada_add',
        'common_cancel',
        'common_save',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
      expect(
        Strings.get(l.code, 'pqada_left', {'n': 7}),
        contains('7'),
        reason: l.code,
      );
    }
  });

  testWidgets('add, count down, type a number, hide', (tester) async {
    // اللي شاله قبل: يرجّعه بزر الإضافة
    SharedPreferences.setMockInitialValues({'prayerQadaOn': false, 'homeAllShown1173': true});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: TodayScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('pqada_one')), findsNothing);
    final add = find.byKey(const ValueKey('pqada_add'));
    await tester.scrollUntilVisible(add, 200);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(s.prayerQadaOn, isTrue);
    expect(find.byKey(const ValueKey('pqada_add')), findsNothing);

    final plus = find.byKey(const ValueKey('pqada_plus'));
    await tester.scrollUntilVisible(plus, -100);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(s.prayerQada, 1);
    await tester.tap(plus);
    await tester.pumpAndSettle();
    expect(s.prayerQada, 2);
    await tester.tap(find.byKey(const ValueKey('pqada_one')));
    await tester.pump();
    expect(s.prayerQada, 1);

    await tester.tap(find.byKey(const ValueKey('pqada_type')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('pqada_field')), '٣٥٠');
    await tester.tap(find.byKey(const ValueKey('pqada_save')));
    await tester.pumpAndSettle();
    expect(s.prayerQada, 350);

    await tester.tap(find.byKey(const ValueKey('pqada_hide')));
    await tester.pumpAndSettle();
    expect(s.prayerQadaOn, isFalse);
    expect(s.prayerQada, 350);
  });
}
