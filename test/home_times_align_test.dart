import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/home_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// أحمد ١ ك٢ ٢٠٢٧ («الفجر بقياس يختلف»): وقت الفجر «ص» أعرض من «م»، فكان
/// جرسه يطلع بمكان غير. لازم كل الأجراس بعمود واحد، وكل الأوقات تخلص بنفس
/// الخط، بكل اللغات وعلى أصغر تلفون وبالخط الكبير.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tzdata.initializeTimeZones();
    await QuranService.load();
  });

  bool keyStarts(Widget w, String p) =>
      w.key is ValueKey<String> &&
      (w.key as ValueKey<String>).value.startsWith(p);

  for (final (w, scale) in [(320.0, 1.0), (360.0, 1.3), (387.0, 1.0)]) {
    for (final lang in kLanguages.map((l) => l.code)) {
      testWidgets('${w.toInt()}x$scale $lang', (t) async {
        SharedPreferences.setMockInitialValues({
          'language': lang,
          'onboardingDone': true,
          'homeAllShown1173': true,
        });
        final s = SettingsService(await SharedPreferences.getInstance());
        await t.binding.setSurfaceSize(Size(w, 2400));
        addTearDown(() => t.binding.setSurfaceSize(null));
        final rtl = Strings.isRtl(lang);
        await t.pumpWidget(
          AppScope(
            settings: s,
            child: MaterialApp(
              theme: AppTheme.light(font: AppTheme.fontFor(lang)),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Directionality(
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                child: HomeScreen(onOpenTab: (_) {}),
              ),
            ),
          ),
        );
        await t.pump(const Duration(milliseconds: 200));
        final bells = find.byWidgetPredicate((x) => keyStarts(x, 'bell_'));
        final times = find.byWidgetPredicate(
          (x) => keyStarts(x, 'prayer_time_'),
        );
        expect(bells, findsNWidgets(5));
        expect(times, findsNWidgets(6), reason: 'مع الشروق');
        final bx = {
          for (final e in bells.evaluate())
            t.getCenter(find.byWidget(e.widget)).dx.toStringAsFixed(1),
        };
        expect(bx.length, 1, reason: 'الأجراس بعمود واحد: $bx');
        // طرف الوقت اللي يم الجرس لازم نفسه بكل الصفوف
        final ends = {
          for (final e in times.evaluate())
            () {
              final txt = find.descendant(
                of: find.byWidget(e.widget),
                matching: find.byType(Text),
              );
              return (rtl ? t.getTopLeft(txt).dx : t.getTopRight(txt).dx)
                  .toStringAsFixed(0);
            }(),
        };
        expect(ends.length, 1, reason: 'الأوقات تخلص بنفس الخط: $ends');
        // أيقونات الصلوات بعمود واحد، والأسماء تبدي من نفس الخط
        final icons = find.byWidgetPredicate(
          (x) => keyStarts(x, 'prayer_icon_'),
        );
        expect(icons, findsNWidgets(6));
        final ix = {
          for (final e in icons.evaluate())
            t.getCenter(find.byWidget(e.widget)).dx.toStringAsFixed(1),
        };
        expect(ix.length, 1, reason: 'الأيقونات بعمود واحد: $ix');
        final names = {
          for (final e in icons.evaluate())
            () {
              final box = find.byWidget(e.widget);
              return (rtl ? t.getTopLeft(box).dx : t.getTopRight(box).dx)
                  .toStringAsFixed(1);
            }(),
        };
        expect(names.length, 1, reason: 'خانة الأيقونة نفس العرض: $names');
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
