// أحمد ٣١ ك١: «اضبطة انته كرئيسية ولي يريد يغير يغير»: «عاجي هادئ» هو
// لون صفحة المصحف الأصلي، واللي اختار لون قبل يبقى على اختياره.
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('new users get the ivory page', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(kMushafColors[kDefaultMushafColor].nameKey, 'mushaf_color_ivory');
    expect(s.mushafColor, kDefaultMushafColor);
    expect(s.mushafPalette.nameKey, 'mushaf_color_ivory');
  });

  test('a saved choice stays, white included', () async {
    SharedPreferences.setMockInitialValues({'mushafColor': 0});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.mushafPalette.nameKey, 'mushaf_color_white');
    SharedPreferences.setMockInitialValues({'mushafColor': 1});
    final s2 = SettingsService(await SharedPreferences.getInstance());
    expect(s2.mushafPalette.nameKey, 'mushaf_color_cream');
  });
}
