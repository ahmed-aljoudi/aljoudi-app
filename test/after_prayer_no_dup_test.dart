import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/utils/arabic.dart';
import 'package:flutter_test/flutter_test.dart';

/// أحمد ٢٦ ك١: «بدون تكرار اهم شي»: ولا ذكر يتكرر بأذكار أي صلاة
void main() {
  test('أذكار كل صلاة بلا تكرار (مع «المزيد»)', () {
    for (final id in kAfterPrayerIds) {
      final c = adhkarById(id)!;
      final seen = <String, int>{};
      for (final d in [...c.items, ...c.more]) {
        final key = d.quran != null
            ? 'q${d.quran!.surah}:${d.quran!.from}'
            : Arabic.normalize(d.text ?? d.title ?? '');
        // التسبيح ٣٣ مرة: ثلاث أذكار مختلفة، ما تنحسب تكرار
        seen[key] = (seen[key] ?? 0) + 1;
      }
      final dups = seen.entries.where((e) => e.value > 1).toList();
      expect(dups, isEmpty, reason: '$id: $dups');
    }
  });
}
