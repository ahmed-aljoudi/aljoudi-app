import 'dart:io';

import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/widgets/app_bar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// سهم الرجوع وسهم الخروج بكل شاشة (طلب أحمد للكبار بالعمر)
void main() {
  test('every screen bar is the shared bar with the exit arrow', () {
    final raw = RegExp(r'(?<![A-Za-z_])AppBar\(');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('widgets/app_bar.dart')) continue;
      expect(
        raw.hasMatch(f.readAsStringSync()),
        isFalse,
        reason: '${f.path} uses AppBar directly; use JAppBar',
      );
    }
    for (final f in Directory('lib/screens').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final s = f.readAsStringSync();
      if (!s.contains('Scaffold(') || f.path.endsWith('shell.dart')) continue;
      expect(s.contains('JAppBar('), isTrue, reason: f.path);
    }
  });

  testWidgets('exit arrow leaves the app straight away, no question', (
    t,
  ) async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (c) async {
          calls.add(c.method);
          return null;
        });
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final st = SettingsService(await SharedPreferences.getInstance());
    await t.pumpWidget(
      AppScope(
        settings: st,
        child: const MaterialApp(
          home: Scaffold(appBar: JAppBar(title: Text('x'))),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('exit_app')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('exit_app')));
    await t.pump();
    expect(calls, contains('SystemNavigator.pop'));
    expect(find.byType(AlertDialog), findsNothing);
  });
}
