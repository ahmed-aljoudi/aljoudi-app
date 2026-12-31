// أحمد ٣١ ك١: «الاهداء شيلها حاليا»: «عن التطبيق» بلا لوحة الإهداء،
// وسطر الصدقة الجارية باقي مثل ما چان.
import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/screens/about_screen.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('about has no dedication card, sadaqa line stays', (t) async {
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final s = SettingsService(await SharedPreferences.getInstance());
    await t.binding.setSurfaceSize(const Size(400, 1400));
    await t.pumpWidget(
      AppScope(
        settings: s,
        child: MaterialApp(
          theme: AppTheme.light(font: AppTheme.fontFor('ar')),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: AboutScreen(),
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const ValueKey('dedication_card')), findsNothing);
    expect(find.text(Strings.get('ar', 'about_sadaqa_line')), findsOneWidget);
  });
}
