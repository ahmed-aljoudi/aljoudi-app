import 'dart:async';
import 'dart:math' as math;

import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/models/city.dart';
import 'package:aljoodi/screens/qibla_screen.dart';
import 'package:aljoodi/services/compass_math.dart';
import 'package:aljoodi/services/prayer_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const baghdad = City('بغداد', 33.3152, 44.3661, 'Baghdad');

double greatCircle(double lat, double lng) {
  double r(double d) => d * math.pi / 180;
  final la1 = r(lat), lo1 = r(lng), la2 = r(21.4225), lo2 = r(39.8262);
  final y = math.sin(lo2 - lo1) * math.cos(la2);
  final x =
      math.cos(la1) * math.sin(la2) -
      math.sin(la1) * math.cos(la2) * math.cos(lo2 - lo1);
  return CompassMath.norm360(math.atan2(y, x) * 180 / math.pi);
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('qibla bearing', () {
    test('Baghdad is about 200° from true north', () {
      final q = PrayerService.qiblaFor(baghdad);
      expect(q, closeTo(199.8, 0.3));
      expect(q, closeTo(greatCircle(baghdad.lat, baghdad.lng), 0.1));
    });
    test('other cities match the great-circle formula', () {
      for (final c in const [
        City('a', 51.5074, -0.1278, 'London'),
        City('b', 41.0082, 28.9784, 'Istanbul'),
        City('c', -6.2088, 106.8456, 'Jakarta'),
        City('d', 40.7128, -74.006, 'New York'),
      ]) {
        expect(
          CompassMath.diff180(
            PrayerService.qiblaFor(c),
            greatCircle(c.lat, c.lng),
          ).abs(),
          lessThan(0.2),
          reason: c.nameEn,
        );
      }
    });
  });

  group('compass math', () {
    test('Baghdad declination is about +5° east (WMM-2025)', () {
      final d = CompassMath.declination(33.3152, 44.3661, DateTime(2026, 12));
      expect(d, inInclusiveRange(4.0, 6.0));
      final f = CompassMath.expectedFieldUt(33.3152, 44.3661);
      expect(f, inInclusiveRange(42.0, 52.0));
    });
    test('magnetic to true and wrap-around', () {
      expect(CompassMath.trueFromMagnetic(358, 5), closeTo(3, 1e-9));
      expect(CompassMath.trueFromMagnetic(-170, 5), closeTo(195, 1e-9));
      expect(CompassMath.diff180(10, 350), closeTo(20, 1e-9));
      expect(CompassMath.diff180(350, 10), closeTo(-20, 1e-9));
    });
    test('smoother handles 359 → 1 without spinning', () {
      final s = HeadingSmoother(alpha: 0.5);
      s.add(359);
      expect(s.add(1), closeTo(0, 1e-9));
    });
    test('field check', () {
      expect(CompassMath.fieldLooksNormal(47, 47), isTrue);
      expect(CompassMath.fieldLooksNormal(90, 47), isFalse);
      expect(CompassMath.fieldLooksNormal(20, 47), isFalse);
    });
    test('sun at solar noon in Baghdad, December', () {
      // الظهر الشمسي ببغداد بالشتاء حوالي ٨:٥٨ بتوقيت غرينتش
      final s = CompassMath.sun(
        DateTime.utc(2026, 12, 16, 8, 58),
        33.3152,
        44.3661,
      );
      expect(CompassMath.diff180(s.azimuth, 180).abs(), lessThan(3));
      expect(s.altitude, closeTo(33.4, 1.0));
      final night = CompassMath.sun(
        DateTime.utc(2026, 6, 21, 21),
        33.3152,
        44.3661,
      );
      expect(night.altitude, lessThan(0));
      final morning = CompassMath.sun(
        DateTime.utc(2026, 12, 16, 6),
        33.3152,
        44.3661,
      );
      // الصبح الشمس بالجنوب الشرقي
      expect(morning.azimuth, inInclusiveRange(110, 170));
    });
  });

  group('qibla screen', () {
    late StreamController<CompassEvent> compass;
    late StreamController<double> field;

    setUp(() {
      compass = StreamController<CompassEvent>.broadcast();
      field = StreamController<double>.broadcast();
      QiblaScreen.debugEvents = compass.stream;
      QiblaScreen.debugField = field.stream;
      QiblaScreen.debugTilt = Stream.value(0);
      QiblaScreen.debugNow = DateTime.utc(2026, 12, 16, 9);
    });
    tearDown(() {
      QiblaScreen.debugEvents = null;
      QiblaScreen.debugField = null;
      QiblaScreen.debugTilt = null;
      QiblaScreen.debugNow = null;
    });

    CompassEvent ev(double h, [double acc = 15]) =>
        CompassEvent.fromList([h, h, acc]);

    Future<SettingsService> open(WidgetTester t) async {
      SharedPreferences.setMockInitialValues({
        'language': 'ar',
        'onboardingDone': true,
      });
      final s = SettingsService(await SharedPreferences.getInstance());
      await t.binding.setSurfaceSize(const Size(420, 2400));
      await t.pumpWidget(
        AppScope(
          settings: s,
          child: MaterialApp(
            theme: AppTheme.light(font: AppTheme.fontFor('ar')),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: QiblaScreen(),
            ),
          ),
        ),
      );
      return s;
    }

    Future<void> feed(WidgetTester t, double h, {int n = 40}) async {
      for (var i = 0; i < n; i++) {
        compass.add(ev(h));
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    testWidgets('magnetic reading gets declination and interference warns', (
      t,
    ) async {
      final s = await open(t);
      await feed(t, 195);
      final decl = CompassMath.declination(s.city.lat, s.city.lng);
      final shown = (195 + decl).round();
      expect(
        find.textContaining(
          Strings.get('ar', 'qibla_your_heading').split('{')[0],
        ),
        findsOneWidget,
      );
      const ar = '٠١٢٣٤٥٦٧٨٩';
      final shownAr = '$shown'.split('').map((d) => ar[int.parse(d)]).join();
      expect(find.textContaining(shownAr), findsWidgets);
      expect(find.text(Strings.get('ar', 'qibla_aligned')), findsOneWidget);

      for (var i = 0; i < 20; i++) {
        field.add(120);
        await t.pump(const Duration(milliseconds: 60));
      }
      expect(
        find.text(Strings.get('ar', 'qibla_interference')),
        findsOneWidget,
      );
      for (var i = 0; i < 30; i++) {
        field.add(47);
        await t.pump(const Duration(milliseconds: 60));
      }
      expect(find.text(Strings.get('ar', 'qibla_interference')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('mosque calibration sets an offset, and clear asks first', (
      t,
    ) async {
      final s = await open(t);
      await feed(t, 230); // الحساس غلطان ~٣٥ درجة
      expect(find.text(Strings.get('ar', 'qibla_aligned')), findsNothing);

      await t.ensureVisible(find.text(Strings.get('ar', 'qibla_manual_title')));
      await t.pumpAndSettle();
      await t.tap(find.text(Strings.get('ar', 'qibla_manual_title')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(Strings.get('ar', 'qibla_mosque_btn')));
      await t.pumpAndSettle();
      await t.tap(find.text(Strings.get('ar', 'qibla_mosque_btn')));
      await t.pumpAndSettle();
      await t.tap(find.text(Strings.get('ar', 'qibla_set')));
      await t.pumpAndSettle();
      expect(s.qiblaOffset, closeTo(-35, 1.5));
      await feed(t, 230, n: 5);
      expect(find.text(Strings.get('ar', 'qibla_aligned')), findsOneWidget);

      // المسح يحتاج تأكيد
      await t.ensureVisible(find.text(Strings.get('ar', 'qibla_offset_clear')));
      await t.pumpAndSettle();
      await t.tap(find.text(Strings.get('ar', 'qibla_offset_clear')));
      await t.pumpAndSettle();
      expect(s.qiblaOffset, isNot(0));
      await t.tap(find.text('نعم، أكيد'));
      await t.pumpAndSettle();
      expect(s.qiblaOffset, 0);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  });
}
