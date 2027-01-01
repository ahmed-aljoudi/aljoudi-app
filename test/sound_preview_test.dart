import 'package:aljoodi/services/alert_sounds.dart';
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
    expect(SystemService.previewing.value, 'tone_soft');
  });

  test('قناة الإشعار تتغيّر إذا الملف تغيّر (مسح ونزّل من جديد)', () {
    const a = AlertSound('dl_x', 'x', 'x', null, uri: 'content://media/1');
    const b = AlertSound('dl_x', 'x', 'x', null, uri: 'content://media/2');
    String id(AlertSound x) =>
        (NotificationService.details(x, lang: 'ar', loud: false).android!)
            .channelId;
    expect(id(a), isNot(id(b)));
    expect(id(a), startsWith('aljoodi_dl_x_'));
    const t = AlertSound('tone_soft', 'x', 'x', 'tone_soft');
    expect(id(t), 'aljoodi_tone_soft');
  });
}
