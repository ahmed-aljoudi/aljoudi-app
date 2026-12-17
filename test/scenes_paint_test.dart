import 'package:aljoodi/theme/scenes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('الخلفيات الجديدة موجودة وأسماؤها ما تتكرر', () {
    for (final id in const [
      'mosque_sunset',
      'mosque_night',
      'mosque_green_dawn',
      'interior_red',
      'interior_teal',
      'meadow_rug',
      'portal_white_gold',
    ]) {
      expect(sceneById(id), isNotNull, reason: id);
    }
    final ids = kScenes.map((s) => s.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  testWidgets('كل خلفية تنرسم بدون خطأ بحجم صغير وكبير', (tester) async {
    for (final sc in kScenes) {
      for (final size in const [Size(90, 126), Size(400, 700)]) {
        await tester.pumpWidget(
          Center(
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: SceneView(sc),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: sc.id);
      }
    }
  });
}
