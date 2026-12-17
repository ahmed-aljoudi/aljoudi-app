import 'package:aljoodi/l10n/strings_ar.dart';
import 'package:aljoodi/l10n/strings_ckb.dart';
import 'package:aljoodi/l10n/strings_en.dart';
import 'package:aljoodi/l10n/strings_tr.dart';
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

  testWidgets('تسبيحة من عندك: نص وعدد، تعدّ لهدفها، وتنحذف بتأكيد', (t) async {
    final s = await open(t);
    await t.tap(find.byKey(const Key('tasbeeh_add')));
    await t.pumpAndSettle();
    // بدون نص: تطلع ملاحظة وما تنحفظ
    await t.tap(find.byKey(const Key('custom_save')));
    await t.pump();
    expect(find.byKey(const Key('custom_error')), findsOneWidget);
    await t.enterText(find.byKey(const Key('custom_text')), 'يا حي يا قيوم');
    await t.enterText(find.byKey(const Key('custom_target')), '٧');
    await t.tap(find.byKey(const Key('custom_save')));
    await t.pumpAndSettle();
    expect(s.tasbeehCustom.single.text, 'يا حي يا قيوم');
    expect(s.tasbeehCustom.single.target, 7);
    final key = s.tasbeehCustom.single.key;
    expect(find.byKey(const Key('tasbeeh_phrase')), findsOneWidget);
    expect(find.text('يا حي يا قيوم'), findsWidgets);
    for (var i = 0; i < 7; i++) {
      await t.tap(find.byKey(const ValueKey('tasbeeh_circle')));
      await t.pump(const Duration(milliseconds: 30));
    }
    expect(s.tasbeehCount(key), 7);
    expect(log.last, 'pulse');
    // الهدف العام ما تغيّر
    expect(s.tasbeehTarget, 33);
    // ينحفظ ويرجع بعد فتح التطبيق
    final again = SettingsService(await SharedPreferences.getInstance());
    expect(again.tasbeehCustom.single.target, 7);
    // الحذف: ضغطة ثم تأكيد
    await t.tap(find.byKey(const Key('tasbeeh_delete')));
    await t.pumpAndSettle();
    expect(s.tasbeehCustom, hasLength(1));
    await t.tap(find.text('نعم، احذفها'));
    await t.pumpAndSettle();
    expect(s.tasbeehCustom, isEmpty);
    expect(s.tasbeehCount(key), 0);
    expect(find.text('سُبْحَانَ اللَّهِ'), findsWidgets);
  });

  testWidgets('تسبيحات أكثر: نختار وحدة ويطلع مصدرها وعددها الوارد', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('tasbeeh_more')));
    await t.pumpAndSettle();
    final tile = find.byKey(const Key('tmore_subhan_bihamdihi'));
    await t.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tchip_subhan_bihamdihi')), findsOneWidget);
    expect(find.textContaining('البخاري (٦٤٠٥)'), findsOneWidget);
    // العدد الوارد (١٠٠) بين الأهداف
    expect(find.text('١٠٠'), findsWidgets);
  });

  test('التسبيحات الواردة: مفاتيح ما تتكرر، وكلها بمصدر', () {
    final keys = kTasbeeh.map((p) => p.key).toSet();
    expect(keys.length, kTasbeeh.length);
    expect(kTasbeeh.length, greaterThanOrEqualTo(14));
    // الخمسة الأولى ثابتة حتى العدّ القديم ما يضيع
    expect(kTasbeeh.take(5).map((p) => p.key).toList(), [
      'subhan',
      'hamd',
      'akbar',
      'istighfar',
      'salawat',
    ]);
    for (final p in kTasbeeh) {
      expect(p.source, isNotNull, reason: p.key);
      expect(p.custom, isFalse);
    }
  });

  test('الأرقام العربية بالعدد', () {
    expect(parseAnyDigits('٣٣'), 33);
    expect(parseAnyDigits('۱۰۰'), 100);
    expect(parseAnyDigits('12'), 12);
    expect(parseAnyDigits(''), isNull);
  });

  test('نصوص التسبيحة الخاصة بكل اللغات', () {
    for (final m in [kStringsAr, kStringsEn, kStringsCkb, kStringsTr]) {
      for (final k in [
        'tasbeeh_more',
        'tasbeeh_add',
        'tasbeeh_add_title',
        'tasbeeh_delete_message',
        'tasbeeh_your_target',
      ]) {
        expect(m[k], isNotNull, reason: k);
      }
    }
  });
}
