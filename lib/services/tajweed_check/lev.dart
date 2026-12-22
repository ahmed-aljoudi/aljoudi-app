/// مسافة ليفنشتاين ومحاذاة حرفين بحرف: نفس النتيجة اللي يطلعها نموذج
/// التجويد الأصلي (مكتبة Levenshtein بالبايثون)، حتى تطلع الملاحظات نفسها.
library;

import 'dart:typed_data';

/// خطوة محاذاة: equal / replace / insert / delete، من [i1,i2) بالمتوقع
/// إلى [j1,j2) باللي انسمع.
class LevOp {
  const LevOp(this.tag, this.i1, this.i2, this.j1, this.j2);
  final String tag;
  final int i1, i2, j1, j2;

  @override
  String toString() => '($tag, $i1, $i2, $j1, $j2)';
}

int _prefix(String a, String b) {
  var p = 0;
  while (p < a.length && p < b.length && a.codeUnitAt(p) == b.codeUnitAt(p)) {
    p++;
  }
  return p;
}

int _suffix(String a, String b, int p) {
  var q = 0;
  while (q < a.length - p &&
      q < b.length - p &&
      a.codeUnitAt(a.length - 1 - q) == b.codeUnitAt(b.length - 1 - q)) {
    q++;
  }
  return q;
}

/// عدد التعديلات (إبدال، حذف، زيادة) بين نصين. خوارزمية Myers/Hyyrö بكتل
/// ٣٢ بت، فتمشي سريعة حتى على آية طويلة.
int levDistance(String s1, String s2) {
  final p = _prefix(s1, s2);
  final q = _suffix(s1, s2, p);
  final a = s1.substring(p, s1.length - q);
  final b = s2.substring(p, s2.length - q);
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  const w = 32;
  const full = 0xFFFFFFFF;
  final m = a.length;
  final blocks = (m + w - 1) ~/ w;
  final peq = <int, Uint32List>{};
  for (var i = 0; i < m; i++) {
    final c = a.codeUnitAt(i);
    (peq[c] ??= Uint32List(blocks))[i ~/ w] |= 1 << (i % w);
  }
  final empty = Uint32List(blocks);
  final vp = Uint32List(blocks)..fillRange(0, blocks, full);
  final vn = Uint32List(blocks);
  final lastBit = 1 << ((m - 1) % w);
  var score = m;
  for (var j = 0; j < b.length; j++) {
    final eqs = peq[b.codeUnitAt(j)] ?? empty;
    var hpCarry = 1; // the top row grows by one each column
    var hnCarry = 0;
    for (var k = 0; k < blocks; k++) {
      final pv = vp[k];
      final mv = vn[k];
      final x = eqs[k] | hnCarry;
      final d0 = ((((x & pv) + pv) & full) ^ pv) | x | mv;
      var hp = mv | (~(d0 | pv) & full);
      var hn = d0 & pv;
      final hpIn = hpCarry, hnIn = hnCarry;
      if (k < blocks - 1) {
        hpCarry = hp >> (w - 1);
        hnCarry = hn >> (w - 1);
      } else {
        hpCarry = hp & lastBit != 0 ? 1 : 0;
        hnCarry = hn & lastBit != 0 ? 1 : 0;
      }
      hp = ((hp << 1) | hpIn) & full;
      hn = ((hn << 1) | hnIn) & full;
      vp[k] = hn | (~(d0 | hp) & full);
      vn[k] = hp & d0;
    }
    score += hpCarry - hnCarry;
  }
  return score;
}

/// المحاذاة نفسها (opcodes) بنفس اختيار المسار اللي تختاره مكتبة البايثون:
/// نشيل البداية والنهاية المتشابهة، وبعدين نرجع من آخر الجدول.
List<LevOp> levOpcodes(String s1, String s2) {
  final p = _prefix(s1, s2);
  final q = _suffix(s1, s2, p);
  final a = s1.substring(p, s1.length - q);
  final b = s2.substring(p, s2.length - q);
  final m = a.length, n = b.length;
  final cols = n + 1;
  final d = Int32List((m + 1) * cols);
  for (var i = 0; i <= m; i++) {
    d[i * cols] = i;
  }
  for (var j = 0; j <= n; j++) {
    d[j] = j;
  }
  for (var i = 1; i <= m; i++) {
    final ai = a.codeUnitAt(i - 1);
    for (var j = 1; j <= n; j++) {
      var v = d[(i - 1) * cols + j] + 1;
      final h = d[i * cols + j - 1] + 1;
      if (h < v) v = h;
      final g = d[(i - 1) * cols + j - 1] + (ai == b.codeUnitAt(j - 1) ? 0 : 1);
      if (g < v) v = g;
      d[i * cols + j] = v;
    }
  }
  int at(int i, int j) => d[i * cols + j];
  // (tag, src, dest) من الآخر للأول
  final ops = <(int, int, int)>[]; // tag: 0 delete, 1 insert, 2 replace
  var col = m, row = n;
  while (row > 0 && col > 0) {
    if (at(col, row) - at(col - 1, row) == 1) {
      col--;
      ops.add((0, col + p, row + p));
    } else {
      row--;
      if (row > 0 && at(col, row) - at(col - 1, row) == -1) {
        ops.add((1, col + p, row + p));
      } else {
        col--;
        if (a.codeUnitAt(col) != b.codeUnitAt(row)) {
          ops.add((2, col + p, row + p));
        }
      }
    }
  }
  while (col > 0) {
    col--;
    ops.add((0, col + p, row + p));
  }
  while (row > 0) {
    row--;
    ops.add((1, col + p, row + p));
  }
  final ed = ops.reversed.toList();
  const names = ['delete', 'insert', 'replace'];
  final out = <LevOp>[];
  var i = 0, j = 0, k = 0;
  while (k < ed.length) {
    final (t, sp, dp) = ed[k];
    if (i < sp || j < dp) {
      out.add(LevOp('equal', i, sp, j, dp));
      i = sp;
      j = dp;
    }
    final i0 = i, j0 = j;
    while (k < ed.length && ed[k].$1 == t && ed[k].$2 == i && ed[k].$3 == j) {
      if (t == 2) {
        i++;
        j++;
      } else if (t == 0) {
        i++;
      } else {
        j++;
      }
      k++;
    }
    out.add(LevOp(names[t], i0, i, j0, j));
  }
  if (i < s1.length || j < s2.length) {
    out.add(LevOp('equal', i, s1.length, j, s2.length));
  }
  return out;
}
