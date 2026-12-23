import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/recite_engine_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_session.dart';
import 'package:aljoodi/services/recite_voice.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tarteel_model.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// مصدر صوت وهمي بدل نموذج ترتيل: نرسل له الكلام بإيدنا
class FakeVoice implements ReciteVoice {
  FakeVoice({this.startError});
  final String? startError;
  void Function(String, bool)? onText;
  bool _on = false;
  int skips = 0;
  int stops = 0;
  bool disposed = false;

  @override
  bool get listening => _on;

  @override
  Future<String?> start(void Function(String, bool) onText) async {
    if (startError != null) return startError;
    this.onText = onText;
    _on = true;
    return null;
  }

  @override
  Future<void> stop() async {
    stops++;
    _on = false;
  }

  @override
  void skipHeard() => skips++;

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  group('ملفات النموذج', () {
    test('الملفان بحجمهم وبصمتهم من ملف README مال التحويل', () {
      expect(TarteelModels.tiny.bytes, 43537433);
      expect(
        TarteelModels.tiny.sha256,
        'a462608089cfd8f42bd2c328ecb8f61058c1ad43d18eacff4d659a2df260e1fb',
      );
      expect(TarteelModels.base.bytes, 81768585);
      expect(
        TarteelModels.base.sha256,
        '5b0ebb9d2df64a0b2326c21d2f4a9ffbee4390302f50f474a5811eff7b018f7a',
      );
      for (final m in TarteelModels.all) {
        expect(
          m.url,
          startsWith('https://raw.githubusercontent.com/ahmed-aljoudi/'),
        );
        expect(m.url, endsWith(m.file));
      }
      expect(TarteelModels.byId('x'), TarteelModels.tiny);
    });

    group('التنزيل', () {
      late Directory dir;
      final body = utf8.encode('ggml test model bytes ' * 50);
      final small = TarteelModel(
        id: 'tiny',
        file: 'test.bin',
        bytes: body.length,
        sha256: sha256.convert(body).toString(),
        nameKey: 'tarteel_tiny',
        hintKey: 'tarteel_tiny_hint',
      );
      setUp(() {
        dir = Directory.systemTemp.createTempSync('tarteel');
        TarteelModels.debugDir = dir;
      });
      tearDown(() {
        TarteelModels.debugDir = null;
        TarteelModels.clientFactory = http.Client.new;
        dir.deleteSync(recursive: true);
      });

      test('ينزل ويتأكد من البصمة، وبعدها يصير جاهز', () async {
        TarteelModels.clientFactory = () =>
            MockClient((r) async => http.Response.bytes(body, 200));
        expect(await TarteelModels.isReady(small), isFalse);
        expect(await TarteelModels.download(small), isNull);
        expect(await TarteelModels.isReady(small), isTrue);
        expect(await TarteelModels.pathIfReady(small), endsWith('test.bin'));
        expect(TarteelModels.progress.value, isEmpty);
        await TarteelModels.delete(small);
        expect(await TarteelModels.isReady(small), isFalse);
      });

      test('ملف متغيّر ما ينحفظ أبداً', () async {
        final bad = List<int>.of(body)..[3] = 0;
        TarteelModels.clientFactory = () =>
            MockClient((r) async => http.Response.bytes(bad, 200));
        expect(await TarteelModels.download(small), 'check');
        expect(await TarteelModels.isReady(small), isFalse);
        expect(dir.listSync(), isEmpty);
      });

      test('الموقع ما رد: يرجع net وما يبقى شي', () async {
        TarteelModels.clientFactory = () =>
            MockClient((r) async => http.Response('no', 404));
        expect(await TarteelModels.download(small), 'net');
        expect(dir.listSync(), isEmpty);
      });
    });
  });

  group('تقسيم الكلام', () {
    testWidgets('يرجع الجديد بس، ويعتبر الجملة خلصت لما يسكت', (tester) async {
      final got = <(String, bool)>[];
      final f = LiveTextFeed((t, fin) => got.add((t, fin)));
      f.add('قل هو');
      f.add('قل هو الله أحد');
      expect(got.last, ('قل هو الله أحد', false));
      await tester.pump(const Duration(seconds: 3));
      expect(got.last, ('قل هو الله أحد', true));
      // بعد ما خلصت: يرجع بس اللي بعدها
      f.add('قل هو الله أحد الله الصمد');
      expect(got.last, ('الله الصمد', false));
      // مساعدة: اللي انسمع ما يرجع ينحسب
      f.skip();
      f.add('قل هو الله أحد الله الصمد لم');
      expect(got.last, ('لم', false));
      // إيقاف بنص الكلام: ينحسب بدون طلب إعادة
      f.flush(isFinal: false);
      expect(got.last, ('لم', false));
      f.dispose();
    });
  });

  group('التسميع بترتيل', () {
    test('الكلام يجي من ترتيل، والغلط ينطلب بس لما الجملة تخلص', () async {
      final v = FakeVoice();
      final r = ReciteSession(
        reciteChunksFor(QuranService.page(604)),
        voice: v,
      );
      expect(r.offline, isTrue);
      await r.start();
      expect(r.listening, isTrue);
      v.onText!('بسم الله الرحمن الرحيم قل هو الله', false);
      expect(r.pos, 3);
      v.onText!('بسم الله الرحمن الرحيم قل هو الله واحد', false);
      expect(r.wrongAt, isNull);
      v.onText!('بسم الله الرحمن الرحيم قل هو الله واحد', true);
      expect(r.wrongAt, 3);
      expect(r.mistakes, 1);
      // يعيدها صح (الجملة الجديدة تبدي من مكان الغلط)
      v.onText!('أحد', true);
      expect(r.pos, 4);
      expect(r.wrongAt, isNull);
      r.help();
      expect(v.skips, 1);
      await r.pause();
      expect(v.stops, 1);
      expect(r.listening, isFalse);
      r.dispose();
      // الجلسة ما تفضّي الملف: صاحبه (شاشة المصحف) يفضّيه
      expect(v.disposed, isFalse);
    });

    test('النموذج ما فهم ولا كلمة: يبدّل وحده لخدمة الموبايل', () async {
      ReciteSession.voiceSilentAfter = const Duration(milliseconds: 60);
      addTearDown(
        () => ReciteSession.voiceSilentAfter = const Duration(seconds: 10),
      );
      final v = FakeVoice();
      var switched = 0;
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)), voice: v)
        ..onVoiceSilent = () => switched++;
      await r.start();
      expect(r.offline, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(switched, 1);
      expect(r.offline, isFalse);
      expect(v.stops, greaterThanOrEqualTo(1));
      r.dispose();
    });

    test('النموذج فهم كلام: يبقى عليه حتى لو سكت بعدين', () async {
      ReciteSession.voiceSilentAfter = const Duration(milliseconds: 60);
      addTearDown(
        () => ReciteSession.voiceSilentAfter = const Duration(seconds: 10),
      );
      final v = FakeVoice();
      var switched = 0;
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)), voice: v)
        ..onVoiceSilent = () => switched++;
      await r.start();
      v.onText!('بسم الله', false);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(r.voiceHeard, isTrue);
      expect(switched, 0);
      expect(r.offline, isTrue);
      // بعد إيقاف ورجوع ما نراقبه مرة ثانية
      await r.pause();
      await r.start();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(switched, 0);
      r.dispose();
    });

    test('شاشة فهم بيها النموذج قبل: ما تراقب الصفحة الجاية', () async {
      ReciteSession.voiceSilentAfter = const Duration(milliseconds: 60);
      addTearDown(
        () => ReciteSession.voiceSilentAfter = const Duration(seconds: 10),
      );
      final v = FakeVoice();
      var switched = 0;
      final r = ReciteSession(reciteChunksFor(QuranService.page(604)), voice: v)
        ..watchVoice = false
        ..onVoiceSilent = () => switched++;
      await r.start();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(switched, 0);
      expect(r.offline, isTrue);
      r.dispose();
    });

    test('إذن المايك مرفوض: يطلب الموافقة', () async {
      final r = ReciteSession(
        reciteChunksFor(QuranService.page(604)),
        voice: FakeVoice(startError: 'hifz_voice_perm'),
      );
      await r.start();
      expect(r.msg, 'hifz_voice_perm');
      expect(r.listening, isFalse);
      expect(r.offline, isTrue);
      r.dispose();
    });
  });

  group('الشاشات', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('tarteel_ui');
      TarteelModels.debugDir = dir;
    });
    tearDown(() {
      TarteelModels.debugDir = null;
      TarteelModels.clientFactory = http.Client.new;
      QuranReaderScreenDebug.voice = null;
      dir.deleteSync(recursive: true);
    });

    Future<SettingsService> pump(
      WidgetTester tester,
      Widget home, [
      Map<String, Object> prefs = const {},
    ]) async {
      SharedPreferences.setMockInitialValues({
        'printedOffered': true,
        'language': 'ar',
        'onboardingDone': true,
        'quranFullScreen': false,
        ...prefs,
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

    /// ملف بحجم النموذج بالضبط (فارغ، ما ياخذ مساحة)
    void fakeReady(TarteelModel m) {
      final f = File('${dir.path}/${m.file}').openSync(mode: FileMode.write);
      f.truncateSync(m.bytes);
      f.closeSync();
    }

    testWidgets('الشاشة: Google هو الأساس، والملفان ينزلون باختيار الشخص', (
      tester,
    ) async {
      final s = await pump(tester, const ReciteEngineScreen());
      await tester.pump(const Duration(milliseconds: 200));
      expect(s.reciteEngine, 'google');
      expect(find.byKey(const Key('engine_google')), findsOneWidget);
      expect(find.byKey(const Key('tarteel_download_tiny')), findsOneWidget);
      await tester.dragUntilVisible(
        find.byKey(const Key('tarteel_download_base')),
        find.byType(ListView),
        const Offset(0, -200),
      );
      expect(find.byKey(const Key('tarteel_download_base')), findsOneWidget);
      expect(find.textContaining('٤٤'), findsWidgets);
      expect(find.textContaining('٨٢'), findsWidgets);
      await tester.dragUntilVisible(
        find.byKey(const Key('tarteel_credit')),
        find.byType(ListView),
        const Offset(0, -200),
      );
      expect(find.textContaining('Tarteel AI'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, 2000));
      await tester.pump(const Duration(milliseconds: 200));

      // يختار ترتيل بدون ملف: ينبهه إنه يشتغل بخدمة الموبايل لحد ما ينزل
      await tester.tap(find.byKey(const Key('engine_tarteel')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(s.reciteEngine, 'tarteel');
      expect(find.byKey(const Key('tarteel_not_ready')), findsOneWidget);
      await tester.tap(find.byKey(const Key('engine_google')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(s.reciteEngine, 'google');
    });

    testWidgets('ملف نازل: يستعمله، ومسحه يحتاج تأكيد ويرجع لـ Google', (
      tester,
    ) async {
      fakeReady(TarteelModels.tiny);
      final s = await pump(tester, const ReciteEngineScreen(), {
        'reciteEngine': 'tarteel',
        'tarteelModel': 'tiny',
      });
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('tarteel_not_ready')), findsNothing);
      expect(find.byKey(const Key('tarteel_delete_tiny')), findsOneWidget);
      await tester.tap(find.byKey(const Key('tarteel_delete_tiny')));
      await tester.pump(const Duration(milliseconds: 300));
      // نافذة التأكيد: "لا" ما يمسح
      await tester.tap(find.text('لا، رجوع').last);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        File('${dir.path}/${TarteelModels.tiny.file}').existsSync(),
        isTrue,
      );
      await tester.tap(find.byKey(const Key('tarteel_delete_tiny')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(FilledButton).last);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        File('${dir.path}/${TarteelModels.tiny.file}').existsSync(),
        isFalse,
      );
      expect(s.reciteEngine, 'google');
    });

    testWidgets('المصحف: إذا ترتيل مختار ونازل، التسميع يشتغل بيه', (
      tester,
    ) async {
      fakeReady(TarteelModels.tiny);
      final v = FakeVoice();
      QuranReaderScreenDebug.voice = (path) {
        expect(path, endsWith(TarteelModels.tiny.file));
        return v;
      };
      await pump(tester, const QuranReaderScreen(initialPage: 604), {
        'reciteEngine': 'tarteel',
        'tarteelModel': 'tiny',
      });
      await tester.tap(find.byKey(const Key('recite_start')));
      for (var i = 0; i < 10 && !v.listening; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.byKey(const Key('recite_panel')), findsOneWidget);
      expect(v.listening, isTrue, reason: '${ReciteSession.debugLast?.msg}');
      expect(find.text('السماع: ترتيل بدون نت'), findsOneWidget);
      v.onText!('بسم الله الرحمن الرحيم قل هو الله أحد', true);
      await tester.pump(const Duration(milliseconds: 100));
      expect(ReciteSession.debugLast!.pos, 4);
      await tester.tap(find.byKey(const Key('recite_close')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      expect(v.disposed, isTrue);
    });
  });
}
