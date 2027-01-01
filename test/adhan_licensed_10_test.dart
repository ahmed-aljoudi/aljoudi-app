import 'package:aljoodi/config/media_config.dart';
import 'dart:convert';

import 'package:aljoodi/services/alert_sounds.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('٢٧ ك١: العشرة اللي اعتمدها أحمد تنزل بضغطة، وبس هم', () {
    final ids = MediaConfig.downloadableAdhans.map((a) => a.id).toList();
    expect(ids, [
      'jubouri_bayat',
      'jubouri_saba',
      'jubouri_hijazi',
      'amin_lami',
      'amin_fajr',
      'bellaha',
      'bajwa_fajr',
      'djazuli_fajr',
      'izberbash',
      'bas_fajr',
      'qatami',
    ]);
    expect(ids.toSet().length, ids.length);
    for (final a in MediaConfig.downloadableAdhans) {
      expect(
        a.url,
        'https://github.com/ahmed-aljoudi/aljoudi-app/releases/download/'
        'adhan-licensed-v1/${a.id}.mp3',
      );
      expect(a.license, 'CC BY 3.0');
      expect(a.sourcePage, startsWith('https://www.youtube.com/watch?v='));
      if (a.id != 'qatami') expect(a.credit, contains('Athaan.org'));
      // الاسم والبلد بس، بدون مذهب
      for (final w in [
        'سني',
        'شيعي',
        'جعفري',
        'حنفي',
        'مالكي',
        'شافعي',
        'حنبلي',
      ]) {
        expect(a.title(true), isNot(contains(w)));
      }
    }
    // المرفوضين ما ينضافون
    final all = MediaConfig.downloadableAdhans
        .map((a) => '${a.nameAr} ${a.nameEn}')
        .join(' ');
    for (final w in [
      'خلف',
      'Khalaf',
      'نورين',
      'Noreen',
      'عاقب',
      'Aaqib',
      'Hulusi',
      'حلوصي',
      'Vakf',
    ]) {
      expect(all, isNot(contains(w)));
    }
  });

  test('أذانات الفجر للفجر بس، والباقي لكل الصلوات', () {
    final fajr = {
      for (final a in MediaConfig.downloadableAdhans)
        a.id: AlertSounds.isFajrText(a.id),
    };
    expect(fajr['amin_fajr'], isTrue);
    expect(fajr['bajwa_fajr'], isTrue);
    // مسجد IANT صار أذان الفجر الأساسي داخل التطبيق (أحمد ١ ك٢ ٢٠٢٧)
    expect(fajr.containsKey('iant_fajr'), isFalse);
    expect(fajr['djazuli_fajr'], isTrue);
    expect(fajr['bas_fajr'], isTrue);
    expect(fajr['jubouri_bayat'], isFalse);
    expect(fajr['bellaha'], isFalse);
    expect(fajr['izberbash'], isFalse);
    expect(fajr['qatami'], isFalse);
  });

  test('الاسم يطلع مع البلد', () {
    final a = MediaConfig.downloadableAdhan('jubouri_bayat')!;
    expect(a.title(true), 'محمد رياض الجبوري (بيات)، العراق');
    expect(
      MediaConfig.downloadableAdhan('bas_fajr')!.title(true),
      'مصطفى باش (الفجر)، تركيا',
    );
    final b = MediaConfig.downloadableAdhan('amin_lami')!;
    expect(b.title(true), 'محمد أمين (لامي)');
  });

  test('أحمد ٢٧ ك١: أذان الفجر المنزّل للفجر بس', () async {
    SharedPreferences.setMockInitialValues({
      'customSounds': jsonEncode([
        {
          'id': 'dl_amin_fajr',
          'name': 'Mohammed Amin (Fajr)',
          'uri': 'content://x/1',
        },
        {
          'id': 'dl_jubouri_bayat',
          'name': 'Al-Jubouri',
          'uri': 'content://x/2',
        },
      ]),
      'prayerSounds': jsonEncode({'dhuhr': 'dl_amin_fajr'}),
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(AlertSounds.byId('dl_amin_fajr').fajrOnly, isTrue);
    expect(AlertSounds.byId('dl_jubouri_bayat').fajrOnly, isFalse);
    // اختيار قديم غلط للظهر يرجع للافتراضي
    expect(s.prayerSound('dhuhr'), isNot('dl_amin_fajr'));
    // «لكل الصلوات» بأذان فجر يحطه للفجر بس
    await s.setAllPrayerSounds('dl_amin_fajr');
    expect(s.prayerSound('fajr'), 'dl_amin_fajr');
    for (final k in ['dhuhr', 'asr', 'maghrib', 'isha']) {
      expect(s.prayerSound(k), isNot('dl_amin_fajr'));
    }
    // أذان غير الفجر يصلح لكل الصلوات
    await s.setAllPrayerSounds('dl_jubouri_bayat');
    expect(s.prayerSound('isha'), 'dl_jubouri_bayat');
  });
}
