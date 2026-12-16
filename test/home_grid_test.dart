import 'dart:io';

import 'package:aljoodi/data/home_tiles.dart';
import 'package:aljoodi/widgets/common.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// مربعات الرئيسية ما تطفح حتى لو ٤ بالسطر والخط كبير (بخط تجوال الحقيقي)
void main() {
  setUpAll(() async {
    final loader = FontLoader('Tajawal');
    for (final f in ['Regular', 'Bold']) {
      final bytes = File('assets/fonts/Tajawal-$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  });

  for (final cols in [2, 3, 4]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('grid $cols cols scale $scale', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 1600));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'Tajawal'),
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: GridView.count(
                    crossAxisCount: cols,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: cols == 4 ? 0.82 : 0.95,
                    children: [
                      for (final tile in kHomeTiles.take(8))
                        BigTile(
                          icon: tile.icon,
                          label: 'القرآن الكريم والأحاديث',
                          onTap: () {},
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        expect(t.takeException(), isNull);
      });
    }
  }
}
