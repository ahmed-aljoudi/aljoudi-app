import 'package:aljoodi/screens/settings/alert_sounds_screen.dart';
import 'package:aljoodi/services/adhan_downloads.dart';
import 'package:aljoodi/services/alert_sounds.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:aljoodi/services/notification_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// أحمد ١ ك٢ ٢٠٢٧: «اسمع الصوت» بجنب الأذان المنزّل كان يطلع إشعار تجربة
/// بجرس الموبايل. هسه يشغّل ملف الأذان نفسه بمشغّل التطبيق، وضغطة ثانية توقفه.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ch = MethodChannel('aljoodi/system');
  final calls = <MethodCall>[];
  var playing = false;

  setUp(() {
    calls.clear();
    playing = false;
    SystemService.debugAndroid = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (c) async {
          calls.add(c);
          if (c.method == 'previewSound') {
            playing = !playing;
            return true;
          }
          if (c.method == 'previewPlaying') return playing;
          return true;
        });
  });

  tearDown(() async {
    await SystemService.stopPreview();
    SystemService.debugAndroid = null;
  });

  test('الأذان المنزّل: يشتغل ملفه نفسه، مو إشعار', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await s.addCustomSound('dl_jubouri_bayat', 'Jubouri', 'content://media/1');
    await NotificationService.preview(s, 'dl_jubouri_bayat');
    final c = calls.singleWhere((c) => c.method == 'previewSound');
    expect((c.arguments as Map)['uri'], 'content://media/1');
    // الملف الأصلي (MP3)، والبداية الهادئة وقت التشغيل
    expect((c.arguments as Map)['fade'], isTrue);
    expect(SystemService.previewing.value, 'dl_jubouri_bayat');
    // ضغطة ثانية توقفه
    await NotificationService.preview(s, 'dl_jubouri_bayat');
    expect(SystemService.previewing.value, isNull);
  });

  test('أذان داخل التطبيق ونغمة: يشتغل ملفه من res/raw', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    await NotificationService.preview(s, 'tone_soft');
    final c = calls.singleWhere((c) => c.method == 'previewSound');
    expect((c.arguments as Map)['file'], 'tone_soft');
    expect((c.arguments as Map)['fade'], isFalse);
    expect(SystemService.previewing.value, 'tone_soft');
  });

  test('قناة الإشعار تتغيّر إذا الملف تغيّر (مسح ونزّل من جديد)', () {
    const a = AlertSound('dl_x', 'x', 'x', null, uri: 'content://media/1');
    const b = AlertSound('dl_x', 'x', 'x', null, uri: 'content://media/2');
    String id(AlertSound x) => (NotificationService.details(
      x,
      lang: 'ar',
      loud: false,
    ).android!).channelId;
    expect(id(a), isNot(id(b)));
    expect(id(a), startsWith('aljoodi_dl_x_'));
    const t = AlertSound('tone_soft', 'x', 'x', 'tone_soft');
    expect(id(t), 'aljoodi_tone_soft');
  });

  testWidgets(
    'أذان الفجر بقائمة الظهر: يبيّن بس ما ينختار، ويطلع «للفجر فقط»',
    (t) async {
      SharedPreferences.setMockInitialValues({
        'language': 'ar',
        'onboardingDone': true,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await s.addCustomSound('dl_amin_fajr', 'Amin', 'content://media/9');
      String? picked = 'none';
      await t.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: Builder(
              builder: (c) => Scaffold(
                body: TextButton(
                  onPressed: () async =>
                      picked = await AlertSoundsScreen.pickSound(
                        c,
                        'tone_soft',
                        forPrayer: 'dhuhr',
                      ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('sound_fajr_only_dl_amin_fajr'));
      await t.scrollUntilVisible(
        row,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(row);
      await t.pumpAndSettle();
      expect(find.textContaining('للفجر فقط'), findsWidgets);
      expect(find.textContaining('الصلاة خير من النوم'), findsOneWidget);
      expect(picked, 'none'); // ما انختار
      expect(AlertSounds.byId('dl_amin_fajr').fajrOnly, isTrue);
    },
  );

  test(
    'الفجر أذان IANT والباقي التكبير للكل مرة وحدة بالتحديث، وبعدها الاختيار يبقى',
    () async {
      SharedPreferences.setMockInitialValues({});
      final fresh = SettingsService(await SharedPreferences.getInstance());
      expect(fresh.prayerSound('fajr'), 'adhan_fajr_iant');
      expect(fresh.prayerSound('dhuhr'), 'adhan_takbeer');
      expect(AlertSounds.byId('adhan_fajr_iant').fajrOnly, isTrue);

      SharedPreferences.setMockInitialValues({
        'onboardingDone': true,
        'prayerSounds': '{"asr":"tone_nay","fajr":"adhan_fajr"}',
        'prayerMuted': ['maghrib'],
      });
      final old = SettingsService(await SharedPreferences.getInstance());
      expect(old.prayerSound('fajr'), 'adhan_fajr_iant');
      expect(old.prayerSound('dhuhr'), 'adhan_takbeer');
      // حتى اللي جان مختار صوت: يرجع للأساسي مرة وحدة (أحمد، مكالمة ١ ك٢)
      expect(old.prayerSound('asr'), 'adhan_takbeer');
      expect(old.isPrayerMuted('maghrib'), isTrue); // الكتم يبقى
      await old.setPrayerSound('asr', 'tone_nay');
      final again = SettingsService(await SharedPreferences.getInstance());
      expect(again.prayerSound('asr'), 'tone_nay'); // ما يرجع مرة ثانية
    },
  );

  test(
    'التكبير القديم (من الأذان الهادئ) ينشال ومكانه التكبير الرسمي',
    () async {
      SharedPreferences.setMockInitialValues({
        'onboardingDone': true,
        'customSounds':
            '[{"id":"custom_takbeer","name":"تكبير","uri":"content://media/5"}]',
        'prayerSounds': '{"dhuhr":"custom_takbeer","fajr":"adhan_fajr"}',
        'soundReset2027': true,
        'iqamaSound': 'custom_takbeer',
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await AdhanDownloads.replaceOldTakbeer(s);
      expect(s.customSounds, isEmpty);
      expect(s.prayerSound('dhuhr'), 'adhan_takbeer');
      expect(s.prayerSound('fajr'), 'adhan_fajr');
      expect(s.iqamaSound, 'adhan_takbeer');
      expect(calls.where((c) => c.method == 'deleteSound').single.arguments, {
        'uri': 'content://media/5',
      });
      expect(AlertSounds.byId('adhan_takbeer').fajrOnly, isFalse);
      expect(find.byKey(const ValueKey('takbeer_add')), findsNothing);
    },
  );

  test(
    'أذان منزّل قديم (WAV الكبير) ينبدّل بملفه الأصلي ويبقى اختيار الصلاة عليه',
    () async {
      SharedPreferences.setMockInitialValues({
        'onboardingDone': true,
        'customSounds':
            '[{"id":"dl_amin_fajr","name":"Amin","uri":"content://media/7"}]',
        'prayerSounds': '{"fajr":"dl_amin_fajr"}',
        'soundReset2027': true,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      expect(s.customSounds.single['v2'], isNull);
      await s.replaceCustomSoundUri('dl_amin_fajr', 'content://media/9');
      expect(s.customSounds.single['uri'], 'content://media/9');
      expect(s.customSounds.single['v2'], '1');
      expect(s.prayerSound('fajr'), 'dl_amin_fajr');
      // الجديد ينحفظ v2 من أول مرة، فما ينزل مرة ثانية
      await s.addCustomSound('dl_x', 'x', 'content://media/3', v2: true);
      expect(s.customSounds.last['v2'], '1');
    },
  );

  test('بدون واي فاي: ما ينزل شي للتبديل', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (c) async {
          calls.add(c);
          return c.method == 'onWifi' ? false : true;
        });
    SharedPreferences.setMockInitialValues({
      'customSounds':
          '[{"id":"dl_amin_fajr","name":"Amin","uri":"content://media/7"}]',
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await AdhanDownloads.shrinkOldDownloads(s);
    expect(s.customSounds.single['uri'], 'content://media/7');
    expect(calls.where((c) => c.method == 'importAdhanFile'), isEmpty);
  });
}
