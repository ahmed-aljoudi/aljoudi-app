import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aljoodi/screens/tarteel/tajweed_check_screen.dart';
import 'package:aljoodi/services/tajweed_check/tajweed_checker.dart';
import 'package:aljoodi/services/tarteel_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

Future<void> pumpApp(WidgetTester tester, Widget home) async {
  SharedPreferences.setMockInitialValues({
    'language': 'ar',
    'onboardingDone': true,
  });
  final s = SettingsService(await SharedPreferences.getInstance());
  await tester.binding.setSurfaceSize(const Size(412, 1400));
  await tester.pumpWidget(
    AppScope(
      settings: s,
      child: MaterialApp(
        theme: AppTheme.light(font: AppTheme.fontFor('ar')),
        home: Directionality(textDirection: TextDirection.rtl, child: home),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('tj');
    TarteelModels.debugDir = dir;
  });
  tearDown(() {
    TarteelModels.debugDir = null;
    TajweedChecker.debugInfer = null;
    TajweedChecker.debugSurah = null;
    TajweedCheckScreen.debugRecord = null;
  });

  testWidgets('offers the one download while the files are missing', (t) async {
    await pumpApp(t, const TajweedCheckScreen(surah: 40, ayah: 26));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tajweed_download')), findsOneWidget);
    expect(find.byKey(const Key('tajweed_record')), findsNothing);
    expect(find.byKey(const Key('tajweed_teacher_note')), findsOneWidget);
  });

  testWidgets('marks the skipped word red and shows its remark', (t) async {
    for (final f in TajweedFiles.all) {
      File('${dir.path}/${f.file}').writeAsBytesSync(Uint8List(f.bytes));
    }
    final fx =
        jsonDecode(
              utf8.decode(
                gzip.decode(
                  File(
                    'test/tajweed_check/fixtures/tajweed_ghafir26.json.gz',
                  ).readAsBytesSync(),
                ),
              ),
            )
            as Map<String, dynamic>;
    final c = (fx['cases'] as List).cast<Map>().firstWhere(
      (c) => c['name'] == 'skipped',
    );
    final lp = [for (final v in c['lp'] as List) (v as num).toDouble()];
    TajweedChecker.debugInfer = (_, _) async => lp;
    TajweedChecker.debugSurah = (_) =>
        List.filled(26, (fx['refs'] as Map)['normal']);
    TajweedCheckScreen.debugRecord = () async =>
        Float32List((c['samples'] as int) - 12800);
    await pumpApp(t, const TajweedCheckScreen(surah: 40, ayah: 26));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tajweed_record')));
    for (
      var i = 0;
      i < 60 && find.byKey(const Key('tajweed_result')).evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tajweed_result')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('tajweed_w_3')));
    await t.tap(find.byKey(const Key('tajweed_w_3')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('tajweed_notes_sheet')), findsOneWidget);
  });
}
