import 'dart:convert';

import 'package:aljoodi/config/library_config.dart';
import 'package:aljoodi/services/library_api.dart';
import 'package:aljoodi/services/quran_text_api.dart';
import 'package:aljoodi/utils/html_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('HtmlText يشيل الوسوم ويرتب الأسطر', () {
    final t = HtmlText.toText(
      '<p>قال <b>الله</b>&nbsp;تعالى:</p><sup class="reference">[1]</sup>'
      '<style>.x{}</style><p>&#1575;لحمد &amp; الشكر</p>',
    );
    expect(t, 'قال الله تعالى:\nالحمد & الشكر');
  });

  test('تفسير المكتبة: الآيات المشروحة سوة تأشر على أول آية', () {
    final body = jsonEncode([
      {'surah': 2, 'ayah': 1, 'text': '<p>شرح الأولى</p>'},
      {'surah': 2, 'ayah': 4, 'text': 'شرح ٤ و٥'},
    ]);
    final list = QuranTextApi.parseLibrarySurah(body, 5);
    expect(list.length, 5);
    expect(QuranTextApi.resolve(list, 1), 'شرح الأولى');
    expect(QuranTextApi.groupStart(list, 2), 1);
    expect(QuranTextApi.resolve(list, 3), 'شرح الأولى');
    expect(QuranTextApi.resolve(list, 5), 'شرح ٤ و٥');
    expect(QuranTextApi.groupStart(list, 4), isNull);
    expect(QuranTextApi.resolve(list, 9), '');
  });

  test('تفسير المكتبة يقبل شكل {ayahs: [...]} وبلا عدد آيات', () {
    final body = jsonEncode({
      'ayahs': [
        {'ayah': 1, 'text': 'أ'},
        {'ayah': 2, 'text': 'ب'},
      ],
    });
    expect(QuranTextApi.parseLibrarySurah(body, 0), ['أ', 'ب']);
  });

  test('صفحة ويكي مصدر: الفصول بالترتيب وتنشال من النص', () {
    final html =
        '<div><p>مقدمة الكتاب</p><ul>'
        '<li><a href="/wiki/%D8%B3%D9%8A%D8%B1%D8%A9_%D8%A7%D8%A8%D9%86_%D9%87%D8%B4%D8%A7%D9%85/%D8%A8%D8%A7%D8%A8_%D8%A3">باب أ</a></li>'
        '<li><a href="/wiki/%D8%B3%D9%8A%D8%B1%D8%A9_%D8%A7%D8%A8%D9%86_%D9%87%D8%B4%D8%A7%D9%85/%D8%A8%D8%A7%D8%A8_%D8%A8#x">باب ب</a></li>'
        '<li><a href="/wiki/%D8%A3%D8%AE%D8%B1%D9%89">صفحة ثانية</a></li>'
        '<li><a href="/w/index.php?title=x&amp;action=edit&amp;redlink=1">ناقص</a></li>'
        '</ul></div>';
    final body = jsonEncode({
      'parse': {'title': 'سيرة ابن هشام', 'text': html},
    });
    final p = LibraryApi.parsePage(body, 'سيرة ابن هشام', 'سيرة ابن هشام');
    expect(p.chapters, ['سيرة ابن هشام/باب أ', 'سيرة ابن هشام/باب ب']);
    expect(p.text.contains('باب أ'), isFalse);
    expect(p.text.contains('مقدمة الكتاب'), isTrue);
    expect(p.text.contains('صفحة ثانية'), isTrue);
    expect(LibraryApi.label(p.chapters.first), 'باب أ');
  });

  test('صفحة ناقصة بويكي مصدر ترجع خطأ', () {
    final body = jsonEncode({
      'error': {'code': 'missingtitle'},
    });
    expect(() => LibraryApi.parsePage(body, 'x', 'x'), throwsException);
  });

  test('إعدادات المكتبة سليمة', () {
    final ids = LibraryConfig.tafsirs.map((e) => e.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in ids) {
      expect(
        QuranTextApi.isLibrary(id) || QuranTextApi.isQenc(id),
        isTrue,
        reason: id,
      );
      expect(QuranTextApi.edition(id).id, id);
    }
    for (final b in LibraryConfig.bigTafsirs) {
      expect(ids, contains(b));
    }
    final books = LibraryConfig.allBooks.map((b) => b.id).toList();
    expect(books.toSet().length, books.length);
    for (final b in LibraryConfig.allBooks) {
      expect(b.start, isNotEmpty);
      for (final s in b.start) {
        expect(s.startsWith(b.prefix), isTrue, reason: b.id);
      }
    }
  });
}
