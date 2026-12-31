import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// أحمد ٣١ ك١: زر «تعديل» يترجم صح بكل لغات التطبيق
void main() {
  test('home_edit in every language, short', () {
    final files = Directory('lib/l10n')
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'strings_[a-z]+\.dart$').hasMatch(f.path))
        .where((f) => !f.path.contains('core'))
        .toList();
    expect(files.length, 27);
    for (final f in files) {
      final m = RegExp(
        r'"home_edit": "([^"]+)"',
      ).firstMatch(f.readAsStringSync());
      expect(m, isNotNull, reason: f.path);
      expect(m!.group(1)!.length, lessThanOrEqualTo(16), reason: f.path);
    }
  });
}
