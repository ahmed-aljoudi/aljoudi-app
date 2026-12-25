import 'dart:io';

import 'package:aljoodi/data/ayah_reciters.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/ayah_audio_store.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// 1.14.4 (أحمد ٢٥ ك١): الاستماع خمس أقسام كل واحد وحده، الآيات تنحفظ
/// بالتلفون وهي تشتغل، ودكّة على أي آية والقارئ يقرا منها
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
    await QuranService.load();
  });

  Future<SettingsService> screen(
    WidgetTester t,
    Widget home, {
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedOffered': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 900));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(textDirection: TextDirection.rtl, child: home),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    return s;
  }

  Future<void> finish(WidgetTester t) async {
    PlayerService.playingAyah.value = null;
    PlayerService.isPlaying.value = false;
    PlayerService.now.value = null;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
    await t.binding.setSurfaceSize(null);
  }

  testWidgets('خمس أقسام بالاسم، وكل واحد يختار نفسه', (t) async {
    final s = await screen(
      t,
      const Scaffold(body: MushafListenCard(reciters: [])),
    );
    for (final (k, label) in [
      ('mushaf', 'صوت مع مصحف'),
      ('tafsir', 'التفسير'),
      ('audio', 'صوت فقط'),
      ('live', 'البث المباشر'),
      ('radio', 'الإذاعات'),
    ]) {
      final tile = find.byKey(ValueKey('listen_mode_$k'));
      expect(tile, findsOneWidget, reason: k);
      expect(
        find.descendant(of: tile, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
      await t.tap(tile);
      await t.pump();
      expect(s.listenMode, k);
      final recitation = k == 'mushaf' || k == 'tafsir' || k == 'audio';
      // كمّل واختار سورة بس بأقسام التلاوة، مو بالبث والإذاعات
      expect(
        find.byKey(const ValueKey('listen_pick_surah')),
        recitation ? findsOneWidget : findsNothing,
        reason: k,
      );
    }
    // صوت فقط / مع المصحف يبقى يحفظ الاختيار القديم
    await t.tap(find.byKey(const ValueKey('listen_mode_audio')));
    await t.pump();
    expect(s.listenWithMushaf, isFalse);
    await t.tap(find.byKey(const ValueKey('listen_mode_mushaf')));
    await t.pump();
    expect(s.listenWithMushaf, isTrue);
    // الأساس: مع المصحف (المستخدم القديم ما يتغيّر عليه شي)
    SharedPreferences.setMockInitialValues({'listenWithMushaf': false});
    final old = SettingsService(await SharedPreferences.getInstance());
    expect(old.listenMode, 'audio');
    await finish(t);
  });

  testWidgets('نفس السورة اللي وقف بيها: يختار من أولها لو من الآية', (
    t,
  ) async {
    await screen(
      t,
      const Scaffold(body: MushafListenCard(reciters: [])),
      prefs: {
        'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":18,"a":10}',
      },
    );
    Future<void> pick() async {
      await t.tap(find.byKey(const ValueKey('listen_pick_surah')));
      await t.pump(const Duration(milliseconds: 800));
      await t.enterText(
        find.byKey(const ValueKey('surah_search_field')),
        'الكهف',
      );
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.byKey(const ValueKey('surah_pick_18')));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    QuranReaderScreen reader() => t.widget<QuranReaderScreen>(
      find.byType(QuranReaderScreen, skipOffstage: false).last,
    );

    await pick();
    expect(find.text('كمّل من الآية ١٠'), findsOneWidget);
    expect(find.byKey(const ValueKey('listen_from_start')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('listen_from_start')));
    await t.pump(const Duration(milliseconds: 800));
    expect(reader().listenFrom, (18, 1));
    Navigator.of(
      t.element(find.byType(QuranReaderScreen, skipOffstage: false)),
    ).pop();
    await t.pump(const Duration(milliseconds: 800));
    await pick();
    await t.tap(find.byKey(const ValueKey('listen_from_stop')));
    await t.pump(const Duration(milliseconds: 800));
    expect(reader().listenFrom, (18, 10));
    expect(reader().initialPage, QuranService.pageOf(18, 10));
    await finish(t);
  });

  testWidgets('قسم التفسير: سطر لكل سورة بالاسم وزر تشغيل', (t) async {
    await screen(
      t,
      Scaffold(
        body: ListView(
          children: [for (var n = 1; n <= 3; n++) TafsirSurahTile(surah: n)],
        ),
      ),
    );
    expect(find.byKey(const ValueKey('tafsir_surah_1')), findsOneWidget);
    expect(find.text('سورة الفاتحة'), findsOneWidget);
    expect(find.text('سورة البقرة'), findsOneWidget);
    expect(find.text('تشغيل'), findsNWidgets(3));
    await finish(t);
  });

  testWidgets('دكّة قصيرة تشغّل من الآية، والمطوّلة تبقى للمساعدات', (t) async {
    var short = 0, long = 0;
    final r = TapOrLongPress()
      ..onShortTap = (() => short++)
      ..onLongPress = () => long++;
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Text.rich(
            TextSpan(text: 'بِسۡمِ ٱللَّهِ', recognizer: r),
            style: const TextStyle(fontSize: 40),
          ),
        ),
      ),
    );
    await t.tap(find.byType(Text));
    await t.pump(const Duration(milliseconds: 600));
    expect((short, long), (1, 0));
    await t.longPress(find.byType(Text));
    await t.pump(const Duration(milliseconds: 600));
    expect((short, long), (1, 1));
    r.dispose();
  });

  test('آية تنحفظ بالتلفون (ملف mp3 حقيقي بس، مو صفحة خطأ)', () async {
    final dir = Directory.systemTemp.createTempSync('ayah_keep');
    AyahAudioStore.debugDir = dir;
    final mp3 = [0x49, 0x44, 0x33, ...List.filled(2000, 1)];
    AyahAudioStore.clientFactory = () => MockClient(
      (req) async => req.url.path.endsWith('2.mp3')
          ? http.Response.bytes(mp3, 200)
          : http.Response('<html>error</html>', 200),
    );
    final r = kAyahReciters.first;
    final c = AyahAudioStore.newClient();
    expect(await AyahAudioStore.saveOne(c, r, 2), isTrue);
    expect(AyahAudioStore.localFile(r.id, 2), isNotNull);
    expect(await AyahAudioStore.saveOne(c, r, 3), isFalse);
    expect(AyahAudioStore.localFile(r.id, 3), isNull);
    AyahAudioStore.debugDir = null;
    AyahAudioStore.clientFactory = http.Client.new;
    dir.deleteSync(recursive: true);
  });

  test('الاستماع من النت يحفظ الجاي قدّامه ويبدّله بنسخة الجهاز', () {
    final src = File('lib/services/player_service.dart').readAsStringSync();
    expect(
      src.contains('unawaited(_keepAhead(gen, reciter, items, saveData))'),
      isTrue,
    );
    expect(src.contains('player.insertAudioSource('), isTrue);
    expect(src.contains('AudioSource.file(f.path, tag: it.tag)'), isTrue);
    // ما يمس الشغّالة ولا اللي بعدها مباشرة
    expect(src.contains('k < (player.currentIndex ?? 0) + 2'), isTrue);
    // أي تشغيل ثاني يوقفه
    expect(src.contains('_keepGen++;'), isTrue);
    expect(PlayerService.keepAyat, isTrue);
  });

  test('اختيار «احفظ الآيات بالتلفون» بالإعدادات، مشغّل بالأساس', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.ayahKeep, isTrue);
    await s.setAyahKeep(false);
    expect(PlayerService.keepAyat, isFalse);
    await s.setAyahKeep(true);
    expect(PlayerService.keepAyat, isTrue);
    final ui = File('lib/screens/settings_screen.dart').readAsStringSync();
    expect(ui.contains("ValueKey('ayah_keep_switch')"), isTrue);
  });

  test('قسم «مع المصحف» بيه قرّاؤه وتنزيلهم، والبث والإذاعات قسمين', () {
    final src = File('lib/screens/audio/listen_screen.dart').readAsStringSync();
    expect(src.contains('AyahReciterCard(reciter: r)'), isTrue);
    expect(src.contains("LivePanel(part: 'tv')"), isTrue);
    expect(src.contains("LivePanel(part: 'radio')"), isTrue);
    final reader = File(
      'lib/screens/quran/quran_reader_screen.dart',
    ).readAsStringSync();
    expect(reader.contains('onListenFrom: widget.listenFrom != null'), isTrue);
  });
}
