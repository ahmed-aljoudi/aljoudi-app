import 'dart:io';

import 'package:aljoodi/data/adhkar_more.dart';
import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/data/places.dart';
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/adhkar/adhkar_list_screen.dart';
import 'package:aljoodi/screens/places/places_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('ما بيه أي إذن موقع بالخلفية ولا أي سياج جغرافي', () {
    final m = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(m.contains('ACCESS_BACKGROUND_LOCATION'), isFalse);
    expect(m.contains('ACCESS_FINE_LOCATION'), isFalse);
    expect(m.toLowerCase().contains('geofenc'), isFalse);
    final pub = File('pubspec.yaml').readAsStringSync().toLowerCase();
    expect(pub.contains('geofenc'), isFalse);
    expect(pub.contains('background_location'), isFalse);
  });

  test('البيت والمسجد: نفس الأدعية الصحيحة، كلها بمصدر', () {
    expect(kPlaceHome.expand((c) => c.items).toList(), kHome);
    expect(kPlaceMosque.expand((c) => c.items).toList(), kMosque);
    for (final c in [...kPlaceHome, ...kPlaceMosque]) {
      for (final d in [...c.items, ...c.more]) {
        expect(d.source, isNotEmpty, reason: c.id);
      }
    }
  });

  test('مربع واحد بالرئيسية اسمه «تذكير بالأماكن» وكلماته بكل اللغات', () {
    expect(
      kHomeTiles.where((t) => t.id == 'car').single.labelKey,
      'home_places',
    );
    for (final lang in ['ar', 'en', 'tr', 'ckb']) {
      for (final k in [
        'home_places',
        'places_title',
        'places_note',
        'places_car',
        'places_car_open',
        'places_car_sub',
        'places_home',
        'places_mosque',
      ]) {
        expect(Strings.get(lang, k), isNot(k), reason: '$lang $k');
      }
    }
  });

  testWidgets('دكّة على «دخول المسجد» تفتح الدعاء', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: PlacesScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('تذكير بالأماكن'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('place_mosque_in')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('place_mosque_in')));
    await tester.pumpAndSettle();
    expect(find.byType(AdhkarListScreen), findsOneWidget);
    expect(find.text('دخول المسجد'), findsWidgets);
  });
}
