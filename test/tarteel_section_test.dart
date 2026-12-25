import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/data/ayah_reciters.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_home_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_play_sheet.dart';
import 'package:aljoodi/screens/tarteel/tarteel_recordings_screen.dart';
import 'package:aljoodi/screens/tarteel/tarteel_screens.dart';
import 'package:aljoodi/services/ayah_audio_store.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_session.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tarteel_log.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// قسم الترتيل: إضافات الفيديو الثاني (البدء من أي آية، السطر اللي سمعه،
/// الاستماع والتكرار، الأغلاط المتكررة، اللوحة والأوسمة)
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  String plain(String t) => t.replaceAll(
    RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
    '',
  );
  String ayah(int s, int a) =>
      plain(QuranService.verse(s, a, stripBasmala: true));

  group('البدء من أي آية', () {
    test('يبدي من الآية ٣ بالصفحة ٢: اللي قبلها يطلع، ويعدّ من وين بدا', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(2)));
      final before = r.total;
      r.hear(ayah(2, 3), isFinal: true);
      expect(r.startedAt, isNotNull);
      final (_, a) = r.refAt(r.startedAt!);
      expect(a, 3, reason: 'لازم يبدي من أول الآية ٣');
      expect(r.mistakes, 0);
      expect(r.pos, greaterThan(r.startedAt!));
      // كل كلمات الآية ٣ طلعت، والآيات قبلها ظاهرة
      expect(r.refAt(r.pos - 1).$2, 3);
      expect(r.recitedWords, r.pos - r.startedAt!);
      expect(r.ayatCompleted, 1);
      expect(r.heard, isNotEmpty);
      expect(r.total, before);
      r.dispose();
    });

    test('من أول الصفحة يبقى مثل ما هو', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(2)));
      r.hear(
        'بسم الله الرحمن الرحيم ${ayah(2, 1)} ${ayah(2, 2)}',
        isFinal: true,
      );
      expect(r.startedAt, 0);
      expect(r.ayatCompleted, 2);
      r.dispose();
    });

    test('كلمة أو كلمتين غلط قبل ما يبدي: ما تنحسب غلط', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(2)));
      r.hear('السلام عليكم', isFinal: true);
      expect(r.mistakes, 0);
      expect(r.startedAt, isNull);
      r.dispose();
    });

    test('٣ كلمات مو من الصفحة: تنحسب غلطة', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(2)));
      r.hear('قل هو الله أحد', isFinal: true);
      expect(r.mistakes, 1);
      r.dispose();
    });

    test('الرجوع لأول الصفحة يخليه يكدر يبدي من آية ثانية من جديد', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(2)));
      r.hear(ayah(2, 3), isFinal: true);
      r.back(toStart: true);
      expect(r.pos, 0);
      expect(r.startedAt, isNull);
      r.hear(ayah(2, 4), isFinal: true);
      expect(r.refAt(r.startedAt!).$2, 4);
      r.dispose();
    });
  });

  group('سجل الترتيل', () {
    Future<TarteelLog> fresh([Map<String, Object> v = const {}]) async {
      SharedPreferences.setMockInitialValues(v);
      return TarteelLog(await SharedPreferences.getInstance(), () {});
    }

    test('الآيات، الصفحة بلا غلط، والغلط المتكرر', () async {
      final log = await fresh();
      final now = DateTime(2026, 12, 20, 10);
      await log.recordSession(
        now: now,
        page: 2,
        secs: 120,
        words: 40,
        ayat: 3,
        mistakeWords: const {},
        pageDone: true,
      );
      expect(log.totalAyat, 3);
      expect(log.perfectPages, 1);
      await log.recordSession(
        now: now,
        page: 3,
        secs: 60,
        words: 10,
        mistakeWords: {
          (2, 6): ['سواء'],
        },
      );
      expect(log.repeatedMistakes, isEmpty);
      await log.recordSession(
        now: now.add(const Duration(days: 1)),
        page: 3,
        secs: 60,
        words: 10,
        mistakeWords: {
          (2, 6): ['سواء'],
        },
      );
      final m = log.mistakes['2:6']!;
      expect(m.times, 2);
      expect(m.repeated, isTrue);
      expect(log.repeatedMistakes.single.key, '2:6');
      final badges = {for (final (id, on) in log.badges) id: on};
      expect(badges['first'], isTrue);
      expect(badges['perfect'], isTrue);
      expect(badges['streak7'], isFalse);
    });

    test('السجل القديم (بلا الحقول الجديدة) ينقرى بدون مشكلة', () async {
      final log = await fresh({
        'tarteelDays': jsonEncode({
          '2026-12-19': {'s': 30, 'w': 5, 'm': 0, 'p': 1},
        }),
        'tarteelMistakes': jsonEncode({
          '1:2': {
            'n': 2,
            'l': '2026-12-19',
            'w': ['الحمد'],
          },
        }),
      });
      expect(log.totalAyat, 0);
      expect(log.mistakes['1:2']!.times, 1);
      expect(log.memorizedPercent, 0);
    });
  });

  group('تحديد الآيات', () {
    test('الصفحة والجزء والآيات بين سورتين', () {
      expect(tarteelPageRange(604), ((112, 1), (114, 6)));
      final juz30 = tarteelJuzRange(30);
      expect(juz30.$1, (78, 1));
      expect(juz30.$2, (114, 6));
      expect(tarteelJuzRange(1).$1, (1, 1));
      final list = PlayerService.rangeAyahs(112, 3, 113, 2);
      expect(list, [(112, 3), (112, 4), (113, 1), (113, 2)]);
      expect(PlayerService.rangeAyahs(1, 1, 114, 6).length, 6236);
    });
  });

  group('تنزيل أصوات القرّاء', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('ayah_audio');
      AyahAudioStore.debugDir = dir;
    });
    tearDown(() {
      AyahAudioStore.debugDir = null;
      AyahAudioStore.clientFactory = http.Client.new;
      dir.deleteSync(recursive: true);
    });

    // ملف mp3 صغير (يبدي بـ ID3) حتى ينقبل
    final mp3 = Uint8List.fromList([0x49, 0x44, 0x33, ...List.filled(2000, 7)]);

    test('ينزّل سورة الإخلاص، والتشغيل يلگاها، والمسح يشيلها', () async {
      final asked = <String>[];
      AyahAudioStore.clientFactory = () => MockClient((req) async {
        asked.add(req.url.toString());
        return http.Response.bytes(mp3, 200);
      });
      final r = kAyahReciters.first;
      final failed = await AyahAudioStore.download(
        r,
        PlayerService.rangeAyahs(112, 1, 112, 4),
        label: 'الإخلاص',
      );
      expect(failed, 0);
      expect(asked.length, 4);
      expect(asked.first, startsWith('https://cdn.islamic.network/'));
      expect(AyahAudioStore.surahCount(r.id, 112), 4);
      final g = PlayerService.globalAyah(112, 1);
      expect(AyahAudioStore.localFile(r.id, g), isNotNull);
      final (n, bytes) = AyahAudioStore.usage(r.id);
      expect(n, 4);
      expect(bytes, 4 * mp3.length);
      // مرة ثانية ما ينزل اللي نازل
      asked.clear();
      await AyahAudioStore.download(
        r,
        PlayerService.rangeAyahs(112, 1, 112, 4),
        label: 'الإخلاص',
      );
      expect(asked, isEmpty);
      await AyahAudioStore.deleteSurah(r.id, 112);
      expect(AyahAudioStore.surahCount(r.id, 112), 0);
      expect(AyahAudioStore.localFile(r.id, g), isNull);
    });

    test('صفحة خطأ بدل الصوت ما تنحفظ، وتنحسب ما نزلت', () async {
      AyahAudioStore.clientFactory = () => MockClient(
        (req) async => http.Response('<html>not found</html>', 404),
      );
      final r = kAyahReciters.first;
      final failed = await AyahAudioStore.download(
        r,
        PlayerService.rangeAyahs(108, 1, 108, 3),
        label: 'الكوثر',
      );
      expect(failed, 3);
      expect(AyahAudioStore.surahCount(r.id, 108), 0);
      expect(
        dir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.part')),
        isEmpty,
      );
    });

    test('مسح القارئ كله', () async {
      AyahAudioStore.clientFactory = () =>
          MockClient((req) async => http.Response.bytes(mp3, 200));
      final r = kAyahReciters[1];
      await AyahAudioStore.download(
        r,
        PlayerService.rangeAyahs(1, 1, 1, 7),
        label: 'الفاتحة',
      );
      expect(AyahAudioStore.usage(r.id).$1, 7);
      await AyahAudioStore.deleteReciter(r.id);
      expect(AyahAudioStore.usage(r.id).$1, 0);
    });
  });

  group('الشاشات', () {
    Future<SettingsService> pump(
      WidgetTester tester,
      Widget home, [
      Map<String, Object> prefs = const {},
      double height = 900,
    ]) async {
      SharedPreferences.setMockInitialValues({
        'language': 'ar',
        'onboardingDone': true,
        'quranFullScreen': false,
        ...prefs,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await tester.binding.setSurfaceSize(Size(412, height));
      await tester.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: Directionality(textDirection: TextDirection.rtl, child: home),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      return s;
    }

    testWidgets('حدد الآيات: السرعة والتكرار تنحفظ، والجزء يغيّر المدى', (
      tester,
    ) async {
      final s = await pump(
        tester,
        const Scaffold(body: TarteelPlayPanel(page: 2, surah: 2, ayah: 1)),
        const {},
        1800,
      );
      expect(find.text('حدّد الآيات'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('play_speed_1.25')));
      final chip = tester.widget<ChoiceChip>(
        find.byKey(const Key('play_speed_1.25')),
      );
      chip.onSelected!(true);
      await tester.pump();
      expect(s.tarteelSpeed, 1.25);
      tester
          .widget<ChoiceChip>(find.byKey(const Key('play_ayahrep_0')))
          .onSelected!(true);
      await tester.pump();
      expect(s.tarteelAyahRep, 0);
      expect(
        find.text(
          'تبقى الآية تتكرر حتى تنتقل إلى الآية التالية بنفسك أو توقفها',
        ),
        findsOneWidget,
      );
      tester
          .widget<ChoiceChip>(find.byKey(const Key('play_rangerep_3')))
          .onSelected!(true);
      await tester.pump();
      expect(s.tarteelRangeRep, 3);
      tester
          .widget<ChoiceChip>(find.byKey(const Key('play_quick_juz')))
          .onSelected!(true);
      await tester.pump();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              (w.data ?? '').contains(RegExp('148|١٤٨')) &&
              (w.data ?? '').contains('آية'),
        ),
        findsOneWidget,
        reason: 'جزء ١ = ١٤٨ آية',
      );
    });

    testWidgets('الأغلاط: المتكررة لوحدها، وزر سماع الآية', (tester) async {
      await pump(tester, const TarteelMistakesScreen(), {
        'tarteelMistakes': jsonEncode({
          '2:6': {
            'n': 3,
            'l': '2026-12-19',
            't': 2,
            'w': ['سواء'],
          },
          '1:2': {
            'n': 1,
            'l': '2026-12-19',
            't': 1,
            'w': ['الحمد'],
          },
        }),
      });
      expect(find.byKey(const Key('tarteel_mistake_2:6')), findsOneWidget);
      expect(find.byKey(const Key('tarteel_mistake_1:2')), findsOneWidget);
      expect(find.byKey(const Key('mistake_listen_2:6')), findsOneWidget);
      await tester.tap(find.byKey(const Key('mistakes_repeated')));
      await tester.pump();
      expect(find.byKey(const Key('tarteel_mistake_2:6')), findsOneWidget);
      expect(find.byKey(const Key('tarteel_mistake_1:2')), findsNothing);
    });

    testWidgets('الرئيسية: لوحة التقدّم، والأوسمة تنطفي من الخطة', (
      tester,
    ) async {
      final s = await pump(tester, const TarteelHomeScreen(), {
        'tarteelDays': jsonEncode({
          TarteelLog.dayKey(DateTime.now()): {
            's': 600,
            'w': 50,
            'm': 0,
            'p': 1,
            'a': 7,
            'f': 1,
          },
        }),
      });
      expect(find.byKey(const Key('tarteel_progress_card')), findsOneWidget);
      expect(find.byKey(const Key('progress_ayat')), findsOneWidget);
      expect(find.byKey(const Key('tarteel_home_badges')), findsOneWidget);
      await s.setTarteelView(badges: false);
      await tester.pump();
      expect(find.byKey(const Key('tarteel_home_badges')), findsNothing);
    });

    testWidgets(
      'المصحف بالترتيل: زر العين يظهر الصفحة، وكبسة مطوّلة للاستماع',
      (tester) async {
        final s = await pump(
          tester,
          const QuranReaderScreen(initialPage: 604, tarteel: true),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(find.byKey(const Key('tarteel_bar')), findsOneWidget);
        expect(s.tarteelHide, isTrue);
        await tester.tap(find.byKey(const Key('tarteel_eye')));
        await tester.pump();
        expect(s.tarteelHide, isFalse);
        await tester.longPress(find.byKey(const Key('tarteel_main')));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(find.byKey(const Key('tarteel_listen_bar')), findsOneWidget);
        expect(find.byKey(const Key('tarteel_bar')), findsNothing);
        await tester.tap(find.byKey(const Key('tarteel_listen_settings')));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('tarteel_play_panel')), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets('الإحصائيات: نسبة الحفظ والختمة والأوسمة', (tester) async {
      await pump(tester, const TarteelStatsScreen());
      expect(find.byKey(const Key('tarteel_stat_kept_pct')), findsOneWidget);
      expect(find.byKey(const Key('tarteel_stat_khatma')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('tarteel_badges')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('badge_juz')), findsOneWidget);
    });

    testWidgets('إدارة التسجيلات: القرّاء وحجمهم، والمسح بضغطتين وتأكيد', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('rec_screen');
      AyahAudioStore.debugDir = dir;
      addTearDown(() {
        AyahAudioStore.debugDir = null;
        dir.deleteSync(recursive: true);
      });
      final r = kAyahReciters.first;
      final rd = Directory('${dir.path}/${r.id}')..createSync();
      for (var a = 1; a <= 4; a++) {
        File(
          '${rd.path}/${PlayerService.globalAyah(112, a)}.mp3',
        ).writeAsBytesSync(List.filled(1000, 1));
      }
      await pump(tester, const TarteelRecordingsScreen(), const {}, 2400);
      expect(find.byKey(Key('rec_${r.id}')), findsOneWidget);
      await tester.tap(find.byKey(Key('rec_${r.id}')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(Key('rec_has_${r.id}_112')), findsOneWidget);
      // الزر الأول من الضغطتين (نستدعيه مباشرة لأن سطح الفحص أطول من الشاشة)
      tester
          .widget<IconButton>(find.byKey(Key('rec_delete_${r.id}')))
          .onPressed!();
      await tester.pump(const Duration(milliseconds: 400));
      // ما ينمسح شي قبل التأكيد
      expect(AyahAudioStore.usage(r.id).$1, 4);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(AyahAudioStore.usage(r.id).$1, 0);
    });

    testWidgets('جرس الصلاة: دكّة تخليها هزاز، ودكّة ترجّعها تدك', (
      tester,
    ) async {
      final s = await pump(
        tester,
        HomeScreen(onOpenTab: (_) {}),
        const {},
        2400,
      );
      final key0 = s.notificationKey;
      expect(find.byKey(const Key('bell_dhuhr')), findsOneWidget);
      expect(find.byKey(const Key('bell_sunrise')), findsNothing);
      expect(s.isPrayerMuted('dhuhr'), isFalse);
      tester
          .widget<IconButton>(find.byKey(const Key('bell_dhuhr')))
          .onPressed!();
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.isPrayerMuted('dhuhr'), isTrue);
      expect(s.isPrayerMuted('fajr'), isFalse);
      expect(s.notificationKey, isNot(key0));
      expect(find.text('الظهر أصبح اهتزازًا دون صوت'), findsOneWidget);
      tester
          .widget<IconButton>(find.byKey(const Key('bell_dhuhr')))
          .onPressed!();
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.isPrayerMuted('dhuhr'), isFalse);
      expect(s.notificationKey, key0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
