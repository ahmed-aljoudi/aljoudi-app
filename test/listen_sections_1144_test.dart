import 'package:aljoodi/screens/tarteel/tarteel_recordings_screen.dart';
import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';
import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/services/alert_sounds.dart';
import 'dart:io';

import 'package:aljoodi/data/ayah_reciters.dart';
import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/ayah_audio_store.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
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

  testWidgets('الاستماع: خمس أقسام بس، وكل قسم يفتح شاشته وحده', (t) async {
    final s = await screen(t, const ListenScreen());
    // الشاشة الأولى: الأقسام بس، بلا «كمّل» ولا «اختار سورة» ولا قرّاء
    expect(find.byKey(const ValueKey('listen_pick_surah')), findsNothing);
    expect(find.byKey(const ValueKey('listen_resume')), findsNothing);
    for (final (k, label, pick, resume) in [
      ('mushaf', 'صوت مع مصحف', true, true),
      ('tafsir', 'التفسير', true, true),
      ('live', 'البث المباشر', false, false),
      ('radio', 'الإذاعات', false, false),
    ]) {
      final tile = find.byKey(ValueKey('listen_mode_$k'));
      expect(tile, findsOneWidget, reason: k);
      expect(
        find.descendant(of: tile, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
      await t.tap(tile);
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
      final sec = find.byType(ListenSectionScreen);
      expect(sec, findsOneWidget, reason: k);
      expect(t.widget<ListenSectionScreen>(sec).mode, k);
      // عنوان الشاشة اسم القسم
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(label)),
        findsOneWidget,
        reason: k,
      );
      expect(
        find.byKey(const ValueKey('listen_pick_surah')),
        pick ? findsOneWidget : findsNothing,
        reason: k,
      );
      expect(
        find.byKey(const ValueKey('listen_resume')),
        resume ? findsOneWidget : findsNothing,
        reason: k,
      );
      if (k == 'tafsir') {
        expect(find.byKey(const ValueKey('tafsir_surah_1')), findsOneWidget);
      }
      if (k == 'mushaf') {
        expect(
          find.byKey(ValueKey('rec_${kAyahReciters.first.id}')),
          findsOneWidget,
        );
      }
      expect(s.listenMode, k);
      Navigator.of(t.element(sec)).pop();
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 150));
      }
    }
    expect(find.byKey(const ValueKey('listen_mode_audio')), findsOneWidget);
    // صوت فقط / مع المصحف يبقى يحفظ الاختيار القديم
    await s.setListenMode('audio');
    expect(s.listenWithMushaf, isFalse);
    await s.setListenMode('mushaf');
    expect(s.listenWithMushaf, isTrue);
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
    expect(find.text('أكمل من الآية ١٠'), findsOneWidget);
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
    expect(
      src.contains("'live' => _list(const [LivePanel(part: 'tv')])"),
      isTrue,
    );
    expect(
      src.contains("MushafListenCard(reciters: all, mode: 'audio')"),
      isTrue,
    );
    expect(src.contains("LivePanel(part: 'radio')"), isTrue);
    final reader = File(
      'lib/screens/quran/quran_reader_screen.dart',
    ).readAsStringSync();
    expect(reader.contains('onListenFrom: widget.listenFrom != null'), isTrue);
  });

  test('كل قسم مكانه وحده: «مع المصحف» آيته و«صوت فقط» سورته', () async {
    SharedPreferences.setMockInitialValues({
      'listenLast': '{"type":"surah","reciter":5,"moshaf":1,"s":36,"ms":9000}',
      'listenLast_ayah': '{"type":"ayah","reciter":"ar.alafasy","s":18,"a":10}',
      'listenLast_surah':
          '{"type":"surah","reciter":5,"moshaf":1,"s":36,"ms":9000}',
    });
    expect((await PlayerService.lastSession(type: 'ayah'))?['s'], 18);
    expect((await PlayerService.lastSession(type: 'surah'))?['s'], 36);
    // من قبل: مكان واحد، ينفع بس لقسمه
    SharedPreferences.setMockInitialValues({
      'listenLast': '{"type":"ayah","reciter":"ar.alafasy","s":2,"a":5}',
    });
    expect((await PlayerService.lastSession(type: 'ayah'))?['a'], 5);
    expect(await PlayerService.lastSession(type: 'surah'), isNull);
  });

  test('مربع شاشة القفل يتحكم بـ«صوت فقط» بس', () async {
    SharedPreferences.setMockInitialValues({});
    // تلاوة ويا المصحف أو تفسير: المربع ما يشوفها
    PlayerService.now.value = NowPlaying('سورة الكهف • 10', 'العفاسي');
    expect(
      await PlayerService.handleLockMedia(const MethodCall('state')),
      isNull,
    );
    expect(
      await PlayerService.handleLockMedia(const MethodCall('toggle')),
      isFalse,
    );
    // ماكو «صوت فقط» سابق: يرجّع false (المربع يفتح التطبيق)
    expect(
      await PlayerService.handleLockMedia(const MethodCall('resume')),
      isFalse,
    );
    PlayerService.now.value = null;
    final src = File('lib/services/player_service.dart').readAsStringSync();
    expect(src.contains('final n = audioOnlyOn ? now.value : null;'), isTrue);
  });

  test('مسح أذان أو نغمة من التطبيق: يختفي من كل مكان ويرجع', () async {
    SharedPreferences.setMockInitialValues({'iqamaSound': 'tone_bell'});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(AlertSounds.all.any((x) => x.id == 'tone_bell'), isTrue);
    await s.hideSound('tone_bell');
    expect(AlertSounds.all.any((x) => x.id == 'tone_bell'), isFalse);
    // اللي كان مختاره يرجع لصوت ثاني
    expect(s.iqamaSound, 'tone_short');
    // أذان الفجر الأساسي انمسح: الفجر ياخذ فجر الحرم، وإذا هم انمسح صوت الجهاز
    final d = MediaConfig.defaultPrayerSound('fajr');
    await s.hideSound(d);
    expect(s.prayerSound('fajr'), 'adhan_fajr');
    await s.hideSound('adhan_fajr');
    expect(s.prayerSound('fajr'), 'default');
    // التكبير الرسمي (أساسي باقي الصلوات) انمسح: صوت الجهاز
    expect(s.prayerSound('dhuhr'), 'adhan_takbeer');
    await s.hideSound('adhan_takbeer');
    expect(s.prayerSound('dhuhr'), 'default');
    // يبقى محفوظ بعد ما يسكّر التطبيق
    final again = SettingsService(await SharedPreferences.getInstance());
    expect(again.hiddenSounds, containsAll(['tone_bell', d]));
    await s.restoreHiddenSounds();
    expect(AlertSounds.hidden, isEmpty);
    expect(AlertSounds.all.any((x) => x.id == 'tone_bell'), isTrue);
  });

  testWidgets('شاشة الأصوات: كل أذان ونغمة بيه علامة مسح بضغطتين وتأكيد', (
    t,
  ) async {
    final s = await screen(t, const AlertSoundsScreen());
    final del = find.byKey(const ValueKey('sound_delete_tone_bell'));
    await t.scrollUntilVisible(
      del,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(t.element(del), alignment: 0.5);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(del);
    await t.pump(const Duration(milliseconds: 400));
    // التأكيد أول
    expect(s.hiddenSounds, isEmpty);
    await t.tap(find.text('نعم، متأكد'));
    await t.pump(const Duration(milliseconds: 400));
    expect(s.hiddenSounds, contains('tone_bell'));
    expect(del, findsNothing);
    expect(find.byKey(const ValueKey('sounds_restore')), findsOneWidget);
    await s.restoreHiddenSounds();
    await finish(t);
  });

  testWidgets('قارئ «مع المصحف»: علامة تنزيل، ومن ينزل تطلع علامة مسح', (
    t,
  ) async {
    final dir = Directory.systemTemp.createTempSync('rec_icons');
    AyahAudioStore.debugDir = dir;
    addTearDown(() {
      AyahAudioStore.debugDir = null;
      dir.deleteSync(recursive: true);
    });
    final r = kAyahReciters.first;
    await screen(
      t,
      Scaffold(
        body: ListView(children: [AyahReciterCard(reciter: r)]),
      ),
    );
    expect(find.byKey(ValueKey('rec_download_${r.id}')), findsOneWidget);
    expect(find.byKey(ValueKey('rec_delete_${r.id}')), findsNothing);
    // نزلت الفاتحة
    Directory('${dir.path}/${r.id}').createSync();
    for (var a = 1; a <= 7; a++) {
      File('${dir.path}/${r.id}/$a.mp3').writeAsBytesSync([1, 2, 3]);
    }
    AyahAudioStore.changed.value++;
    await screen(
      t,
      Scaffold(
        body: ListView(children: [AyahReciterCard(reciter: r)]),
      ),
    );
    expect(find.byKey(ValueKey('rec_delete_${r.id}')), findsOneWidget);
    // بلا كلام «لم يُنزَّل شيء» أو «مختار»
    expect(find.text('لم يُنزَّل شيء'), findsNothing);
    expect(find.text('مختار'), findsNothing);
    await finish(t);
  });
}
