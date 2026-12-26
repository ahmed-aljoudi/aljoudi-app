import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/data/hizb_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/tarteel/tarteel_nav_sheet.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tarteel_log.dart';
import 'package:aljoodi/services/voice_tape.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// نواقص الترتيل مقابل الفيديوين (٢١ ك١): الصفحة المخفية، الشريط،
/// «قرأت مؤخرًا» والحزب، «اسمع تلاوتك»، تحدي اليوم، والنموذج الأدق.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(QuranService.load);

  test('الأحزاب الستين: بالترتيل، وكل حزبين يبدون بداية الجزء', () {
    expect(kHizbStarts.length, 60);
    expect(kHizbStarts.first, (1, 1));
    var prev = 0;
    for (final (s, a) in kHizbStarts) {
      final p = QuranService.pageOf(s, a);
      expect(p, greaterThanOrEqualTo(prev));
      prev = p;
      expect(a, inInclusiveRange(1, QuranService.surah(s).ayahCount));
    }
    for (var j = 0; j < 30; j++) {
      final (s, a) = kHizbStarts[j * 2];
      final p = QuranService.pageOf(s, a);
      // أول صفحة بالجزء = صفحة بداية الحزب الفردي
      expect(QuranService.juzOfPage(p), j + 1, reason: 'juz ${j + 1}');
      if (p > 1) expect(QuranService.juzOfPage(p - 1), j);
    }
    // أمثلة معروفة: الحزب ٢ (البقرة ٧٥) والحزب ٣ (البقرة ١٤٢)
    expect(kHizbStarts[1], (2, 75));
    expect(kHizbStarts[2], (2, 142));
  });

  test('«قرأت مؤخرًا»: آخر ٥ أماكن، والسورة نفسها مكان واحد', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.tarteelRecent, isEmpty);
    for (final (p, su) in [(1, 1), (2, 2), (50, 3), (77, 4), (106, 5)]) {
      await s.addTarteelRecent(p, su, 1);
    }
    await s.addTarteelRecent(128, 6, 1);
    expect(s.tarteelRecent.length, 5);
    expect(s.tarteelRecent.first, (128, 6, 1));
    expect(s.tarteelRecent.any((e) => e.$2 == 1), isFalse);
    await s.addTarteelRecent(5, 2, 30);
    expect(s.tarteelRecent.first, (5, 2, 30));
    expect(s.tarteelRecent.where((e) => e.$2 == 2).length, 1);
    await s.addTarteelRecent(0, 1, 1); // صفحة غلط ما تنحفظ
    expect(s.tarteelRecent.first, (5, 2, 30));
  });

  test('الخيارات الجديدة: الصوت مطفي، والتحدي يبين، والعرض مرة وحدة', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.tarteelSaveVoice, isFalse);
    expect(s.tarteelChallenge, isTrue);
    expect(s.tarteelBaseOffered, isFalse);
    await s.setTarteelSaveVoice(true);
    await s.setTarteelChallenge(false);
    await s.setTarteelBaseOffered();
    expect(s.tarteelSaveVoice, isTrue);
    expect(s.tarteelChallenge, isFalse);
    expect(s.tarteelBaseOffered, isTrue);
  });

  test('تحدي اليوم: نفسه طول اليوم، يتبدّل كل يوم، ويحسب من سجل اليوم', () {
    final d = DateTime(2026, 12, 21, 1);
    expect(
      TarteelChallenge.of(d).kind,
      TarteelChallenge.of(d.add(const Duration(hours: 20))).kind,
    );
    final kinds = {
      for (var i = 0; i < 4; i++)
        TarteelChallenge.of(d.add(Duration(days: i))).kind,
    };
    expect(kinds.length, 4);
    final day = TarteelDay(ayat: 12, secs: 300, perfect: 0, pages: 3);
    expect(const TarteelChallenge('ayat', 10).done(day), isTrue);
    expect(const TarteelChallenge('time', 10).progress(day), 5);
    expect(const TarteelChallenge('perfect', 1).done(day), isFalse);
    expect(const TarteelChallenge('pages', 3).done(day), isTrue);
  });

  test('«اسمع تلاوتك»: ملف WAV صحيح، الفارغ ينمسح، ونخلي آخر ١٠', () async {
    final tmp = await Directory.systemTemp.createTemp('tape');
    VoiceTape.debugDir = tmp;
    addTearDown(() {
      VoiceTape.debugDir = null;
      tmp.deleteSync(recursive: true);
    });
    final t = await VoiceTape.open(12, at: DateTime(2026, 12, 21, 10));
    t.add(Uint8List(32000)); // ثانية وحدة
    await t.close();
    final bytes = t.file.readAsBytesSync();
    expect(bytes.length, 44 + 32000);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE');
    final bd = ByteData.sublistView(bytes);
    expect(bd.getUint32(40, Endian.little), 32000);
    expect(bd.getUint32(24, Endian.little), 16000);
    final (at, page, len) = VoiceTape.info(t.file);
    expect(page, 12);
    expect(at, DateTime(2026, 12, 21, 10));
    expect(len, const Duration(seconds: 1));

    final empty = await VoiceTape.open(3);
    await empty.close();
    expect(empty.file.existsSync(), isFalse);

    for (var i = 0; i < 12; i++) {
      final x = await VoiceTape.open(i + 1, at: DateTime(2027, 1, 1, i));
      x.add(Uint8List(10));
      await x.close();
    }
    final all = await VoiceTape.list();
    expect(all.length, VoiceTape.keep);
    expect(VoiceTape.info(all.first).$2, 12); // الأحدث أول
    await VoiceTape.deleteAll();
    expect(await VoiceTape.list(), isEmpty);
  });

  test('التسجيل بالجهاز بس: الصوت يمر للملف من نفس التسجيل، بلا رفع', () {
    final v = File('lib/services/recite_voice.dart').readAsStringSync();
    expect(v, contains('tape?.add(b)'));
    final tape = File('lib/services/voice_tape.dart').readAsStringSync();
    expect(tape.contains('http'), isFalse);
  });

  test('الصفحة المخفية بالترتيل: بلا خطوط، أرقام الآيات بس', () {
    final r = File(
      'lib/screens/quran/quran_reader_screen.dart',
    ).readAsStringSync();
    final style = r.substring(
      r.indexOf('TextStyle _reciteStyle('),
      r.indexOf('Widget _buildPage('),
    );
    expect(style.contains('TextDecoration.underline'), isFalse);
  });

  test(
    'الشريط صف واحد مرتّب (أحمد ٢٤ ك١)، والنموذج الأدق على الواي فاي بس',
    () {
      final w = File(
        'lib/screens/tarteel/tarteel_widgets.dart',
      ).readAsStringSync();
      // بالصف: أغلاطي، أخفِ الآيات، المايك بالنص، اكشف كلمة، رجوع آية
      final rowAt = w.indexOf('final row = Row(');
      final order = [
        'tarteel_mistakes_btn',
        'tarteel_eye',
        'mic,',
        "Key('tarteel_help')",
        "Key('tarteel_back')",
      ].map((k) => w.indexOf(k, rowAt)).toList();
      expect(order.every((i) => i > 0), isTrue);
      for (var i = 1; i < order.length; i++) {
        expect(order[i], greaterThan(order[i - 1]));
      }
      final r = File(
        'lib/screens/quran/quran_reader_screen.dart',
      ).readAsStringSync();
      expect(r, contains('SystemService.onWifi()'));
      // ١.١٥.٠: نموذج واحد، فاقتراح «الأدق» انشال
      expect(r, isNot(contains('_offerBase')));
      final m = File(
        'android/app/src/main/kotlin/com/aljoodi/app/MainActivity.kt',
      ).readAsStringSync();
      expect(m, contains('"onWifi"'));
      expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        contains('ACCESS_NETWORK_STATE'),
      );
    },
  );

  test('علامة التوقف وحدة: من تحطها على ١٤ تروح من ٧', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await s.setStopMark(6, 7);
    await s.setStopMark(6, 14);
    expect(s.isStopMark(6, 7), isFalse);
    expect(s.isStopMark(6, 14), isTrue);
  });

  testWidgets('التنقّل: سورة/جزء/حزب و«قرأت مؤخرًا» يرجّع الصفحة', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await s.addTarteelRecent(77, 4, 1);
    int? picked;
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async => picked = await showTarteelNav(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav_recent_77')), findsOneWidget);
    expect(find.byKey(const Key('nav_surah_1')), findsOneWidget);
    final seg = tester.widget<SegmentedButton<String>>(
      find.byKey(const Key('nav_tabs')),
    );
    seg.onSelectionChanged!({'hizb'});
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('nav_hizb_2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_hizb_2')));
    await tester.pumpAndSettle();
    expect(picked, QuranService.pageOf(2, 75));
  });

  test('الكلمات الجديدة موجودة بكل اللغات', () {
    for (final l in kLanguages) {
      for (final k in [
        'tarteel_recent',
        'tarteel_tab_hizb',
        'tarteel_hizb_n',
        'tarteel_hear_me',
        'tarteel_save_voice',
        'tarteel_challenge',
        'tarteel_ch_pages',
        'tarteel_base_offer_msg',
        'tarteel_more',
        'my_saved',
        'last_opened',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });
}
