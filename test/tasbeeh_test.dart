import 'package:aljoodi/screens/tasbeeh_screen.dart';
import 'package:aljoodi/services/feel_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<String> log;
  setUp(() => FeelService.debugLog = log = []);
  tearDown(() => FeelService.debugLog = null);

  Future<SettingsService> open(
    WidgetTester t, {
    Map<String, Object> prefs = const {},
    Widget? home,
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'onboardingDone': true,
      ...prefs,
    });
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(420, 2000));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: home ?? const TasbeehScreen(),
          ),
        ),
      ),
    );
    return s;
  }

  testWidgets('اهتزاز خفيف ويا كل عدّة ونبضة عند الهدف', (t) async {
    final s = await open(t);
    final circle = find.byKey(const ValueKey('tasbeeh_circle'));
    for (var i = 0; i < 33; i++) {
      await t.tap(circle);
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(s.tasbeehCount('subhan'), 33);
    expect(log.where((e) => e == 'light').length, 32);
    expect(log.last, 'pulse');
    expect(log.contains('click'), isFalse);
    await t.pumpAndSettle();
  });

  testWidgets('بدون اهتزاز ويا صوت الحبّة وهدف ١٠٠', (t) async {
    final s = await open(
      t,
      prefs: {'tasbeehHaptic': 'off', 'tasbeehClick': true},
    );
    await t.tap(find.text('١٠٠'));
    await t.pump();
    expect(s.tasbeehTarget, 100);
    await t.tap(find.byKey(const ValueKey('tasbeeh_circle')));
    await t.pumpAndSettle();
    expect(log, ['click']);
    expect(find.text('١ من ١٠٠'), findsOneWidget);
  });

  testWidgets('سحب الحبّات يعدّ', (t) async {
    final s = await open(t);
    await t.drag(find.byType(BeadString), const Offset(-60, 0));
    await t.pumpAndSettle();
    expect(s.tasbeehCount('subhan'), 1);
  });

  testWidgets('وضع العدّ بدون نظر: الضغط وأزرار الصوت', (t) async {
    final s = await open(
      t,
      prefs: {'tasbeehVolumeKeys': true},
      home: TasbeehBlindScreen(phrase: kTasbeeh[3]),
    );
    await t.pump();
    await t.tapAt(const Offset(200, 900));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.audioVolumeUp);
    await t.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown);
    await t.pump();
    expect(s.tasbeehCount('istighfar'), 3);
    await s.setTasbeehFeel(volumeKeys: false);
    await t.sendKeyEvent(LogicalKeyboardKey.audioVolumeUp);
    await t.pump();
    expect(s.tasbeehCount('istighfar'), 3);
  });
}
