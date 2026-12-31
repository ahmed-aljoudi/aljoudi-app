// أحمد ٣١ ك١: مؤقت النوم بقسم «صوت فقط» (١٥/٣٠/٤٥/٦٠ أو نهاية السورة)،
// الصوت يخفت بآخر دقيقة ويتوقف. اختياري، والأصل «بلا مؤقت».
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/sleep_timer.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:aljoodi/widgets/sleep_timer_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late double vol;
  late int pauses;
  setUp(() {
    SleepTimer.debugReset();
    now = DateTime(2026, 12, 31, 23);
    vol = 0.8;
    pauses = 0;
    SleepTimer.clock = () => now;
    SleepTimer.volume = () => vol;
    SleepTimer.setVolume = (v) async => vol = v;
    SleepTimer.pause = () async => pauses++;
    PlayerService.now.value = const NowPlaying('سورة الملك', 'قارئ', surah: 67);
    PlayerService.playingAyah.value = null;
  });
  tearDown(() {
    SleepTimer.debugReset();
    PlayerService.now.value = null;
  });

  test('minutes: fades in the last minute, pauses, restores volume', () async {
    await SleepTimer.start(15);
    expect(SleepTimer.choice.value, 15);
    expect(SleepTimer.left.value, const Duration(minutes: 15));
    now = now.add(const Duration(minutes: 14));
    await SleepTimer.onTick();
    expect(vol, closeTo(0.8, 0.001));
    now = now.add(const Duration(seconds: 30));
    await SleepTimer.onTick();
    expect(vol, closeTo(0.4, 0.01));
    expect(pauses, 0);
    // الشاشة مطفية والثواني تأخرت: يحسب من الساعة
    now = now.add(const Duration(minutes: 5));
    await SleepTimer.onTick();
    expect(pauses, 1);
    expect(SleepTimer.choice.value, isNull);
    expect(vol, closeTo(0.8, 0.001));
  });

  test('cancel during fade restores the volume', () async {
    await SleepTimer.start(15);
    now = now.add(const Duration(minutes: 14, seconds: 45));
    await SleepTimer.onTick();
    expect(vol, lessThan(0.3));
    await SleepTimer.cancel();
    expect(vol, closeTo(0.8, 0.001));
    expect(pauses, 0);
  });

  test('end of surah: stops when the next surah would start', () async {
    expect(SleepTimer.canEndOfSurah, isTrue);
    await SleepTimer.startEndOfSurah();
    expect(SleepTimer.choice.value, -1);
    expect(SleepTimer.takeEndOfSurah(), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(pauses, 1);
    expect(SleepTimer.choice.value, isNull);
    expect(SleepTimer.takeEndOfSurah(), isFalse);
  });

  test('stopping the audio removes the timer', () async {
    await SleepTimer.start(30);
    PlayerService.now.value = null;
    await Future<void>.delayed(Duration.zero);
    expect(SleepTimer.choice.value, isNull);
    expect(pauses, 0);
  });

  test('no end-of-surah without a surah (e.g. a tafsir clip)', () async {
    PlayerService.now.value = const NowPlaying('تفسير', '');
    expect(SleepTimer.canEndOfSurah, isFalse);
    await SleepTimer.startEndOfSurah();
    expect(SleepTimer.choice.value, isNull);
  });

  test('strings in every language', () {
    for (final l in kLanguages) {
      for (final k in [
        'sleep_title',
        'sleep_end_surah',
        'sleep_off',
        'sleep_end_hint',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
      expect(
        Strings.get(l.code, 'sleep_left', {'t': '9:59'}),
        contains('9:59'),
      );
    }
  });

  testWidgets('card shows only while playing; off by default', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    PlayerService.now.value = null;
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: SleepTimerCard()),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('sleep_card')), findsNothing);
    PlayerService.now.value = const NowPlaying('سورة الملك', 'قارئ', surah: 67);
    await t.pump();
    expect(find.byKey(const ValueKey('sleep_card')), findsOneWidget);
    final off = t.widget<ChoiceChip>(find.byKey(const ValueKey('sleep_off')));
    expect(off.selected, isTrue);
    await t.tap(find.byKey(const ValueKey('sleep_30')));
    await t.pump();
    expect(SleepTimer.choice.value, 30);
    expect(find.byKey(const ValueKey('sleep_left')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sleep_off')));
    await t.pump();
    expect(SleepTimer.choice.value, isNull);
    PlayerService.now.value = const NowPlaying('إذاعة', '', isLive: true);
    await t.pump();
    expect(find.byKey(const ValueKey('sleep_card')), findsNothing);
  });
}
