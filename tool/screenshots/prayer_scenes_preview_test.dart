// معاينة صور الصلوات المرسومة (١.١٥.٠):
//   flutter test tool/screenshots/prayer_scenes_preview_test.dart --update-goldens
import 'dart:io';

import 'package:aljoodi/widgets/prayer_scene_art.dart';
import 'package:aljoodi/widgets/scene_art.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _font() async {
  final loader = FontLoader('Tajawal');
  for (final f in ['assets/fonts/Tajawal-Bold.ttf', 'assets/fonts/Tajawal-Regular.ttf']) {
    final b = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(b.buffer)));
  }
  await loader.load();
}

const _names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
const _ids = ['after_fajr', 'after_dhuhr', 'after_asr', 'after_maghrib', 'after_isha'];

void main() {
  testWidgets('prayer scenes preview', (t) async {
    await _font();
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Tajawal'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: const Color(0xFFEEF5F4),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    const Text('الرسم الجديد (يمين) والحالي (يسار)',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    for (var i = 0; i < 5; i++)
                      Expanded(
                        child: Card(
                          color: Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                SizedBox(width: 140, child: PrayerSceneArt(PrayerTime.values[i], radius: 14)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('أذكار بعد ${_names[i]}',
                                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF2E6F6A))),
                                      const SizedBox(height: 8),
                                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                        SizedBox(width: 72, height: 56, child: PrayerSceneArt(PrayerTime.values[i])),
                                        const SizedBox(width: 8),
                                        SizedBox(width: 72, height: 56, child: SceneArt(sceneFor(_ids[i]), radius: 12)),
                                      ]),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/prayer_scenes.png'));
  });
}
