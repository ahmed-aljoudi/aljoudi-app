// 1.14.1: توقيت الآيات ويا السورة الكاملة (mp3quran.net)
import 'package:aljoodi/services/ayat_timing.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('نقرا التوقيت ونشيل الآية ٠ (البسملة)', () {
    final t = AyatTiming.parse([
      {'ayah': 0, 'start_time': 0, 'end_time': 5000},
      {'ayah': 2, 'start_time': 9000, 'end_time': 12000, 'page': 'x'},
      {'ayah': '1', 'start_time': '5000', 'end_time': '8500'},
      {'ayah': 3, 'start_time': 12000},
      'غلط',
    ]);
    expect(t, [(1, 5000, 8500), (2, 9000, 12000)]);
    expect(AyatTiming.parse({'x': 1}), isEmpty);
    expect(AyatTiming.parse(null), isEmpty);
  });

  test('الآية حسب الوقت، وبالسكتة تبقى اللي خلصت', () {
    const t = [(1, 5000, 8500), (2, 9000, 12000)];
    expect(AyatTiming.ayahAt(t, 1000), isNull);
    expect(AyatTiming.ayahAt(t, 6000), 1);
    expect(AyatTiming.ayahAt(t, 8700), 1);
    expect(AyatTiming.ayahAt(t, 9000), 2);
    expect(AyatTiming.ayahAt(t, 99000), 2);
  });

  test('نطابق القارئ برابط مجلّد ملفاته', () {
    final reads = AyatTiming.parseReads([
      {
        'id': 5,
        'name': 'أحمد العجمي',
        'folder_url': 'https://server10.mp3quran.net/ajm/',
      },
      {'id': 7, 'folder_url': ''},
    ]);
    expect(reads, [(5, 'https://server10.mp3quran.net/ajm/')]);
    expect(AyatTiming.readFor(reads, 'http://Server10.mp3quran.net/ajm'), 5);
    expect(
      AyatTiming.readFor(reads, 'https://server10.mp3quran.net/afs/'),
      isNull,
    );
    expect(
      AyatTiming.parseReads({
        'reads': [
          {'id': '3', 'folder_url': 'a/'},
        ],
      }),
      [(3, 'a/')],
    );
  });

  test('المشغّل يلوّن الآية اللي بالوقت', () {
    PlayerService.debugTimed(18, const [
      (1, 1000, 4000),
      (2, 4000, 9000),
    ], const Duration(milliseconds: 5000));
    expect(PlayerService.playingAyah.value, (18, 2));
    PlayerService.debugTimed(18, const [
      (1, 1000, 4000),
    ], const Duration(milliseconds: 200));
    expect(PlayerService.playingAyah.value, isNull);
  });
}
