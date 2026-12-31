// أحمد ٣١ ك١: «الاثنين»: صوت محمد جمعة لكل ذكر (OpenDua) وصوت العفاسي
// للصباح والمساء (IslamHouse)، والأصل صوت الهاتف كما هو.
import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/data/opendua_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/azkar_audio.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('default voice stays the phone voice', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.azkarVoice, 'device');
    await s.setAzkarVoice('jumah');
    expect(s.azkarVoice, 'jumah');
    await s.setAzkarVoice('nonsense');
    expect(s.azkarVoice, 'jumah');
  });

  test('every OpenDua clip belongs to one of our own dhikr texts', () {
    final ours = <String>{
      for (final c in kAdhkar)
        for (final d in [...c.items, ...c.more])
          if (d.text != null) openDuaKey(d.text!),
    };
    for (final k in kOpenDuaClips.keys) {
      expect(ours.contains(k), isTrue, reason: k);
    }
    expect(kOpenDuaClips.length, greaterThan(100));
    for (final c in kOpenDuaClips.values) {
      expect(c.url, startsWith('https://audio.opendua.org/hisn/v0.0.3/OD-'));
      expect(c.meaningEn.trim(), isNotEmpty);
    }
  });

  test('morning azkar: Sayyid al-Istighfar maps to its own recording', () {
    final d = kAdhkar
        .firstWhere((c) => c.id == 'morning')
        .items
        .firstWhere((d) => (d.text ?? '').contains('أَبُوءُ لَكَ'));
    expect(openDuaFor(d.text)?.file, 'OD-079');
  });

  test('Afasy links are IslamHouse files named on the permission pages', () {
    expect(AzkarAudio.afasyMorningUrl, contains('d1.islamhouse.com'));
    expect(AzkarAudio.afasyMorningUrl, endsWith('Azkar_AlSba7.mp3'));
    expect(AzkarAudio.afasyEveningUrl, endsWith('Azkar_AlMsa.mp3'));
    expect(AzkarAudio.afasyMorningPage, contains('92368'));
    expect(AzkarAudio.afasyEveningPage, contains('327603'));
  });

  test('voice strings exist in all 27 languages', () {
    for (final l in kLanguages) {
      for (final k in [
        'azkar_voice_title',
        'azkar_voice_device',
        'azkar_voice_jumah',
        'azkar_voice_afasy',
        'azkar_afasy_listen',
        'azkar_download',
        'azkar_meaning',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
        if (l.code != 'ar') {
          expect(
            Strings.get(l.code, k),
            isNot(Strings.get('ar', k)),
            reason: '${l.code} $k',
          );
        }
      }
    }
  });
}
