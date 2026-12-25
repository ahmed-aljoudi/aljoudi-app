// ٢٥ ك١ (أحمد، 1.14.3): «اية ٤٠ ادوس عل تفسير يرجع من الاول». هسه زر
// التفسير يحفظ وين وصلت التلاوة، ولما يخلص التفسير أو يوكّفه ترجع من نفس الآية.
import 'dart:io';

import 'package:aljoodi/services/player_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    final ui = File('lib/screens/quran/verse_sheet.dart').readAsStringSync();
    expect(ui.contains('PlayerService.playTafsir('), isTrue);
    expect(ui.contains('PlayerService.endTafsir()'), isTrue);
  });
}
