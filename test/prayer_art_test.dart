import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/widgets/prayer_scene_art.dart';
import 'package:aljoodi/widgets/scene_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every after-prayer id has its own time, Isha is night', () {
    expect(prayerTimeFor('after_fajr'), PrayerTime.fajr);
    expect(prayerTimeFor('after_dhuhr'), PrayerTime.dhuhr);
    expect(prayerTimeFor('after_asr'), PrayerTime.asr);
    expect(prayerTimeFor('after_maghrib'), PrayerTime.maghrib);
    expect(prayerTimeFor('after_isha'), PrayerTime.isha);
    expect(prayerTimeFor('morning'), isNull);
    expect(sceneFor('after_isha'), Scene.night);
  });

  testWidgets('prayer-time pictures by default, previous ones on choice', (t) async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.prayerArt, 'times');
    Widget app() => AppScope(
      settings: s,
      child: const MaterialApp(home: SizedBox(width: 72, height: 56, child: AdhkarArt('after_isha'))),
    );
    await t.pumpWidget(app());
    expect(find.byType(PrayerSceneArt), findsOneWidget);
    await s.setPrayerArt('classic');
    await t.pump();
    expect(find.byType(PrayerSceneArt), findsNothing);
    expect(find.byType(SceneArt), findsOneWidget);
    // أقسام غير بعد الصلاة تبقى على رسمها
    await s.setPrayerArt('times');
    await t.pumpWidget(AppScope(settings: s, child: const MaterialApp(home: AdhkarArt('morning'))));
    expect(find.byType(SceneArt), findsOneWidget);
  });
}
