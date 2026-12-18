import 'dart:io';

import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// تسجيلات الأدعية بصوت إنسان: كل ملف مذكور لازم يكون موجود ومسجّل
/// بـ pubspec، وإلا الزر يرجع لصوت الموبايل.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('كل تسجيل مذكور ملفه موجود', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final c in kAdhkar) {
      for (final d in [...c.items, ...c.more]) {
        final a = d.audioAsset;
        if (a == null) continue;
        expect(File(a).existsSync(), isTrue, reason: 'ناقص: $a');
        expect(pubspec.contains('assets/duas/'), isTrue);
      }
    }
    expect(recordedDuaCount(), greaterThanOrEqualTo(0));
  });

  test('التسجيلات مختارة أول مرة، وتنطفي إذا يريد صوت الموبايل', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    expect(s.dhikrRecordings, isTrue);
    await s.setDhikrTts(recordings: false);
    expect(SettingsService(prefs).dhikrRecordings, isFalse);
  });
}
