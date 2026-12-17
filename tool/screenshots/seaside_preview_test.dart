// معاينة خلفية «جامع أبيض على البحر» وحدها بحجم شاشة موبايل:
//   OUT=/tmp/seaside.png flutter test tool/screenshots/seaside_preview_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aljoodi/theme/scenes.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('seaside preview', (t) async {
    final key = GlobalKey();
    await t.binding.setSurfaceSize(const Size(412, 900));
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: 412,
            height: 900,
            child: SceneView(sceneById('seaside_white_gold')!),
          ),
        ),
      ),
    );
    await t.runAsync(() async {
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 2.5);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      File(
        Platform.environment['OUT'] ?? '/tmp/prev/seaside.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
