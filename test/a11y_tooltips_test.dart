import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// قارئ الشاشة (TalkBack) يقرا اسم الزر من tooltip. زر أيقونة بلا اسم
/// يقراه «زر» بس، فكل IconButton لازم يكون إله اسم.
void main() {
  test('كل زر أيقونة إله اسم يقراه قارئ الشاشة', () {
    final start = RegExp(r'IconButton(\.filled|\.outlined|\.filledTonal)?\(');
    final missing = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final s = f.readAsStringSync();
      for (final m in start.allMatches(s)) {
        var depth = 1, j = m.end;
        while (depth > 0 && j < s.length) {
          if (s[j] == '(') depth++;
          if (s[j] == ')') depth--;
          j++;
        }
        if (!s.substring(m.end, j).contains('tooltip:')) {
          final line = '\n'.allMatches(s.substring(0, m.start)).length + 1;
          missing.add('${f.path}:$line');
        }
      }
    }
    expect(missing, isEmpty);
  });
}
