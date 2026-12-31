// ignore_for_file: invalid_use_of_visible_for_testing_member
// فحص الجودي كله بعمليات حقيقية (أحمد ٣١ ك١: «افحص ودقق عل كل فقره»):
// يفتح التطبيق الحقيقي، يدخل كل قسم من الرئيسية، ويضغط كل زر بالشاشة
// (مستوى واحد)، بالعربي والإنكليزي وبحجم تلفون صغير وعادي، ويسجّل كل غلط
// (تجاوز بالتصميم، استثناء، شاشة ما تنفتح) بملف.
//   flutter test tool/audit/crawl_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/app.dart';
import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/services/tajweed.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/services/system_service.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File(f).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir;
  @override
  Future<String?> getTemporaryPath() async => dir;
}

final _findings = <Map<String, Object?>>[];
final _visited = <Map<String, Object?>>[];

bool _tappable(Widget w) =>
    (w is InkWell && (w.onTap != null || w.onLongPress != null)) ||
    (w is IconButton && w.onPressed != null) ||
    (w is ButtonStyleButton && w.onPressed != null) ||
    (w is FloatingActionButton && w.onPressed != null) ||
    (w is Switch && w.onChanged != null) ||
    (w is Checkbox && w.onChanged != null) ||
    (w is Chip) ||
    (w is ChoiceChip && w.onSelected != null) ||
    (w is FilterChip && w.onSelected != null) ||
    (w is PopupMenuButton);

String _label(Element e) {
  String? text;
  void visit(Element c) {
    if (text != null) return;
    final w = c.widget;
    if (w is Text && (w.data?.trim().isNotEmpty ?? false)) text = w.data;
    if (w is RichText) {
      final t = w.text.toPlainText().trim();
      if (t.isNotEmpty) text = t;
    }
    if (w is Icon && text == null && w.icon != null) {
      text = 'icon:${w.icon!.codePoint.toRadixString(16)}';
    }
    c.visitChildren(visit);
  }

  final k = e.widget.key;
  if (k is ValueKey) return 'key:${k.value}';
  e.visitChildren(visit);
  if (e.widget is IconButton) {
    final t = (e.widget as IconButton).tooltip;
    if (t != null) return 'tip:$t';
  }
  return (text ?? e.widget.runtimeType.toString()).replaceAll('\n', ' ');
}

String _short(FlutterErrorDetails d) {
  final s = d.toString();
  final first = d.exceptionAsString().split('\n').first;
  final where = RegExp(
    r'file:///[^\s:]+/lib/([^\s]+\.dart):(\d+)',
  ).firstMatch(s);
  return where == null
      ? first
      : '$first  @ ${where.group(1)}:${where.group(2)}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    tzdata.initializeTimeZones();
    await initializeDateFormatting('ar');
    HijriCalendar.setLocal('ar');
    await QuranService.load();
    // نص ملوّن لمثال القلقلة (سورة الفلق آية ١) حتى المعاينة تشتغل بدون نت
    QuranTextApi.seed(Tajweed.edition, 2, [
      for (var a = 1; a <= 286; a++)
        a >= 40 && a <= 43
            ? QuranService.verse(2, a).replaceAll('\u0670', '[n[\u0670]')
            : QuranService.verse(2, a),
    ]);
    QuranTextApi.seed(Tajweed.edition, 113, [
      'قُلْ أَعُوذُ بِرَبِّ [h[ٱ]لْفَلَ[q[قِ]',
    ]);
    await _loadFont('Tajawal', [
      'assets/fonts/Tajawal-Regular.ttf',
      'assets/fonts/Tajawal-Medium.ttf',
      'assets/fonts/Tajawal-Bold.ttf',
    ]);
    await _loadFont('Amiri', [
      'assets/fonts/Amiri-Regular.ttf',
      'assets/fonts/Amiri-Bold.ttf',
    ]);
    await _loadFont('AmiriQuran', ['assets/fonts/AmiriQuran-Regular.ttf']);
    await _loadFont('ScheherazadeNew', [
      'assets/fonts/ScheherazadeNew-Regular.ttf',
    ]);
    await _loadFont('NotoNaskhArabic', [
      'assets/fonts/NotoNaskhArabic-Regular.ttf',
    ]);
    await _loadFont('Lateef', ['assets/fonts/Lateef-Regular.ttf']);
    await _loadFont('UthmanicHafs', ['assets/fonts/UthmanicHafs.ttf']);
    await _loadFont('Harmattan', ['assets/fonts/Harmattan-Regular.ttf']);
    await _loadFont('NotoKufiArabic', ['assets/fonts/NotoKufiArabic.ttf']);
    await _loadFont('NotoSansArabic', ['assets/fonts/NotoSansArabic.ttf']);
    await QuranService.loadHafs();
    final flutterRoot =
        Platform.environment['FLUTTER_ROOT'] ?? '/opt/sdk/flutter';
    await _loadFont('MaterialIcons', [
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
  });

  tearDownAll(() {
    final dir = Directory('tool/audit/out')..createSync(recursive: true);
    final tag = Platform.environment['AUDIT_TAG'] ?? 'run';
    File(
      '${dir.path}/findings_$tag.json',
    ).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(_findings));
    File(
      '${dir.path}/visited_$tag.json',
    ).writeAsStringSync(const JsonEncoder.withIndent(' ').convert(_visited));
  });

  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('audit');
    PathProviderPlatform.instance = _Paths(tmp.path);
    SystemService.debugAndroid = true;
  });
  tearDown(() => SystemService.debugAndroid = null);

  final langs = (Platform.environment['AUDIT_LANGS'] ?? 'ar,en').split(',');
  final sizes = {'small': const Size(320, 640), 'normal': const Size(360, 760)};
  final only = Platform.environment['AUDIT_ONLY']?.split(',');
  final starts = <String>[
    for (final t in kHomeTiles) t.id,
    'settings',
  ].where((id) => only == null || only.contains(id)).toList();

  for (final lang in langs) {
    for (final sz in sizes.entries) {
      for (final start in starts) {
        testWidgets('audit $lang ${sz.key} $start', (t) async {
          final ctx = '$lang/${sz.key}/$start';
          void add(String step, String err) {
            _findings.add({'ctx': ctx, 'step': step, 'error': err});
          }

          final old = FlutterError.onError;
          var step = 'open';
          FlutterError.onError = (d) {
            add(step, _short(d));
            old?.call(d);
          };
          // نص مقصوص (…) بالشاشة: يتسجّل مرة وحدة لكل نص
          final cutSeen = <String>{};
          void cuts() {
            for (final e in find.byType(RichText).evaluate()) {
              final rp = e.renderObject;
              if (rp is! RenderParagraph || !rp.hasSize) continue;
              if (!rp.didExceedMaxLines) continue;
              final txt = rp.text.toPlainText();
              if (txt.trim().isEmpty || !cutSeen.add(txt)) continue;
              add(
                step,
                'text cut: ${txt.length > 60 ? txt.substring(0, 60) : txt}',
              );
            }
          }

          try {
            t.view.physicalSize = sz.value * 3;
            t.view.devicePixelRatio = 3;
            SharedPreferences.setMockInitialValues({
              'onboardingDone': true,
              'language': lang,
              'colorTheme': 'teal',
              'lastQuranPage': 293,
              'homeMain': [for (final x in kHomeTiles) x.id],
            });
            final s = SettingsService(await SharedPreferences.getInstance());
            await t.runAsync(() async {
              await t.pumpWidget(AljoodiApp(settings: s));
              await Future<void>.delayed(const Duration(milliseconds: 200));
            });
            await t.pump(const Duration(milliseconds: 400));
            final key = start == 'settings'
                ? const ValueKey('home_settings')
                : ValueKey('home_tile_$start');
            final f = find.byKey(key);
            if (f.evaluate().isEmpty) {
              // القائمة تبني اللي بالشاشة بس: ننزل لحد ما يبين
              for (var i = 0; i < 25 && f.evaluate().isEmpty; i++) {
                await t.drag(
                  find.byType(Scrollable).first,
                  const Offset(0, -250),
                  warnIfMissed: false,
                );
                await t.pump(const Duration(milliseconds: 200));
              }
            }
            if (f.evaluate().isEmpty) {
              final texts = find
                  .byType(Text)
                  .evaluate()
                  .map((e) => (e.widget as Text).data ?? '')
                  .where((x) => x.isNotEmpty)
                  .take(25)
                  .join(' | ');
              add('open', 'start button not found; screen: $texts');
              return;
            }
            await t.ensureVisible(f);
            await t.pump();
            await t.tap(f, warnIfMissed: false);
            await t.pump();
            await t.pump(const Duration(milliseconds: 800));
            await t.pump(const Duration(milliseconds: 800));
            t.takeException();
            cuts();

            NavigatorState nav() =>
                t.state<NavigatorState>(find.byType(Navigator).first);
            Route<dynamic>? top() {
              Route<dynamic>? r;
              nav().popUntil((x) {
                r = x;
                return true;
              });
              return r;
            }

            final base = top();
            List<Element> taps() => find
                .byElementPredicate((e) {
                  if (!_tappable(e.widget)) return false;
                  final r = ModalRoute.of(e);
                  if (r != base) return false;
                  // شريط التبويبات تحت ما نضغطه (يغيّر القسم كله)
                  var inNav = false;
                  e.visitAncestorElements((a) {
                    if (a.widget is NavigationBar) {
                      inNav = true;
                      return false;
                    }
                    return true;
                  });
                  return !inNav;
                })
                .evaluate()
                .toList();

            final first = taps();
            _visited.add({
              'ctx': ctx,
              'buttons': first.length,
              'labels': [for (final e in first.take(40)) _label(e)],
            });
            final n = first.length.clamp(0, 40);
            for (var i = 0; i < n; i++) {
              // رجوع للشاشة نفسها قبل كل ضغطة
              nav().popUntil((r) => r == base || r.isFirst);
              await t.pump(const Duration(milliseconds: 400));
              final list = taps();
              if (i >= list.length) break;
              final e = list[i];
              step = 'tap ${_label(e)}';
              try {
                await t.ensureVisible(find.byElementPredicate((x) => x == e));
                await t.pump();
                final box = e.renderObject as RenderBox?;
                if (box == null || !box.hasSize || !box.attached) continue;
                final c = box.localToGlobal(box.size.center(Offset.zero));
                await t.tapAt(c);
                await t.pump();
                await t.pump(const Duration(milliseconds: 700));
                await t.pump(const Duration(milliseconds: 700));
                t.takeException();
                cuts();
              } catch (err) {
                add(step, 'crawl: ${err.toString().split('\n').first}');
              }
            }
            nav().popUntil((r) => r.isFirst);
            await t.pump(const Duration(milliseconds: 400));
          } finally {
            t.takeException();
            FlutterError.onError = old;
            t.view.reset();
            await t.pumpWidget(const SizedBox());
            await t.pump(const Duration(seconds: 2));
          }
        });
      }
    }
  }
}
