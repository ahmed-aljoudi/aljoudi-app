// هل عدد كلمات المصحف بالتطبيق = عدد كلمات بيانات النطق لكل آية؟
//   flutter test tool/tarteel_track/word_count_check_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/screens/quran/hifz_screen.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:aljoodi/services/tarteel_track.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('counts', () async {
    await QuranService.load();
    final lines = utf8
        .decode(
          gzip.decode(
            File(
              '/home/user/scratch/tjgen/tajweed_hafs.jsonl.gz',
            ).readAsBytesSync(),
          ),
        )
        .split('\n');
    var bad = 0, all = 0;
    final ex = <String>[];
    for (var s = 1; s <= 114; s++) {
      final list = jsonDecode(lines[s]) as List;
      for (var a = 1; a <= list.length; a++) {
        all++;
        final j = list[a - 1] as List;
        final spans = (j[0] as List)[1] as List;
        final map = j[4] is List ? (j[4] as List).cast<int>() : null;
        final n = map == null ? spans.length : map.last + 1;
        final m = mushafGroups(
          hifzWords(QuranService.display(s, a, stripBasmala: true)),
        ).length;
        if (n != m) {
          bad++;
          if (ex.length < 15) ex.add('$s:$a data=$n app=$m');
        }
      }
    }
    // ignore: avoid_print
    print('ayat $all, mismatched $bad\n${ex.join('\n')}');
  });
}
