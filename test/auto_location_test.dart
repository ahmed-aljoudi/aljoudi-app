import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/services/location_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final baghdad = kCities.firstWhere((c) => c.nameEn == 'Baghdad');
  final erbil = kCities.firstWhere((c) => c.nameEn == 'Erbil');

  group('الموقع التلقائي', () {
    test('داخل نفس المدينة ما يتغيّر شي', () {
      final p = LocationService.placeFor(
        baghdad,
        baghdad.lat + 0.05,
        baghdad.lng + 0.05,
        nameAr: 'موقعي',
        nameEn: 'My location',
        zone: 'Asia/Baghdad',
      );
      expect(p, isNull);
    });

    test('بغداد ← أربيل: ياخذ أربيل من القائمة باسمها', () {
      final p = LocationService.placeFor(
        baghdad,
        36.20,
        44.02,
        nameAr: 'موقعي',
        nameEn: 'My location',
        zone: 'Asia/Baghdad',
      );
      expect(p, same(erbil));
      expect(
        LocationService.nearestKnownCity(36.20, 44.02),
        kCities.indexOf(erbil),
      );
    });

    test(
      'بغداد ← إسطنبول: مكان تركي وطريقة الحساب تتغيّر ويا الدولة',
      () async {
        final p = LocationService.placeFor(
          baghdad,
          41.0082,
          28.9784,
          nameAr: 'موقعي',
          nameEn: 'My location',
          zone: 'Europe/Istanbul',
        )!;
        expect(p.country, 'TR');
        expect(p.timeZone, 'Europe/Istanbul');
        expect(LocationService.nearestKnownCity(41.0082, 28.9784), isNull);

        SharedPreferences.setMockInitialValues({'methodKey': 'iraq'});
        final s = SettingsService(await SharedPreferences.getInstance());
        await s.applyAutoPlace(p);
        expect(s.customPlace?.country, 'TR');
        expect(s.methodKey, isNot('iraq'));
        expect(s.methodKey, kCountryMethods['TR']);

        // رجع للعراق: التقويم الرسمي بالعراق يرجع
        await s.applyAutoPlace(erbil);
        expect(s.customPlace, isNull);
        expect(s.city, same(erbil));
        expect(s.methodKey, 'iraq');
      },
    );

    test('اختيار مدينة عراقية ما يغيّر طريقة يستخدمها الناس بالعراق', () async {
      SharedPreferences.setMockInitialValues({'methodKey': 'mwl'});
      final s = SettingsService(await SharedPreferences.getInstance());
      await s.setCity(kCities.indexOf(erbil));
      expect(s.methodKey, 'mwl');
    });

    test('مطفي بالبداية، ويتشغل ويتطفى', () async {
      SharedPreferences.setMockInitialValues({});
      final s = SettingsService(await SharedPreferences.getInstance());
      expect(s.autoLocation, isFalse);
      await s.setAutoLocation(true);
      expect(s.autoLocation, isTrue);
      await s.setAutoLocation(false);
      expect(s.autoLocation, isFalse);
    });

    test('كلمات الموقع موجودة بكل اللغات', () {
      final ar = Strings.get('ar', 'loc_first_title');
      for (final l in kLanguages) {
        for (final k in [
          'auto_loc_changed',
          'auto_loc_title',
          'auto_loc_sub',
          'loc_first_title',
          'loc_first_body',
          'loc_first_manual',
          'loc_first_auto',
          'loc_first_failed',
        ]) {
          expect(Strings.get(l.code, k), isNot(k), reason: '${l.code} $k');
        }
        expect(Strings.get(l.code, 'auto_loc_changed'), contains('{name}'));
        if (l.code != 'ar') {
          expect(
            Strings.get(l.code, 'loc_first_title'),
            isNot(ar),
            reason: l.code,
          );
        }
      }
    });
  });
}
