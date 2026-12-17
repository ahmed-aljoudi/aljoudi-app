import 'dart:io';

import 'package:aljoodi/screens/settings/appearance_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/user_background.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "اختر خلفية من صورك": الصورة تنحفظ على الموبايل وتنشال بسهولة
void main() {
  test('تختار صورتك فتصير الخلفية، وتشيلها فترجع بدون', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(UserBackground.file(s), isNull);

    final dir = await Directory.systemTemp.createTemp('bg');
    final f = File('${dir.path}/home_bg_1.jpg')..writeAsBytesSync([1, 2, 3]);
    await s.setUserBg(f.path);
    expect(s.homeScene, UserBackground.sceneId);
    expect(UserBackground.file(s)?.path, f.path);

    // ترجع تختار مشهد ثاني: صورتك تبقى محفوظة
    await s.setHomeScene('none');
    expect(UserBackground.file(s), isNotNull);
    await s.setHomeScene(UserBackground.sceneId);

    await UserBackground.remove(s);
    expect(s.homeScene, 'none');
    expect(s.userBgPath, '');
    expect(f.existsSync(), isFalse);
    await dir.delete(recursive: true);
  });

  testWidgets('زر "اختر خلفية من صورك" موجود بين الخلفيات', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: SingleChildScrollView(child: SceneChooser())),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('my_photo_tile')), findsOneWidget);
    expect(find.text('اختر خلفية من صورك'), findsOneWidget);
    expect(find.byKey(const Key('my_photo_remove')), findsNothing);
  });
}
