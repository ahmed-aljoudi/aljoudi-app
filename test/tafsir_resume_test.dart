// ٢٥ ك١ (أحمد، 1.14.3): «اية ٤٠ ادوس عل تفسير يرجع من الاول». هسه زر
// التفسير يحفظ وين وصلت التلاوة، ولما يخلص التفسير أو يوكّفه ترجع من نفس الآية.
import 'dart:io';

import 'package:aljoodi/screens/audio/listen_screen.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('يختار نفس السورة اللي وقف بيها: يكمل من نفس الآية، مو من الأول', () {
    final last = {'type': 'ayah', 'reciter': 'x', 's': 3, 'a': 7};
    expect(ListenResume.ayahFor(last, 3), 7); // آل عمران من آية ٧
    expect(ListenResume.ayahFor(last, 4), 1); // سورة ثانية: من أولها
    expect(ListenResume.ayahFor(null, 3), 1);
    // خلّص السورة: يبدي من أولها
    expect(ListenResume.ayahFor({'type': 'ayah', 's': 112, 'a': 4}, 112), 1);
    expect(ListenResume.ayahFor({'type': 'surah', 's': 3, 'ms': 5000}, 3), 1);
  });

  tearDown(() {
    PlayerService.debugSnap = null;
    PlayerService.now.value = null;
    PlayerService.playingAyah.value = null;
  });

  test(
    'التلاوة عند آية ٤٠: الرجعة بعد التفسير من آية ٤٠ مو من الأول',
    () async {
      (int, int)? resumedAt;
      // نفس شكل اللي تسجّله playRange: ياخذ الآية وقت الضغط على التفسير
      PlayerService.debugSnap = () {
        final at = PlayerService.playingAyah.value;
        return () async => resumedAt = at;
      };
      PlayerService.now.value = const NowPlaying(
        'سورة البقرة',
        'القارئ',
        surah: 2,
      );
      PlayerService.playingAyah.value = (2, 40);
      final back = PlayerService.captureForTafsir();
      expect(back, isNotNull);
      // التفسير يشتغل والمكان يتغيّر، والرجعة تبقى على ٤٠
      PlayerService.playingAyah.value = null;
      await back!();
      expect(resumedAt, (2, 40));
    },
  );

  test('ماكو تلاوة (إذاعة أو ولا شي): التفسير ما يرجّع شي بعده', () {
    PlayerService.debugSnap = () => () async {};
    expect(PlayerService.captureForTafsir(), isNull);
    PlayerService.now.value = const NowPlaying('إذاعة', '', isLive: true);
    PlayerService.playingUrl.value = 'https://radio';
    expect(PlayerService.captureForTafsir(), isNull);
    PlayerService.playingUrl.value = null;
  });

  test('كل طرق التلاوة تحفظ مكانها، والزر يستعمل التفسير اللي يرجّع', () {
    final src = File('lib/services/player_service.dart').readAsStringSync();
    for (final f in ['playSurah(', 'playAyahs(', 'playRange(']) {
      final i = src.indexOf('static Future<void> $f');
      final j = src.indexOf('static ', i + 10);
      expect(src.substring(i, j).contains('_snap = () {'), isTrue, reason: f);
    }
    // السورة الكاملة: نفس الثانية
    expect(src.contains('playSurah(reciter, moshaf, cur, at: pos)'), isTrue);
    // الإذاعة والمقاطع تمسح المكان حتى ما ترجع تلاوة قديمة
    for (final f in ['playLive(', 'playClip(']) {
      final i = src.indexOf('static Future<void> $f');
      final j = src.indexOf('static ', i + 10);
      expect(src.substring(i, j).contains('_snap = null;'), isTrue, reason: f);
    }
    // خلص التفسير وحده: ترجع التلاوة
    expect(src.contains('unawaited(endTafsir());'), isTrue);
    // ١.١٤.٥: التفسير بالصوت بقسم «التفسير» بالاستماع بس، مو بنافذة الآية
    final ui = File('lib/screens/quran/verse_sheet.dart').readAsStringSync();
    expect(ui.contains('PlayerService.playTafsir('), isFalse);
  });
}
