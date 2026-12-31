import 'dart:io';

import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/settings_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// كل قسم إعداداته بداخله، والإعدادات العامة وحدها، وكل إعداد بمكان واحد،
/// والرئيسية مربع لكل قسم بدون تكرار (أحمد ٢٥ ك١).
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  Future<void> pump(WidgetTester t, Widget w) async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 3000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: w,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
  }

  String tr(WidgetTester t, String k) {
    final BuildContext c = t.element(find.byType(ListView));
    return c.tr(k);
  }

  Future<void> done(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('الإعدادات العامة بس', (t) async {
    await pump(t, const SettingsScreen());
    for (final k in [
      'st_place',
      'st_language',
      'st_font',
      'backup_title',
      // نُقلت للإعدادات العامة (أحمد ٢٦ ك١: «انقلها للرئيسية»، «انقلهن وياها»)
      'st_notify_at_adhan',
      'st_alert_sounds',
      'reliability_title',
    ]) {
      // «لغة التطبيق · Language» (أحمد ٣١ ك١: اختيار اللغة أوضح)
      expect(find.textContaining(tr(t, k)), findsWidgets, reason: k);
    }
    for (final k in [
      // ترتيب الرئيسية صار من زر القلم بالرئيسية بس (أحمد: «شيل السطر»)
      'home_custom_title',
      'st_method',
      'iqama_title',
      'st_reminders',
      'st_reciter',
      'mushafs_title',
      'mushaf_settings',
      'st_translation',
      'st_tafsir',
      'ayah_keep',
      'tarteel_settings',
      'tasbeeh_settings',
      'ramadan_settings',
      'qibla_options',
      'car_dua_notif',
    ]) {
      expect(find.text(tr(t, k)), findsNothing, reason: k);
    }
    await done(t);
  });

  testWidgets('كل قسم إعداداته', (t) async {
    final want = {
      'prayer': ['st_method', 'st_offsets', 'iqama_title', 'silent_title'],
      'adhkar': ['st_reminders', 'adhkar_auto_next'],
      'listen_mushaf': ['follow_audio', 'ayah_keep', 'ayah_save_data'],
      'listen_audio': ['audio_downloads'],
      'quran': ['mushafs_title'],
    };
    for (final e in want.entries) {
      await pump(t, SectionSettingsScreen(kind: e.key));
      final BuildContext ctx = t.element(find.byType(ListView));
      for (final k in e.value) {
        expect(find.text(ctx.tr(k)), findsWidgets, reason: '${e.key} $k');
      }
      if (e.key == 'prayer') {
        // بلا تكرار: هاي صارت بالإعدادات العامة بس
        for (final k in [
          'st_notify_at_adhan',
          'st_alert_sounds',
          'reliability_title',
        ]) {
          expect(find.text(ctx.tr(k)), findsNothing, reason: 'prayer $k');
        }
      }
      await done(t);
    }
  });

  test('زر الإعدادات بكل قسم، والرئيسية مربع لكل قسم بلا تكرار', () {
    String f(String p) => File(p).readAsStringSync();
    expect(
      f('lib/screens/prayer_times_screen.dart'),
      contains(
        RegExp(r"SectionSettingsScreen\.button\(\s*context,\s*'prayer'"),
      ),
    );
    expect(
      f('lib/screens/adhkar/adhkar_menu_screen.dart'),
      contains(
        RegExp(r"SectionSettingsScreen\.button\(\s*context,\s*'adhkar'"),
      ),
    );
    expect(
      f('lib/screens/quran/surah_list_screen.dart'),
      contains(RegExp(r"SectionSettingsScreen\.button\(\s*context,\s*'quran'")),
    );
    final listen = f('lib/screens/audio/listen_screen.dart');
    expect(listen, contains(RegExp(r"button\(\s*context,\s*'listen_mushaf'")));
    expect(listen, contains(RegExp(r"button\(\s*context,\s*'listen_audio'")));
    final ids = [for (final t in kHomeTiles) t.id];
    expect(ids.toSet().length, ids.length);
    // أحمد ٣١ ك١: «شيلها من الرئيسية»: أقسام الاستماع بس بتبويب «استمع»
    for (final id in [
      'week',
      'quran',
      'tarteel',
      'adhkar',
      'l_mushaf',
      'l_tafsir',
      'l_audio',
      'tajweed',
      'l_live',
      'l_radio',
    ]) {
      expect(ids, isNot(contains(id)));
    }
    expect(ids, isNot(contains('listen')));
    expect(ids, isNot(contains('live')));
    final home = f('lib/screens/home_screen.dart');
    expect(home, isNot(contains('ListenSectionScreen(mode:')));
    expect(home, contains("ValueKey('home_week_button')"));
    final tab = f('lib/screens/audio/listen_screen.dart');
    for (final m in ['mushaf', 'tafsir', 'audio', 'tajweed', 'live', 'radio']) {
      expect(tab, contains("'$m'"));
    }
  });
}
