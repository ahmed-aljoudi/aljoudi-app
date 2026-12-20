import 'package:flutter/widgets.dart';

import '../l10n/strings.dart';
import '../services/quran_service.dart';

/// أدعية من القرآن الكريم. نص الدعاء ينسحب مباشرة من نص المصحف الموجود
/// داخل التطبيق، حتى يكون مطابق للمصحف حرفياً.
/// كل يوم ينعرض دعاء واحد بالصفحة الرئيسية، ويتغيّر تلقائياً.
class QuranRef {
  final int surah;
  final int from;
  final int to;
  const QuranRef(this.surah, this.from, [int? to]) : to = to ?? from;
}

/// مرجع الآية حسب لغة الواجهة، مثل: سورة البقرة - الآية ٢٠١
/// أو بالإنكليزي: Surah Al-Baqarah, verse 201
extension QuranRefLabel on QuranRef {
  String label(BuildContext context) {
    final name = context.surahName(surah, QuranService.surah(surah).name);
    if (from == to) {
      return context.tr('duas_ref_one', {
        'surah': name,
        'n': context.num(from),
      });
    }
    return context.tr('duas_ref_range', {
      'surah': name,
      'from': context.num(from),
      'to': context.num(to),
    });
  }
}

const List<QuranRef> kDailyDuas = [
  QuranRef(1, 6, 7),
  QuranRef(2, 127, 128),
  QuranRef(2, 201),
  QuranRef(2, 250),
  QuranRef(2, 286),
  QuranRef(3, 8, 9),
  QuranRef(3, 16),
  QuranRef(3, 38),
  QuranRef(3, 53),
  QuranRef(3, 147),
  QuranRef(3, 191),
  QuranRef(3, 192),
  QuranRef(3, 193),
  QuranRef(3, 194),
  QuranRef(7, 23),
  QuranRef(7, 126),
  QuranRef(7, 151),
  QuranRef(9, 129),
  QuranRef(10, 85, 86),
  QuranRef(11, 47),
  QuranRef(12, 101),
  QuranRef(14, 40, 41),
  QuranRef(17, 24),
  QuranRef(17, 80),
  QuranRef(18, 10),
  QuranRef(20, 25, 28),
  QuranRef(20, 114),
  QuranRef(21, 83),
  QuranRef(21, 87),
  QuranRef(21, 89),
  QuranRef(23, 29),
  QuranRef(23, 97, 98),
  QuranRef(23, 118),
  QuranRef(25, 65, 66),
  QuranRef(25, 74),
  QuranRef(26, 83, 85),
  QuranRef(27, 19),
  QuranRef(28, 16),
  QuranRef(28, 24),
  QuranRef(29, 30),
  QuranRef(37, 100),
  QuranRef(40, 8),
  QuranRef(46, 15),
  QuranRef(59, 10),
  QuranRef(60, 5),
  QuranRef(66, 11),
  QuranRef(71, 28),
];

/// دعاء اليوم: يتغيّر كل يوم حسب رقم اليوم بالسنة
QuranRef duaForDate(DateTime d) => kDailyDuas[_dayIndex(d)];

int _dayIndex(DateTime d) {
  final dayOfYear = d.difference(DateTime(d.year, 1, 1)).inDays;
  return (d.year * 366 + dayOfYear) % kDailyDuas.length;
}

/// أدعية اليوم: [n] أدعية مختلفة متباعدة بالقائمة، أولها نفس [duaForDate]
List<QuranRef> duasForDate(DateTime d, {int n = 3}) {
  final first = _dayIndex(d);
  final step = kDailyDuas.length ~/ n;
  return [
    for (var i = 0; i < n; i++)
      kDailyDuas[(first + i * step) % kDailyDuas.length],
  ];
}
