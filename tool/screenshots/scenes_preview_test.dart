// معاينة كل مشاهد الخلفية بصورة وحدة: flutter test tool/screenshots/scenes_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aljoodi/theme/scenes.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('scenes preview', (t) async {
    final key = GlobalKey();
    await t.binding.setSurfaceSize(const Size(1400, 1200));
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: Container(
            color: Colors.white,
            child: Wrap(
              children: [
                for (final s in kScenes)
                  SizedBox(
                    width: 200,
                    height: 300,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: SceneView(s),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.runAsync(() async {
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 1.5);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        Platform.environment['OUT'] ?? '/tmp/prev/scenes.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
