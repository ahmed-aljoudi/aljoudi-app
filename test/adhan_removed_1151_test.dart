import 'dart:convert';

import 'package:aljoodi/config/media_config.dart';
import 'package:aljoodi/services/adhan_downloads.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('١.١٥.١: «أذان عاقب عزيز» و«أذان طويل» انشالوا من التنزيل', () {
    expect(MediaConfig.downloadableAdhan('aaqib_azeez'), isNull);
    expect(MediaConfig.downloadableAdhan('azan_long'), isNull);
    // «أذان هادئ» وأذان الفجر باقيين داخل التطبيق
    final ids = MediaConfig.adhanVoices.map((v) => v.id).toList();
    expect(ids, containsAll(['calm', 'fajr']));
    // ١ ك٢ ٢٠٢٧: الأساسي للتنزيل الجديد: فجر مسجد IANT، والباقي التكبير الرسمي
    expect(MediaConfig.defaultPrayerSound('dhuhr'), 'adhan_takbeer');
    expect(MediaConfig.defaultPrayerSound('fajr'), 'adhan_fajr_iant');
  });

  test(
    'اللي نزّلهم من قبل: ينمسحون واختياره يرجع للافتراضي (مو عاقب)',
    () async {
      SharedPreferences.setMockInitialValues({
        'customSounds': jsonEncode([
          {
            'id': 'dl_aaqib_azeez',
            'name': 'Adhan by Aaqib Azeez',
            'uri': 'content://x/1',
          },
          {'id': 'dl_azan_long', 'name': 'Long adhan', 'uri': 'content://x/2'},
          {'id': 'mine_1', 'name': 'My adhan', 'uri': 'content://x/3'},
        ]),
        'soundReset2027': true,
        'prayerSounds': jsonEncode({
          'dhuhr': 'dl_aaqib_azeez',
          'asr': 'dl_azan_long',
          'isha': 'mine_1',
        }),
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await AdhanDownloads.purgeRemoved(s);
      final left = s.customSounds.map((c) => c['id']).toList();
      expect(left, ['mine_1'], reason: 'أذان من ملف الهاتف يبقى');
      expect(s.prayerSound('dhuhr'), 'adhan_takbeer');
      expect(s.prayerSound('asr'), 'adhan_takbeer');
      expect(s.prayerSound('isha'), 'mine_1');
      // مرة ثانية ما يسوي شي
      await AdhanDownloads.purgeRemoved(s);
      expect(s.customSounds.length, 1);
    },
  );
}
