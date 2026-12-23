import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// حجم خط القرآن وتلوين التجويد بمكان واحد فقط: إعدادات العرض بالمصحف.
void main() {
  test('Quran font size and tajweed colours live only in the mushaf', () {
    final writers = <String, List<String>>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('settings_service.dart')) continue;
      final src = f.readAsStringSync();
      for (final w in [
        'setQuranFontSize',
        'setTajweedColors',
        'setTajweedCalm',
      ]) {
        if (src.contains('$w(') || src.contains('s.$w,')) {
          writers.putIfAbsent(w, () => []).add(f.path);
        }
      }
    }
    for (final w in [
      'setQuranFontSize',
      'setTajweedColors',
      'setTajweedCalm',
    ]) {
      expect(writers[w], [
        'lib/screens/quran/quran_reader_screen.dart',
      ], reason: '$w should be changed from one place only');
    }
  });
}
