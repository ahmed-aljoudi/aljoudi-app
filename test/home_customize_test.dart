import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('order keeps chosen tiles first and appends the rest', () {
    final t = orderedHomeTiles(['qibla', 'nope', 'hadith']);
    expect(t.first.id, 'qibla');
    expect(t[1].id, 'hadith');
    expect(t.length, kHomeTiles.length);
    expect(t.map((e) => e.id).toSet().length, kHomeTiles.length);
  });

  test('home choices are saved and reset', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = SettingsService(prefs);
    await s.toggleHomeHidden('car');
    await s.toggleHomeHidden('card_dua');
    await s.setHomeCols(9);
    await s.setHomeOrder(['qibla']);
    final s2 = SettingsService(prefs);
    expect(s2.homeHidden, {'car', 'card_dua'});
    expect(s2.homeCols, 4);
    expect(s2.homeOrder, ['qibla']);
    await s2.toggleHomeHidden('car');
    expect(s2.homeHidden, {'card_dua'});
    await s2.resetHome();
    final s3 = SettingsService(prefs);
    expect(s3.homeHidden, isEmpty);
    expect(s3.homeCols, 3);
    expect(s3.homeOrder, isEmpty);
  });
}
