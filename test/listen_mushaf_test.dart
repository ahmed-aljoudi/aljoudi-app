import 'dart:io';

import 'package:aljoodi/services/player_service.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/widgets/surah_search_picker.dart';
import 'package:material_ui/material_ui.dart';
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
    expect(listen.contains('MushafListenCard'), isTrue);
    expect(listen.contains("ValueKey('listen_resume')"), isTrue);
    final sheet = File(
      'lib/screens/tarteel/tarteel_play_sheet.dart',
    ).readAsStringSync();
    expect(sheet.contains("'rest'"), isTrue);
    expect(sheet.contains('resume: true'), isTrue);
  });

  testWidgets(
    'اختيار السورة بالبحث: «الكهف» تطلع وحدها وبعدين ويا المصحف أو صوت بس',
    (t) async {
      SharedPreferences.setMockInitialValues({'language': 'ar'});
      final st = SettingsService(await SharedPreferences.getInstance());
      int? picked;
      await t.pumpWidget(
        AppScope(
          settings: st,
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Builder(
                builder: (c) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () async =>
                          picked = await showSurahSearchPicker(c),
                      child: const Text('go'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('surah_search_field')),
        'الكهف',
      );
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('surah_pick_18')), findsOneWidget);
      expect(find.byKey(const ValueKey('surah_pick_1')), findsNothing);
      await t.enterText(find.byKey(const ValueKey('surah_search_field')), '١٨');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('surah_pick_18')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('surah_pick_18')));
      await t.pumpAndSettle();
      expect(picked, 18);
      final listen = File(
        'lib/screens/audio/listen_screen.dart',
      ).readAsStringSync();
      expect(listen.contains("ValueKey('listen_pick_surah')"), isTrue);
      // الأقسام صارت مربعات (١.١٤.٤)، مفتاح كل واحد listen_mode_<القسم>
      expect(listen.contains(r"ValueKey('listen_mode_$v')"), isTrue);
      expect(
        listen.contains("'mushaf',\n      Icons.menu_book_rounded"),
        isTrue,
      );
      expect(
        listen.contains("'audio',\n      Icons.headphones_rounded"),
        isTrue,
      );
      expect(listen.contains("ValueKey('listen_from_start')"), isTrue);
    },
  );

  test('شريط التشغيل بكل شاشة فيها شريط فوق (الإيقاف بنفس الشاشة)', () {
    final roots = [
      'home_screen.dart',
      'surah_list_screen.dart',
      'adhkar_menu_screen.dart',
      'qibla_screen.dart',
      'shell.dart',
      'quran_reader_screen.dart',
      'listen_screen.dart',
    ];
    for (final f in Directory('lib/screens').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (roots.any(f.path.endsWith)) continue;
      final s = f.readAsStringSync();
      if (!s.contains('JAppBar(')) continue;
      expect(
        s.contains('PlayerBar()') || s.contains('bottomNavigationBar'),
        isTrue,
        reason: f.path,
      );
    }
  });
}
