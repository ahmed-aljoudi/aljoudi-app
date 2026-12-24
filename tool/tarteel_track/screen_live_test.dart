// ignore_for_file: invalid_use_of_visible_for_testing_member
// شاشة الترتيل نفسها بصوت حقيقي والنموذج الحقيقي (عن طريق بايثون بهالجهاز):
// القارئ يبدي من نص الصفحة (غافر ٢٦)، والكلمات تنكتب وحدها.
//   flutter test tool/tarteel_track/screen_live_test.dart --update-goldens
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/recite_session.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/tajweed_check/imam.dart';
import 'package:aljoodi/services/tarteel_track_voice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

const _m = '/mnt/project-files/الجودي/نموذج_تجويد';
List<String>? _lines;
Map<String, Object>? _meta;
Future<TajweedAyah?> ayah(int s, int a) async {
  _lines ??= utf8
      .decode(
        gzip.decode(
          File(
            '/home/user/scratch/tjgen/tajweed_hafs.jsonl.gz',
          ).readAsBytesSync(),
        ),
      )
      .split('\n');
  _meta ??= (jsonDecode(_lines![0]) as Map).cast<String, Object>();
  final list = jsonDecode(_lines![s]) as List;
  return TajweedAyah.fromJson(
    list[a - 1] as List,
    (_meta!['kinds'] as List).cast<String>(),
    (_meta!['rules'] as List).cast<String>(),
  );
}

Uint8List wavBytes(String p) {
  final b = File(p).readAsBytesSync();
  final d = ByteData.sublistView(b);
  var o = 12;
  while (String.fromCharCodes(b.sublist(o, o + 4)) != 'data') {
    o += 8 + d.getUint32(o + 4, Endian.little);
  }
  final n = d.getUint32(o + 4, Endian.little);
  return Uint8List.sublistView(b, o + 8, o + 8 + n);
}

late Process _py;
final _buf = <int>[];
late StreamIterator<List<int>> _it;
Future<List<double>> infer(Float32List mel, int frames) async {
  _py.stdin.add(
    (ByteData(4)..setInt32(0, frames, Endian.little)).buffer.asUint8List(),
  );
  _py.stdin.add(mel.buffer.asUint8List(mel.offsetInBytes, mel.lengthInBytes));
  await _py.stdin.flush();
  Future<void> need(int n) async {
    while (_buf.length < n) {
      await _it.moveNext();
      _buf.addAll(_it.current);
    }
  }

  await need(4);
  final cnt = ByteData.sublistView(
    Uint8List.fromList(_buf.sublist(0, 4)),
  ).getInt32(0, Endian.little);
  await need(4 + cnt * 4);
  final f = Uint8List.fromList(
    _buf.sublist(4, 4 + cnt * 4),
  ).buffer.asFloat32List();
  _buf.removeRange(0, 4 + cnt * 4);
  return [for (final v in f) v.toDouble()];
}

Future<void> _font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    final b = File(f).readAsBytesSync();
    l.addFont(Future.value(ByteData.view(b.buffer)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting();
    HijriCalendar.setLocal('ar');
    await QuranService.load();
    await QuranService.loadHafs();
    await _font('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _font('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    await _font('AmiriQuran', ['assets/fonts/AmiriQuran-Regular.ttf']);
    await _font('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
    final root =
        Platform.environment['FLUTTER_ROOT'] ?? '/home/user/sdk/flutter';
    await _font('MaterialIcons', [
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    _py = await Process.start('python3', ['/home/user/exp/lpserver.py']);
    _it = StreamIterator(_py.stdout);
    TrackVoice.debugInfer = infer;
    TrackVoice.debugAyah = ayah;
    QuranReaderScreenDebug.trackReady = true;
  });
  tearDownAll(() => _py.kill());

  Future<ReciteSession> run(
    WidgetTester t,
    String name,
    Uint8List pcm, {
    double? stopAt,
  }) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    t.view.physicalSize = const Size(360 * 3, 720 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      'onboardingDone': true,
      'language': 'ar',
      'colorTheme': 'teal',
      'reciteEngine': 'tarteel',
      'quranFullScreen': false,
      'tarteelHide': true,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    TrackVoice.debugManual = true;
    await t.runAsync(() async {
      await t.pumpWidget(AljoodiApp(settings: s));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 500));
    final ctx = t.element(find.byType(Scaffold).first);
    Navigator.of(ctx).push(
      MaterialPageRoute(
        builder: (_) => QuranReaderScreen(
          initialPage: QuranService.pageOf(40, 26),
          tarteel: true,
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.tap(find.byKey(const Key('tarteel_main')));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    final v = TrackVoice.debugLast!;
    const chunk = 10240; // ٠٫٣٢ ثانية
    final upto = stopAt == null ? pcm.length : (stopAt * 32000).round();
    for (var i = 0; i < upto; i += chunk) {
      await t.runAsync(
        () => v.debugStep(
          Uint8List.sublistView(pcm, i, (i + chunk).clamp(0, pcm.length)),
        ),
      );
      await t.pump();
    }
    await t.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(AljoodiApp),
      matchesGoldenFile('../screenshots/preview/$name.png'),
    );
    final r = ReciteSession.debugLast!;
    await t.runAsync(() => v.stop());
    await t.pump(const Duration(milliseconds: 300));
    // ignore: avoid_print
    print(
      '== $name: pos ${r.pos} startedAt ${r.startedAt} mistakes ${r.mistakes} '
      'review ${r.review} erred ${r.erred.keys.toList()}',
    );
    return r;
  }

  testWidgets('tr_04_live_real_ghafir26', (t) async {
    final r = await run(
      t,
      'tr_04_live_real_ghafir26',
      wavBytes('$_m/test_ghafir26/ghafir26_clean_29.5-48.6s.wav'),
    );
    expect(r.startedAt, isNotNull);
    expect(r.mistakes, 0);
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('tr_06_live_real_halfway', (t) async {
    final r = await run(
      t,
      'tr_06_live_real_halfway',
      wavBytes('$_m/test_ghafir26/ghafir26_clean_29.5-48.6s.wav'),
      stopAt: 9.5,
    );
    expect(r.pos, inInclusiveRange(6, 14));
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('tr_05_live_real_cut_word', (t) async {
    final full = wavBytes('$_m/test_ghafir26/ghafir26_clean_29.5-48.6s.wav');
    int at(double s) => (s * 16000).round() * 2;
    final cut = Uint8List.fromList([
      ...full.sublist(0, at(3.78)),
      ...full.sublist(at(4.55)),
    ]);
    final r = await run(t, 'tr_05_live_real_cut_word', cut);
    expect(r.mistakes, 1);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
