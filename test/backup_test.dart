import 'package:aljoodi/services/backup_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('النسخة ترجع كل القيم بأنواعها، وأشياء الجهاز ما تنقل', () async {
    SharedPreferences.setMockInitialValues({
      'quranFontSize': 31.5,
      'qadaOwed': 4,
      'nightMode': true,
      'reciterName': 'x',
      'fridayDone': ['ghusl', 'kahf'],
      'userBgPath': '/data/old/bg.jpg',
    });
    final p = await SharedPreferences.getInstance();
    final text = BackupService.encode(p, now: DateTime(2026, 12, 22));
    expect(text.contains('userBgPath'), isFalse);

    // جهاز جديد بقيم ثانية
    SharedPreferences.setMockInitialValues({
      'qadaOwed': 9,
      'tasbeehTarget': 99,
      'userBgPath': '/data/new/bg.jpg',
    });
    final p2 = await SharedPreferences.getInstance();
    final s = SettingsService(p2);
    final n = await BackupService.restore(p2, text, check: s.reloadAll);
    expect(n, 5);
    expect(p2.getDouble('quranFontSize'), 31.5);
    expect(p2.getInt('qadaOwed'), 4);
    expect(p2.getBool('nightMode'), isTrue);
    expect(p2.getStringList('fridayDone'), ['ghusl', 'kahf']);
    expect(p2.containsKey('tasbeehTarget'), isFalse);
    expect(p2.getString('userBgPath'), '/data/new/bg.jpg');

    expect(s.qadaOwed, 4);
  });

  test('ملف مو صالح ما يغيّر شي', () async {
    SharedPreferences.setMockInitialValues({'qadaOwed': 2});
    final p = await SharedPreferences.getInstance();
    expect(await BackupService.restore(p, 'hello'), -1);
    expect(
      await BackupService.restore(p, '{"app":"other","v":1,"data":{}}'),
      -1,
    );
    expect(
      await BackupService.restore(
        p,
        '{"app":"aljoodi","v":1,"data":{"a":{"t":"i","v":"x"}}}',
      ),
      -1,
    );
    expect(
      await BackupService.restore(p, '{"app":"aljoodi","v":99,"data":{}}'),
      -1,
    );
    expect(p.getInt('qadaOwed'), 2);
  });

  test('اسم الملف فيه التاريخ', () {
    expect(
      BackupService.fileName(DateTime(2026, 3, 5)),
      'aljoodi-backup-2026-03-05.json',
    );
  });

  test('ملف بنوع غلط يرجّع البيانات القديمة', () async {
    SharedPreferences.setMockInitialValues({'qadaOwed': 2});
    final p = await SharedPreferences.getInstance();
    final s = SettingsService(p);
    const bad =
        '{"app":"aljoodi","v":1,"data":{"customPlace":{"t":"l","v":["x"]}}}';
    expect(await BackupService.restore(p, bad, check: s.reloadAll), -1);
    expect(p.getInt('qadaOwed'), 2);
    expect(s.qadaOwed, 2);
  });

  test('1.14.1: الترتيل ينتقل، وعرض التنزيل يرجع بالموبايل الجديد', () async {
    SharedPreferences.setMockInitialValues({
      'tarteelFontSize': 26.0,
      'tarteelLive': false,
      'tarteelLastPage': 50,
      'tarteelLiveOffered': true,
      'printedOffered': true,
      'tarteelBaseOffered': true,
    });
    final p = await SharedPreferences.getInstance();
    final data = BackupService.export(p)['data'] as Map;
    expect(
      data.keys,
      containsAll(['tarteelFontSize', 'tarteelLive', 'tarteelLastPage']),
    );
    expect(data.containsKey('tarteelLiveOffered'), isFalse);
    expect(data.containsKey('printedOffered'), isFalse);
    expect(data.containsKey('tarteelBaseOffered'), isFalse);
  });
}
