import 'dart:io';

import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';
import 'package:aljoodi/screens/adhkar/after_prayer_hub_screen.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/goals/goals_screen.dart';
import 'package:aljoodi/screens/goals/today_screen.dart';
import 'package:aljoodi/screens/hadith/hadith_screens.dart';
import 'package:aljoodi/screens/heart_screen.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/screens/lessons/lessons_screen.dart';
import 'package:aljoodi/screens/prayer_times_screen.dart';
import 'package:aljoodi/screens/quran/bookmarks_screen.dart';
import 'package:aljoodi/screens/quran/journal_screen.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/settings/home_customize_screen.dart';
import 'package:aljoodi/screens/settings/reminders_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/screens/tarteel/hifz_test_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// ١ ك٢ ٢٠٢٧ (أحمد: «راجع البرنامج وطلع المشاكل»): أصغر تلفون (320×640)
/// بكل اللغات، للشاشات الجديدة والرئيسية. ما لازم يطلع أي خطأ رسم أو خروج نص.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });
  final report = <String>[];
  tearDownAll(() {
    final f = File('build/audit_small_screens.txt');
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(report.join('\n'));
  });

  final screens = <String, Widget Function()>{
    'home': () => HomeScreen(onOpenTab: (_) {}),
    'home_custom': () => const HomeCustomizeScreen(),
    'heart': () => const HeartScreen(),
    'heart_sad': () => const HeartStateScreen(index: 2),
    'wish': () => const HeartScreen(wishes: true),
    'wish_ilm': () => const HeartStateScreen(index: 6, wishes: true),
    'home_heart_box': () => HeartHomeButton(onTap: () {}, onWish: () {}),
    'journal': () => const JournalScreen(),
    'hifz_test': () => const HifzTestScreen(seed: 1),
    'goals': () => const GoalsScreen(),
    'today': () => const TodayScreen(),
    'after_prayer': () => const AfterPrayerHubScreen(),
    'tarteel': () => const TarteelHomeScreen(),
    'hadith': () => const HadithHomeScreen(),
    'lessons': () => const LessonsScreen(),
    'lock_settings': () => const LockSettingsScreen(),
    'listen': () => const ListenScreen(),
    'settings': () => const SettingsScreen(),
    'reminders': () => const RemindersScreen(),
    'prayers': () => const PrayerTimesScreen(),
    'adhkar': () => const AdhkarMenuScreen(),
    'adhkar_morning': () => AdhkarListScreen(
      category: kAdhkar.firstWhere((x) => x.id == 'morning'),
    ),
    'surahs': () => const SurahListScreen(),
    'bookmarks': () => BookmarksScreen(onOpen: (_) async {}),
    'tasbeeh': () => const TasbeehScreen(),
  };

  for (final (w, h, scale) in [(320.0, 640.0, 1.0), (360.0, 780.0, 1.3)]) {
    for (final lang in kLanguages.map((l) => l.code)) {
      for (final e in screens.entries) {
        testWidgets('${w.toInt()}x$scale ${e.key} $lang', (tester) async {
          SharedPreferences.setMockInitialValues({
            'language': lang,
            'onboardingDone': true,
            'homeAllShown1173': true,
            'heartOn': true,
            'prayerQadaOn': true,
          });
          final prefs = await SharedPreferences.getInstance();
          final s = SettingsService(prefs);
          await tester.binding.setSurfaceSize(Size(w, h));
          final errors = <String>[];
          final old = FlutterError.onError;
          FlutterError.onError = (d) {
            errors.add(d.exceptionAsString());
            if (Platform.environment['AUDIT_FULL'] != null) debugPrint('$d');
          };
          await tester.pumpWidget(
            AppScope(
              settings: s,
              child: MaterialApp(
                theme: AppTheme.light(font: AppTheme.fontFor(lang)),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: Directionality(
                  textDirection: Strings.isRtl(lang)
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  child: Builder(builder: (_) => e.value()),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          FlutterError.onError = old;
          for (final x in errors.toSet()) {
            report.add(
              '${w.toInt()}x$scale\t${e.key}\t$lang\t${x.split('\n').first}',
            );
          }
          await tester.pumpWidget(const SizedBox());
          expect(errors, isEmpty, reason: errors.join('\n'));
        });
      }
    }
  }
}
