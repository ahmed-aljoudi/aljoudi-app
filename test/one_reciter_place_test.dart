import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('قارئ الآيات بمكان واحد: تحت «اسمع الآية» مو بالإعدادات', () {
    final settings = File(
      'lib/screens/settings_screen.dart',
    ).readAsStringSync();
    expect(settings.contains('pickAyahReciter'), isFalse);
    final sheet = File('lib/screens/quran/verse_sheet.dart').readAsStringSync();
    expect(sheet.contains('verse_reciter_line'), isTrue);
  });
}
