import 'dart:convert';
import 'dart:io';

import 'package:aljoodi/data/adhkar_data.dart';
import 'package:aljoodi/data/chosen_duas.dart';
import 'package:aljoodi/services/quran_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// الأدعية المختارة: كل واحد له مصدر، والآيات حرفياً من نص المصحف.
void main() {
  final surahs =
      (jsonDecode(File('assets/data/quran.json').readAsStringSync())
              as Map<String, dynamic>)['surahs']
          as List<dynamic>;
  // نفس نص المصحف، وعلامة الوقف لاصقة بكلمتها (بدون فراغ قبلها)
  String verse(int s, int a) => QuranService.joinMarks(
    ((surahs[s - 1] as Map<String, dynamic>)['verses'] as List<dynamic>)[a - 1]
        as String,
  );

  const digits = '٠١٢٣٤٥٦٧٨٩';
  int num(String s) =>
      int.parse(s.split('').map((c) => digits.indexOf(c).toString()).join());

  const names = {
    'القصص': 28,
    'الأنبياء': 21,
    'القمر': 54,
    'طه': 20,
    'المؤمنون': 23,
    'إبراهيم': 14,
    'التوبة': 9,
    'البقرة': 2,
    'التحريم': 66,
  };

  test('كل دعاء له نص ومصدر', () {
    expect(kChosenDuas, isNotEmpty);
    for (final d in kChosenDuas) {
      expect(d.text, isNotNull);
      expect(d.source, isNotNull);
    }
  });

  test('الآيات مطابقة لنص المصحف حرفياً', () {
    final ayat = kChosenDuas.where((d) => d.source!.startsWith('سورة'));
    expect(ayat.length, 11);
    for (final d in ayat) {
      final m = RegExp(
        r'سورة (\S+): ([٠-٩]+)(?:-([٠-٩]+))?',
      ).firstMatch(d.source!)!;
      final s = names[m.group(1)]!;
      final from = num(m.group(2)!);
      final to = m.group(3) == null ? from : num(m.group(3)!);
      final parts = d.text!.split(' ۝ ');
      for (var i = 0; i < parts.length; i++) {
        expect(
          verse(s, from + i).contains(parts[i]),
          isTrue,
          reason: '${d.source} : ${parts[i]}',
        );
      }
      expect(parts.length, to - from + 1);
    }
  });

  test('القسم موجود بالأدعية', () {
    final c = kAdhkar.firstWhere((c) => c.id == 'chosen_duas');
    expect(c.group, AdhkarGroup.duas);
    expect(c.items, same(kChosenDuas));
  });

  test('الضعيف والمتداول مكتوب بوضوح', () {
    final weak = kChosenDuas.where((d) => d.source!.contains('ضعيف'));
    final popular = kChosenDuas.where((d) => d.source!.contains('متداول'));
    expect(weak.length, 1);
    // «سخر لي جنود الأرض» انشال (أحمد ٢٦ ك١: «يتشال»)، باقي متداول واحد
    expect(popular.length, 1);
    expect(
      kChosenDuas.any((d) => d.text?.contains('جُنُودَ الْأَرْضِ') ?? false),
      isFalse,
    );
  });
}
