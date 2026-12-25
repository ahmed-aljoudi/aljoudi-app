// 1.14.1: «اسمع تفسير السورة» من mp3quran.net (التفسير الصوتي)
import 'package:aljoodi/screens/quran/quran_reader_screen.dart';
import 'package:aljoodi/screens/quran/verse_sheet.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/media_api.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('قائمة التفاسير الصوتية: الشكل المكتوب بالواجهة وأشكال قريبة', () {
    expect(
      MediaApi.parseAudioTafsirs({
        'tafasir': [
          {'id': 1, 'name': 'الخلاصة من تفسير الطبري', 'url': 'x'},
          {'id': '2', 'name': ' تفسير ثاني '},
          {'name': 'بلا رقم'},
        ],
      }),
      [(1, 'الخلاصة من تفسير الطبري'), (2, 'تفسير ثاني')],
    );
    expect(
      MediaApi.parseAudioTafsirs({
        'tafasir': {
          'soar': [
            {'id': 1, 'name': 'الطبري'},
          ],
        },
      }),
      [(1, 'الطبري')],
    );
    expect(MediaApi.parseAudioTafsirs({'x': 1}), isEmpty);
    expect(MediaApi.parseAudioTafsirs(null), isEmpty);
  });

  test('رابط تفسير السورة: نختار ملف السورة نفسها بس', () {
    final data = {
      'tafasir': {
        'name': 'الطبري',
        'soar': [
          {
            'id': 1,
            'tafsir_id': 1,
            'name': 'الفلق',
            'url': 'https://server17.mp3quran.net/tafseer/tabri/113.mp3',
            'sura_id': 113,
          },
          {
            'id': 2,
            'tafsir_id': 1,
            'name': 'الناس',
            'url': 'http://server17.mp3quran.net/tafseer/tabri/114.mp3',
            'sura_id': 114,
          },
        ],
      },
    };
    expect(
      MediaApi.parseAudioTafsirUrl(data, 114),
      'https://server17.mp3quran.net/tafseer/tabri/114.mp3',
    );
    expect(
      MediaApi.parseAudioTafsirUrl(data, 113),
      'https://server17.mp3quran.net/tafseer/tabri/113.mp3',
    );
    expect(MediaApi.parseAudioTafsirUrl(data, 2), isNull);
    // بدون sura_id: من اسم الملف
    expect(
      MediaApi.parseAudioTafsirUrl([
        {'url': 'https://s.mp3quran.net/t/001.mp3'},
      ], 1),
      'https://s.mp3quran.net/t/001.mp3',
    );
    expect(MediaApi.parseAudioTafsirUrl({'tafasir': []}, 1), isNull);
  });

  testWidgets('زر «اسمع تفسير السورة» بتبويب التفسير، وبلا نت يكول ما متوفر', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          home: Scaffold(
            body: VerseSheet(
              surah: 114,
              ayah: 1,
              text: 'قل أعوذ برب الناس',
              reference: 'الناس ١',
              onShare: (_) async {},
              onCopy: () async {},
            ),
          ),
        ),
      ),
    );
    await t.pump();
    expect(find.byKey(const ValueKey('audio_tafsir')), findsNothing);
    await t.tap(find.byKey(const ValueKey('verse_quick_tafsir')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('audio_tafsir')), findsOneWidget);
    expect(find.text('اسمع تفسير السورة'), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('audio_tafsir')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pump(const Duration(milliseconds: 300));
    expect(
      find.text('التفسير الصوتي ما متوفر لهاي السورة هسه'),
      findsOneWidget,
    );
  });

  test('«المختصر» أول إذا موجود بالتفاسير الصوتية', () {
    final list = MediaApi.parseAudioTafsirs({
      'tafasir': [
        {'id': 1, 'name': 'الخلاصة من تفسير الطبري'},
        {'id': 7, 'name': 'المختصر في التفسير'},
      ],
    });
    final pick = list.firstWhere(
      (e) => e.$2.contains('المختصر'),
      orElse: () => list.first,
    );
    expect(pick.$1, 7);
  });

  testWidgets('زر «التفسير» بالشريط الفوك يطلع بس وقت الاستماع (١.١٤.٣)', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      'printedOffered': true,
      'quranFullScreen': false,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(412, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    addTearDown(() {
      PlayerService.now.value = null;
      PlayerService.playingAyah.value = null;
    });
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: const MaterialApp(home: QuranReaderScreen(initialPage: 604)),
      ),
    );
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('audio_tafsir_bar')), findsNothing);
    PlayerService.now.value = const NowPlaying('الإخلاص', 'القارئ', surah: 112);
    PlayerService.playingAyah.value = (112, 1);
    await t.pump(const Duration(milliseconds: 300));
    // دكّة خفيفة تطلّع الشريط الفوك
    await t.tapAt(const Offset(206, 450));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('audio_tafsir_bar')), findsOneWidget);
    expect(find.text('التفسير'), findsWidgets);
    // ١.١٤.٤: الزر داخل شريط التشغيل نفسه بمكان اسم السورة (مكتوب فوق)
    final bar = find.byKey(const ValueKey('reader_player'));
    expect(
      find.descendant(
        of: bar,
        matching: find.byKey(const ValueKey('audio_tafsir_bar')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bar, matching: find.text('الإخلاص')),
      findsNothing,
    );
    // ولا اسم القارئ ولا الدائرة: بس «التفسير» والأزرار
    expect(
      find.descendant(of: bar, matching: find.text('القارئ')),
      findsNothing,
    );
    expect(
      find.descendant(of: bar, matching: find.byType(CircleAvatar)),
      findsNothing,
    );
    PlayerService.now.value = null;
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('audio_tafsir_bar')), findsNothing);
  });
}
