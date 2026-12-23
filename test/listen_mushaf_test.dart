import 'dart:io';

import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الاستماع ويا المصحف: لآخر المصحف سورة سورة، ويكمل من وين وقف
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await QuranService.load();
  });

  test('المصحف كله ينقسم سورة سورة ويكمل وحده', () {
    expect(PlayerService.firstPart(2, 114, 6, 1, 1), (2, 286, true));
    // سورة وحدة: كما هي
    expect(PlayerService.firstPart(36, 36, 83, 1, 1), (36, 83, false));
    // تكرار (للحفظ): ما ينقسم
    expect(PlayerService.firstPart(1, 3, 10, 2, 1), (3, 10, false));
    expect(PlayerService.firstPart(1, 3, 10, 1, 0), (3, 10, false));
  });

  test('وين وقف يتقرا من الإعدادات', () async {
    SharedPreferences.setMockInitialValues({
      PlayerService.lastKey:
          '{"type":"ayah","reciter":"ar.alafasy","s":18,"a":10}',
    });
    final m = await PlayerService.lastSession();
    expect(m?['type'], 'ayah');
    expect(m?['s'], 18);
    SharedPreferences.setMockInitialValues({});
    expect(await PlayerService.lastSession(), isNull);
  });

  test('بطاقة «استمع ويا المصحف» بالاستماع، و«من هنا للآخر» بالتشغيل', () {
    final listen = File(
      'lib/screens/audio/listen_screen.dart',
    ).readAsStringSync();
    expect(listen.contains('_MushafListenCard'), isTrue);
    expect(listen.contains("ValueKey('listen_resume')"), isTrue);
    final sheet = File(
      'lib/screens/tarteel/tarteel_play_sheet.dart',
    ).readAsStringSync();
    expect(sheet.contains("'rest'"), isTrue);
    expect(sheet.contains('resume: true'), isTrue);
  });
}
