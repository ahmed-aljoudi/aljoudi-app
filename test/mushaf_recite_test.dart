import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_session.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/ayah_marker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// التسميع على صفحة المصحف نفسها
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

  /// القراءة الصحيحة لصفحة: (البسملة إذا تبدي سورة) + آياتها بالنص الإملائي
  String readPage(List<PageSegment> segs) {
    final b = StringBuffer();
    for (final seg in segs) {
      if (seg.start == 1 && seg.surah != 1 && seg.surah != 9) {
        b.write('بسم الله الرحمن الرحيم ');
      }
      for (var a = seg.start; a <= seg.end; a++) {
        b.write(
          '${plain(QuranService.verse(seg.surah, a, stripBasmala: true))} ',
        );
      }
    }
    return b.toString();
  }

  group('المنطق', () {
    test('صفحة ٦٠٤: ثلاث سور، كل وحدة ببسملتها، تخلص كلها', () {
      final segs = QuranService.page(604);
      expect(segs.length, 3);
      final r = ReciteSession(reciteChunksFor(segs));
      expect(r.chunks.every((c) => c.allowBasmala), isTrue);
      r.hear(readPage(segs), isFinal: true);
      expect(r.done, isTrue);
      expect(r.mistakes, 0);
      r.dispose();
    });

    test('يقرأ البسملة ويسكت: تطلع البسملة، والكلمات بعدها مخفية', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)));
      r.hear(
        'أعوذ بالله من الشيطان الرجيم بسم الله الرحمن الرحيم',
        isFinal: true,
      );
      expect(r.basmala[0], 4);
      expect(r.pos, 0);
      expect(r.mistakes, 0);
      r.dispose();
    });

    test('سورة الرحمن: «الرحمن» بالبسملة ما تاكل أول آية', () {
      final p = QuranService.page(QuranService.firstPageOf(55));
      final r = ReciteSession(reciteChunksFor(p));
      final first = r.chunkFirst(r.chunks.indexWhere((c) => c.surah == 55));
      r.hear(readPage(p), isFinal: true);
      expect(r.done, isTrue, reason: 'pos ${r.pos} first $first');
      r.dispose();
    });

    test('كلمة غلط: ما تطلع، مكانها ينعلّم، ويبين شنو انسمع ورقم الآية', () {
      final segs = QuranService.page(604);
      final r = ReciteSession(reciteChunksFor(segs));
      r.hear('بسم الله الرحمن الرحيم قل هو الله واحد', isFinal: true);
      expect(r.pos, 3); // قل هو الله
      expect(r.wrongAt, 3);
      expect(r.heardWrong, 'واحد');
      expect(r.ayahAt(3), (0, 1));
      expect(r.chunks[0].surah, 112);
      expect(r.msg, 'hifz_repeat');
      expect(r.mistakes, 1);
      // يعيد صح: يكمل والعلامة تروح
      r.hear('أحد الله الصمد', isFinal: true);
      expect(r.pos, 6);
      expect(r.wrongAt, isNull);
      expect(r.heardWrong, isNull);
      r.dispose();
    });

    test('الكلام الجزئي ما ينحسب غلط لحد ما تخلص الجملة', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)));
      r.hear('بسم الله الرحمن الرحيم قل هو الله واحد');
      expect(r.wrongAt, isNull);
      expect(r.mistakes, 0);
      r.dispose();
    });

    test('الفاتحة: البسملة آية أولى (تنكتب)، والتوبة بدون بسملة', () {
      final p1 = QuranService.page(1);
      final r1 = ReciteSession(reciteChunksFor(p1));
      expect(r1.chunks.first.allowBasmala, isFalse);
      r1.hear(readPage(p1), isFinal: true);
      expect(r1.done, isTrue);
      r1.dispose();
      final p9 = QuranService.page(QuranService.firstPageOf(9));
      final r9 = ReciteSession(reciteChunksFor(p9));
      final t = r9.chunks.where((c) => c.surah == 9).single;
      expect(t.allowBasmala, isFalse);
      r9.hear(readPage(p9), isFinal: true);
      expect(r9.done, isTrue);
      r9.dispose();
    });

    test('صفحات المصحف كلها: القراءة الصحيحة تخلص الصفحة (٩٩٪ وأكثر)', () {
      var ok = 0;
      final bad = <int>[];
      for (var p = 1; p <= QuranService.totalPages; p++) {
        final segs = QuranService.page(p);
        final r = ReciteSession(reciteChunksFor(segs));
        r.hear(readPage(segs), isFinal: true);
        if (r.done && r.mistakes == 0) {
          ok++;
        } else {
          bad.add(p);
        }
        r.dispose();
      }
      // ignore: avoid_print
      print('pages ok $ok/${QuranService.totalPages} bad: ${bad.take(40)}');
      expect(ok / QuranService.totalPages, greaterThan(0.99));
    });

    test('بدون صوت: تكشف كلمة وآية، وما تنحسب غلط', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)));
      r.reveal();
      expect(r.pos, 1);
      r.reveal(toAyahEnd: true);
      expect(r.ayahAt(r.pos), (0, 2));
      expect(r.mistakes, 0);
      r.dispose();
    });

    test('المساعدة تكشف الكلمة الجاية وتنحسب', () {
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)));
      r.help();
      expect(r.pos, 1);
      expect(r.helped, {0});
      expect(r.mistakes, 1);
      r.dispose();
    });
  });

  group('السجل اليومي', () {
    test('عدد صفحات اليوم والأيام ورا بعض', () async {
      SharedPreferences.setMockInitialValues({'printedOffered': true});
      final s = SettingsService(await SharedPreferences.getInstance());
      final d = DateTime(2026, 12, 19, 8);
      expect(s.reciteStreak(d), 0);
      await s.recordRecitePage(d.subtract(const Duration(days: 2)));
      await s.recordRecitePage(d.subtract(const Duration(days: 1)));
      await s.recordRecitePage(d);
      await s.recordRecitePage(d);
      expect(s.recitePagesOn(d), 2);
      expect(s.reciteStreak(d), 3);
      // اليوم بعده ما سمّع: نحسب لحد أمس
      expect(s.reciteStreak(d.add(const Duration(days: 1))), 3);
      expect(s.reciteStreak(d.add(const Duration(days: 2))), 0);
    });
  });

  group('الشاشة', () {
    Future<SettingsService> pump(WidgetTester tester, Widget home) async {
      SharedPreferences.setMockInitialValues({
        'printedOffered': true,
        'language': 'ar',
        'onboardingDone': true,
        'quranFullScreen': false,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await tester.binding.setSurfaceSize(const Size(412, 900));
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

    Future<void> finish(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    }

    /// كل كلمات الصفحة المكتوبة كـ TextSpan: (النص، شفافة؟)
    List<(String, bool)> wordSpans(WidgetTester tester) {
      final out = <(String, bool)>[];
      for (final rt in tester.widgetList<RichText>(find.byType(RichText))) {
        rt.text.visitChildren((span) {
          if (span is TextSpan &&
              span.text != null &&
              span.text!.trim().isNotEmpty &&
              span.children == null) {
            final c = span.style?.color;
            out.add((span.text!, c != null && c.a == 0));
          }
          return true;
        });
      }
      return out;
    }

    testWidgets('زر المايك يخفي الصفحة، وأرقام الآيات تبقى بمكانها', (
      tester,
    ) async {
      // التعرّف على الكلام مو موجود بالفحص: يطلع تنبيه ويبقى بدون صوت
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugin.csdcorp.com/speech_to_text'),
        (call) async => call.method == 'initialize'
            ? false
            : call.method == 'has_permission'
            ? true
            : null,
      );
      await pump(tester, const QuranReaderScreen(initialPage: 604));
      final markers = find.byType(AyahMarker).evaluate().length;
      expect(markers, greaterThan(10));
      expect(find.byKey(const Key('recite_start')), findsOneWidget);
      await tester.tap(find.byKey(const Key('recite_start')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('recite_panel')), findsOneWidget);
      // أرقام الآيات نفسها، والكلمات كلها مخفية (شفافة)
      expect(find.byType(AyahMarker).evaluate().length, markers);
      final hidden = wordSpans(tester).where((w) => w.$2).length;
      expect(hidden, greaterThan(20));
      // ما بيه تعرّف على الكلام: يطلب منه بدون صوت
      expect(find.textContaining('مو متوفر'), findsOneWidget);

      // بدون صوت: يكشف آية كاملة بمكانها
      await tester.tap(find.byKey(const Key('recite_silent')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('recite_ayah')));
      await tester.pump(const Duration(milliseconds: 300));
      final after = wordSpans(tester);
      // قل هو الله أحد (٤ كلمات) + سطر البسملة يطلع لما يبدي بالسورة
      expect(after.where((w) => w.$2).length, hidden - 5);
      // أول كلمة ظاهرة هي «قل» بمكانها (أول الصفحة بعد البسملة)
      final shown = after.where((w) => !w.$2).map((w) => plain(w.$1).trim());
      expect(shown, contains('قل'));
      // إنهاء: الصفحة ترجع طبيعية
      await tester.tap(find.byKey(const Key('recite_close')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('recite_panel')), findsNothing);
      expect(wordSpans(tester).where((w) => w.$2), isEmpty);
      await finish(tester);
    });

    testWidgets('خلّص الصفحة بدون صوت: تنحسب باليوم ويطلع زر الصفحة الجاية', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugin.csdcorp.com/speech_to_text'),
        (call) async => call.method == 'initialize'
            ? false
            : call.method == 'has_permission'
            ? true
            : null,
      );
      final s = await pump(tester, const QuranReaderScreen(initialPage: 603));
      await tester.tap(find.byKey(const Key('recite_start')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('recite_silent')));
      await tester.pump(const Duration(milliseconds: 300));
      for (
        var i = 0;
        i < 40 && find.byKey(const Key('recite_ayah')).evaluate().isNotEmpty;
        i++
      ) {
        await tester.tap(find.byKey(const Key('recite_ayah')));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('recite_today')), findsOneWidget);
      expect(s.recitePagesOn(DateTime.now()), 1);
      expect(find.byKey(const Key('recite_next')), findsOneWidget);
      await tester.tap(find.byKey(const Key('recite_next')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const Key('recite_panel')), findsNothing);
      expect(s.lastQuranPage, 604);
      await finish(tester);
    });

    testWidgets(
      'الميكروفون مرفوض: يطلب الموافقة، والشريط ما يطفح بموبايل صغير',
      (tester) async {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugin.csdcorp.com/speech_to_text'),
          (call) async => switch (call.method) {
            'initialize' => false,
            'has_permission' => false,
            _ => null,
          },
        );
        SharedPreferences.setMockInitialValues({
          'printedOffered': true,
          'language': 'en',
          'onboardingDone': true,
          'quranFullScreen': false,
        });
        final s = SettingsService(await SharedPreferences.getInstance());
        await tester.binding.setSurfaceSize(const Size(340, 640));
        await tester.pumpWidget(
          AppScope(
            settings: s,
            child: MaterialApp(
              theme: AppTheme.light(font: AppTheme.fontFor('en')),
              home: const QuranReaderScreen(initialPage: 50),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.byKey(const Key('recite_start')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.textContaining('microphone permission'), findsOneWidget);
        await tester.tap(find.byKey(const Key('recite_silent')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('recite_word')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await finish(tester);
      },
    );
  });
}
