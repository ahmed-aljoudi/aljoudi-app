import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/settings/home_customize_screen.dart';
import 'package:aljoodi/screens/prayer_tasbeeh_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/config/library_config.dart';
import 'package:aljoodi/screens/library/library_screen.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/about_screen.dart';
import 'package:aljoodi/screens/adhkar/adhkar_menu_screen.dart';
import 'package:aljoodi/screens/contact_screen.dart';
import 'package:aljoodi/screens/fasting/fasting_screen.dart';
import 'package:aljoodi/screens/fasting/ramadan_screen.dart';
import 'package:aljoodi/screens/prayer_times_screen.dart';
import 'package:aljoodi/screens/qibla_screen.dart';
import 'package:aljoodi/screens/quran/bookmarks_screen.dart';
import 'package:aljoodi/screens/quran/khatma_screen.dart';
import 'package:aljoodi/screens/quran/hifz_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/surah_list_screen.dart';
import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';
import 'package:aljoodi/screens/settings/appearance_screen.dart';
import 'package:aljoodi/screens/settings/iqama_screen.dart';
import 'package:aljoodi/screens/settings/silent_screen.dart';
import 'package:aljoodi/screens/share_reminder_screen.dart';
import 'package:aljoodi/screens/settings/location_screen.dart';
import 'package:aljoodi/screens/settings/reminders_screen.dart';
import 'package:aljoodi/screens/settings/widget_screen.dart';
import 'package:aljoodi/screens/share_app_screen.dart';
import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aljoodi/screens/friday/friday_screen.dart';
import 'package:aljoodi/screens/kids/kids_screen.dart';
import 'package:aljoodi/screens/places/places_screen.dart';
import 'package:aljoodi/screens/prayers/forbidden_times_screen.dart';
import 'package:aljoodi/screens/prayers/prayer_types_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// يفتح الشاشات الرئيسية بالنهاري والليلي وبكل لغة ويتأكد ما بيها أخطاء
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  for (final big in [false, true]) {
    for (final dark in [false, true]) {
      for (final lang in kLanguages.map((l) => l.code)) {
        final palette =
            kPalettes[(kLanguages.indexWhere((l) => l.code == lang) +
                        (dark ? 1 : 0) +
                        (big ? 2 : 0)) %
                    kPalettes.length]
                .id;
        for (final entry in {
          'home': (BuildContext c) => HomeScreen(onOpenTab: (_) {}),
          'home_custom': (BuildContext c) => const HomeCustomizeScreen(),
          'settings': (BuildContext c) => const SettingsScreen(),
          'tajweed': (BuildContext c) =>
              const ListenSectionScreen(mode: 'tajweed'),
          'surahs': (BuildContext c) => const SurahListScreen(),
          'reader': (BuildContext c) => const QuranReaderScreen(initialPage: 3),
          'adhkar': (BuildContext c) => const AdhkarMenuScreen(),
          'adhkar_group': (BuildContext c) =>
              const AdhkarGroupScreen(group: AdhkarGroup.life),
          'prayers': (BuildContext c) => const PrayerTimesScreen(),
          'qibla': (BuildContext c) => const QiblaScreen(active: false),
          'tasbeeh': (BuildContext c) => const TasbeehScreen(),
          'prayer_tasbeeh': (BuildContext c) => const PrayerTasbeehScreen(),
          'adhkar_night': (BuildContext c) => AdhkarListScreen(
            category: kAdhkar.firstWhere((x) => x.id == 'night'),
          ),
          'adhkar_after_prayer': (BuildContext c) => AdhkarListScreen(
            category: kAdhkar.firstWhere((x) => x.id == 'after_dhuhr'),
          ),
          'fasting': (BuildContext c) => const FastingScreen(),
          'ramadan': (BuildContext c) => const RamadanScreen(),
          'khatma': (BuildContext c) => KhatmaScreen(onOpen: (_) async {}),
          'hifz': (BuildContext c) => const HifzScreen(surah: 112),
          'bookmarks': (BuildContext c) =>
              BookmarksScreen(onOpen: (_) async {}),
          'friday': (BuildContext c) => const FridayScreen(),
          'places': (BuildContext c) => const PlacesScreen(),
          'kids': (BuildContext c) => const KidsScreen(),
          'kids_wudu': (BuildContext c) => KidsScreen.screenFor('wudu'),
          'kids_prayer': (BuildContext c) => KidsScreen.screenFor('prayer'),
          'kids_surahs': (BuildContext c) => KidsScreen.screenFor('surahs'),
          'kids_surah': (BuildContext c) =>
              const KidSurahScreen(surah: 112, color: Color(0xFF5DADE2)),
          'kids_pillars': (BuildContext c) => KidsScreen.screenFor('pillars'),
          'kids_duas': (BuildContext c) => KidsScreen.screenFor('duas'),
          'kids_prophets': (BuildContext c) => KidsScreen.screenFor('prophets'),
          'kids_stars': (BuildContext c) => KidsScreen.screenFor('stars'),
          'prayer_types': (BuildContext c) => const PrayerTypesScreen(),
          'forbidden': (BuildContext c) => const ForbiddenTimesScreen(),
          'about': (BuildContext c) => const AboutScreen(),
          'contact': (BuildContext c) => const ContactScreen(),
          'share': (BuildContext c) => const ShareAppScreen(),
          'reminders': (BuildContext c) => const RemindersScreen(),
          'widget_screen': (BuildContext c) => const WidgetScreen(),
          'sounds': (BuildContext c) => const AlertSoundsScreen(),
          'location': (BuildContext c) => const LocationScreen(),
          'iqama': (BuildContext c) => const IqamaScreen(),
          'silent': (BuildContext c) => const SilentScreen(),
          'remind': (BuildContext c) => const ShareReminderScreen(),
          'icon': (BuildContext c) => const AppIconScreen(),
          'library': (BuildContext c) => const LibraryScreen(),
          'tafsir_book': (BuildContext c) =>
              TafsirBookScreen(edition: LibraryConfig.tafsirs.first),
        }.entries) {
          testWidgets('${entry.key} $lang dark=$dark big=$big', (tester) async {
            SharedPreferences.setMockInitialValues({
              'language': lang,
              'appTheme': dark ? 'dark' : 'light',
              'onboardingDone': true,
              'iqamaOn': big,
              'silentOn': true,
              'silentMode': big ? 'silent' : 'vibrate',
              'colorTheme': palette,
              // الرئيسية: ٤ مربعات بالسطر مع خط كبير، وبطاقات مخفية حتى تبين الشبكة
              'homeCols': big ? 4 : 2,
              'homeAllShown1173': true,
              if (big)
                'homeHidden': <String>[
                  'card_prayers',
                  'card_continue',
                  'card_dua',
                ],
            });
            final prefs = await SharedPreferences.getInstance();
            final s = SettingsService(prefs);
            AppTheme.applyDark(dark);
            AppTheme.applyPalette(palette);
            await tester.binding.setSurfaceSize(
              big ? const Size(360, 780) : const Size(420, 900),
            );
            final errors = <String>[];
            final old = FlutterError.onError;
            FlutterError.onError = (d) => errors.add(d.toString());
            await tester.pumpWidget(
              AppScope(
                settings: s,
                child: MaterialApp(
                  theme: AppTheme.light(font: AppTheme.fontFor(lang)),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(big ? 1.3 : 1.0)),
                    child: child!,
                  ),
                  home: Directionality(
                    textDirection: Strings.isRtl(lang)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    child: Builder(builder: entry.value),
                  ),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 100));
            FlutterError.onError = old;
            expect(errors, isEmpty, reason: errors.join('\n'));
            await tester.pumpWidget(const SizedBox());
          });
        }
      }
    }
  }
}
