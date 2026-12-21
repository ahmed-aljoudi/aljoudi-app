import 'dart:io';

import 'package:aljoodi/data/fasting_data.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1.8.0: وضع رمضان التلقائي، والصوت داخل التطبيق
void main() {
  test('وضع رمضان: يبدي قبل رمضان بيومين وينتهي بآخر يوم منه', () {
    final start = Fasting.ramadanStart(DateTime(2027, 1, 1), 0)!;
    final days = Fasting.ramadanDays(start, 0);
    expect(days.length, inInclusiveRange(29, 30));
    DateTime d(int n) => start.add(Duration(days: n));
    expect(Fasting.ramadanSeason(d(-3), 0), isNull);
    expect(Fasting.ramadanSeason(d(-2), 0), start);
    expect(Fasting.ramadanSeason(d(-1), 0), start);
    expect(Fasting.ramadanSeason(start, 0), start);
    expect(Fasting.ramadanSeason(days.last, 0), start);
    // العيد وبعده: يرجع كل شي مثل قبل
    expect(
      Fasting.ramadanSeason(days.last.add(const Duration(days: 1)), 0),
      isNull,
    );
    // يوم زايد أو ناقص حسب إعلان البلد يحرّك البداية
    expect(Fasting.ramadanStart(DateTime(2027, 1, 1), 1), isNot(start));
  });

  test('الإمساك والبرنامج: اختيارات تنحفظ، وكل يوم لحاله', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.ramadanAuto, isTrue);
    expect(s.imsakMinutes, 10);
    await s.setImsakMinutes(0);
    expect(s.imsakMinutes, 0);
    await s.setImsakMinutes(7); // مو من الاختيارات
    expect(s.imsakMinutes, 0);
    await s.setRamadanAuto(false);
    expect(s.ramadanAuto, isFalse);
    final day = DateTime(2027, 2, 10);
    await s.toggleRamadanTask(day, 'fast');
    await s.toggleRamadanTask(day, 'juz');
    expect(s.ramadanDoneOn(day), {'fast', 'juz'});
    await s.toggleRamadanTask(day, 'fast');
    expect(s.ramadanDoneOn(day), {'juz'});
    expect(s.ramadanDoneOn(day.add(const Duration(days: 1))), isEmpty);
  });

  test(
    'الصوت داخل التطبيق: كامل بالبداية، وينحفظ، والأذان يروح للأندرويد',
    () async {
      SharedPreferences.setMockInitialValues({});
      final s = SettingsService(await SharedPreferences.getInstance());
      expect(s.adhanVolume, 1.0);
      expect(s.quranVolume, 1.0);
      final key = s.notificationKey;
      await s.setVolumes(adhan: 0.5, quran: 0.3);
      expect(s.adhanVolume, 0.5);
      expect(s.quranVolume, 0.3);
      expect(s.notificationKey, isNot(key));
      await s.setVolumes(adhan: 0);
      expect(s.adhanVolume, greaterThan(0)); // ما يصير صامت بالغلط
      final n = File(
        'lib/services/notification_service.dart',
      ).readAsStringSync();
      expect(n, contains("'vol': s.adhanVolume"));
      final k = File(
        'android/app/src/main/kotlin/com/aljoodi/app/AdhanPlayer.kt',
      ).readAsStringSync();
      expect(k, contains('setVolume(vol, vol)'));
      expect(k, contains('optBoolean("buttons", true)'));
    },
  );

  test(
    'إشعار القفل: «الصلاة القادمة»، والأرقام هي الأصل والساعة اختيار',
    () async {
      expect(Strings.get('ar', 'lock_next'), startsWith('الصلاة القادمة'));
      SharedPreferences.setMockInitialValues({});
      final s = SettingsService(await SharedPreferences.getInstance());
      expect(s.lockClock, isFalse);
      final n = File(
        'lib/services/notification_service.dart',
      ).readAsStringSync();
      expect(n, contains("join('\\n')"));
      expect(n, contains('\\u00A0'));
      final d = File(
        'android/app/src/main/kotlin/com/aljoodi/app/LockDial.kt',
      ).readAsStringSync();
      expect(d, contains('SIZE * 2'));
    },
  );

  test('كلمات رمضان والصوت بكل اللغات', () {
    for (final l in kLanguages) {
      for (final k in [
        'ramadan_mode_title',
        'suhoor_time',
        'imsak_time',
        'ram_p_juz',
        'hilal_dua',
        'volume_title',
        'volume_hint',
        'lock_face',
      ]) {
        expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
      }
    }
  });
}
