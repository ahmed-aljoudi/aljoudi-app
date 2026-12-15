import 'package:aljoodi/services/hadith_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses categories, list and one hadith', () {
    final cats = HadithApi.parseCategories([
      {
        'id': '1',
        'title': 'القرآن الكريم وعلومه',
        'hadeeths_count': '197',
        'parent_id': null,
      },
      {'id': '9', 'title': 'فضائل', 'hadeeths_count': '12', 'parent_id': '1'},
    ]);
    expect(cats.length, 2);
    expect(cats.first.count, 197);
    expect(cats[1].parentId, '1');

    final p = HadithApi.parseList({
      'data': [
        {
          'id': '2962',
          'title': 'أول ما يقضى',
          'translations': ['ar', 'en'],
        },
      ],
      'meta': {
        'current_page': '1',
        'last_page': 40,
        'total_items': 197,
        'per_page': '20',
      },
    });
    expect(p.items.single.id, '2962');
    expect(p.lastPage, 40);

    final h = HadithDetail.fromJson({
      'id': '2962',
      'title': 't',
      'hadeeth': 'The first...',
      'hadeeth_ar': 'أول ما يقضى...',
      'attribution': 'Agreed upon',
      'grade': 'Authentic',
      'explanation': 'e',
      'hints': ['a', ''],
      'words_meanings': [
        {'word': 'w', 'meaning': 'm'},
      ],
      'reference': 'r',
    });
    expect(h.textAr, 'أول ما يقضى...');
    expect(h.hints, ['a']);
    expect(h.words.single.meaning, 'm');
    expect(HadithApi.langFor('ckb'), 'ku');
    expect(HadithApi.langFor('xx'), 'en');
  });
}
