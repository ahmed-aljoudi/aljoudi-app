import 'package:aljoodi/l10n/strings.dart';
import 'package:aljoodi/services/settings_service.dart';
import 'package:aljoodi/theme/scenes.dart';
import 'package:aljoodi/widgets/jood_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// رسوم «الجودي» لجود (أحمد ٣٠ ك١): كلها اختيارية والأساس ما يتغيّر.
void main() {
  test('شكل ركن الأطفال: الأساس «كما هو»، والقيمة الغلط ترجع للأساس', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsService(await SharedPreferences.getInstance());
    expect(s.kidsLook, 'icons');
    await s.setKidsLook('night');
    expect(s.kidsLook, 'night');
    SharedPreferences.setMockInitialValues({'kidsLook': 'xyz'});
    final s2 = SettingsService(await SharedPreferences.getInstance());
    expect(s2.kidsLook, 'icons');
    expect(s2.homeScene, 'none');
  });

  test('الخلفيات الست الجديدة موجودة بنفس قائمة الخلفيات', () {
    for (final id in const [
      'judi_sunrise',
      'judi_dusk',
      'lanterns_rose',
      'lanterns_night',
      'pattern_amber',
      'pattern_rose',
    ]) {
      expect(sceneById(id), isNotNull, reason: id);
    }
  });

  test('كل لغة بيها نصوص الخيارات الجديدة والإهداء', () {
    for (final l in kLanguages) {
      for (final k in const [
        'kids_look_title',
        'kids_look_icons',
        'kids_look_day',
        'kids_look_night',
        'about_dedication',
      ]) {
        final t = Strings.get(l.code, k);
        expect(t, isNot(k), reason: '${l.code}:$k');
        if (l.code != 'ar' &&
            l.code != 'ckb' &&
            l.code != 'fa' &&
            l.code != 'ur' &&
            l.code != 'ps') {
          expect(t, isNot(Strings.get('ar', k)), reason: '${l.code}:$k');
        }
      }
    }
    expect(Strings.get('ar', 'about_dedication'), 'إهداء إلى جود');
  });

  testWidgets('كل رسمة لركن الأطفال تنرسم نهار وليل بدون خطأ', (t) async {
    for (final id in const [
      'wudu',
      'prayer',
      'surahs',
      'pillars',
      'duas',
      'prophets',
      'stars',
    ]) {
      for (final night in const [false, true]) {
        for (final size in const [40.0, 120.0]) {
          await t.pumpWidget(
            Center(
              child: KidArt(
                id: id,
                color: const Color(0xFF5DADE2),
                night: night,
                size: size,
              ),
            ),
          );
          expect(t.takeException(), isNull, reason: '$id $night');
        }
      }
    }
    for (final night in const [false, true]) {
      for (final rtl in const [false, true]) {
        await t.pumpWidget(
          SizedBox(
            width: 330,
            height: 150,
            child: CustomPaint(
              painter: KidBannerArtPainter(night: night, rtl: rtl),
            ),
          ),
        );
        expect(t.takeException(), isNull);
      }
    }
  });
}
