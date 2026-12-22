import 'dart:math';

import 'package:aljoodi/services/tajweed_check/lev.dart';
import 'package:flutter_test/flutter_test.dart';

int dp(String a, String b) {
  var prev = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1),
      ].reduce(min);
    }
    prev = cur;
  }
  return prev[b.length];
}

void main() {
  test('levDistance matches the plain table on short and long strings', () {
    final r = Random(5);
    for (var t = 0; t < 3000; t++) {
      final al = t.isEven ? 'abcd' : 'abcdefghijklmnop';
      String rnd(int n) => String.fromCharCodes(
        List.generate(n, (_) => al.codeUnitAt(r.nextInt(al.length))),
      );
      final a = rnd(r.nextInt(t % 3 == 0 ? 200 : 40));
      var b = rnd(r.nextInt(t % 3 == 0 ? 200 : 40));
      if (t % 4 == 1) {
        final l = a.split('');
        for (var k = 0; k < 4 && l.isNotEmpty; k++) {
          l[r.nextInt(l.length)] = al[r.nextInt(al.length)];
        }
        b = l.join();
      }
      expect(levDistance(a, b), dp(a, b), reason: '$a | $b');
    }
  });

  test('opcodes cover both strings and cost the distance', () {
    final r = Random(9);
    for (var t = 0; t < 500; t++) {
      String rnd(int n) =>
          String.fromCharCodes(List.generate(n, (_) => 97 + r.nextInt(5)));
      final a = rnd(r.nextInt(30)), b = rnd(r.nextInt(30));
      final ops = levOpcodes(a, b);
      var i = 0, j = 0, cost = 0;
      for (final o in ops) {
        expect(o.i1, i);
        expect(o.j1, j);
        i = o.i2;
        j = o.j2;
        if (o.tag == 'equal') {
          expect(a.substring(o.i1, o.i2), b.substring(o.j1, o.j2));
        }
        if (o.tag != 'equal') cost += max(o.i2 - o.i1, o.j2 - o.j1);
      }
      expect(i, a.length);
      expect(j, b.length);
      expect(cost, dp(a, b));
    }
  });
}
