import 'dart:convert';

import 'package:flutter/services.dart';

import '../utils/arabic.dart';

class Surah {
  final int number;
  final String name;
  final String place;
  final List<String> verses;
  final String searchKey;
  Surah(this.number, this.name, this.place, this.verses)
    : searchKey = Arabic.normalize(name);
  int get ayahCount => verses.length;
}

/// أسماء السور مثل ما مكتوبة بمصحف المدينة (مجمع الملك فهد، طبعة ١٤٤١)،
/// اللي تختلف عن قائمة تنزيل. طابقتها ويا عناوين السور بصفحات المصحف
/// المطبوع الـ٦٠٤ كلها (٢٤ ك١ ٢٠٢٦): الباقي نفسه حرفياً.
const Map<int, String> kMushafSurahNames = {34: 'سبإ', 78: 'النبإ'};

/// قطعة من صفحة المصحف: سورة واحدة من آية لآية
class PageSegment {
  final int surah;
  final int start;
  final int end;
  const PageSegment(this.surah, this.start, this.end);
}

/// القرآن الكريم كامل، محفوظ داخل التطبيق (يشتغل بدون إنترنت).
/// المصدر: نص تنزيل (Tanzil) — tanzil.net — رخصة CC BY 3.0
class QuranService {
  QuranService._();

  static const int totalPages = 604;

  /// البسملة كما هي مكتوبة بالمصحف نفسه (أول آية من الفاتحة)،
  /// حتى تتطابق حرفياً ويا بداية السور.
  static String get basmala => _surahs![0].verses[0];

  static List<Surah>? _surahs;
  static List<List<PageSegment>>? _pages;

  static bool get isLoaded => _surahs != null;

  static Future<void> load() async {
    if (_surahs != null) return;
    final raw = await rootBundle.loadString('assets/data/quran.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    _surahs = (data['surahs'] as List).map((s) {
      final m = s as Map<String, dynamic>;
      return Surah(
        m['n'] as int,
        kMushafSurahNames[m['n']] ?? m['name'] as String,
        m['place'] as String,
        [for (final v in m['verses'] as List) joinMarks(v as String)],
      );
    }).toList();
    _pages = (data['pages'] as List)
        .map(
          (p) => (p as List)
              .map((e) => PageSegment(e[0] as int, e[1] as int, e[2] as int))
              .toList(),
        )
        .toList();
  }

  static List<Surah> get surahs => _surahs!;

  // ── نص مصحف المدينة (الرسم العثماني، رواية حفص) ──
  // المصدر: نص مجمع الملك فهد لطباعة المصحف الشريف (KFGQPC Hafs).
  // يتحمّل بس إذا اختار الشخص خط «مصحف المدينة»، حتى ما يثقل التطبيق.

  static List<String>? _hafs;
  static List<int>? _offsets;

  /// يشتغل لما يكون الخط المختار «مصحف المدينة» ونصّه محمّل.
  static bool useUthmani = false;

  /// علامة الوقف بنص Tanzil تجي بعد فراغ (مثل البقرة ٢)، والشاشة ترسمها
  /// على دائرة منقطة لأن ما قبلها حرف. نلصقها بالكلمة اللي قبلها مثل مصحف
  /// المدينة. الحروف والحركات نفسها ما تتغير، بس الفراغ.
  static String joinMarks(String v) => v.replaceAll(_spaceMark, '');
  static final RegExp _spaceMark = RegExp(
    r' +(?=[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED])',
  );

  static bool get isHafsLoaded => _hafs != null;

  static Future<void> loadHafs() async {
    if (_hafs != null) return;
    await load();
    final raw = await rootBundle.loadString('assets/data/quran_hafs.txt');
    final lines = const LineSplitter().convert(raw);
    final offsets = <int>[];
    var total = 0;
    for (final s in _surahs!) {
      offsets.add(total);
      total += s.verses.length;
    }
    // إذا عدد الآيات ما يطابق، نبقى على النص العادي حتى ما يصير خلط
    if (lines.length < total) return;
    _offsets = offsets;
    _hafs = [for (final l in lines) hizbMark(l)];
  }

  /// أحمد ٣١ ك١: «اية ٤٦ شنو هاي العلامتين او نجمتين». هاي علامة ربع
  /// الحزب (۞)، وخط المجمع يرسمها نجمة. بملف النص كانت مكرّرة (۞۞) بـ ١٩٩
  /// موضع، وبأول ٤٠ سورة لاصقة بالكلمة بلا مسافة. نخليها علامة وحدة وبعدها
  /// مسافة، مثل المصحف المطبوع. حروف القرآن وحركاته ما تتغيّر.
  static String hizbMark(String v) => v.replaceAll(_hizb, '\u06DE ');
  static final RegExp _hizb = RegExp('\u06DE+ ?');

  static bool get _uthmaniOn => useUthmani && _hafs != null;

  /// النص المعروض هو نص مصحف المدينة (خط المجمع ونصّه محمّلين)
  static bool get uthmaniOn => _uthmaniOn;

  /// نص الآية للعرض بالمصحف: بالرسم العثماني إذا الخط «مصحف المدينة»،
  /// وإلا النص العادي. (النسخ والمشاركة والبحث يبقون على النص العادي.)
  static String display(int surahNo, int ayah, {bool stripBasmala = false}) {
    if (!_uthmaniOn) return verse(surahNo, ayah, stripBasmala: stripBasmala);
    // بنص حفص البسملة مو جزء من أول آية (غير الفاتحة)، فما نحتاج نشيلها
    return _hafs![_offsets![surahNo - 1] + ayah - 1];
  }

  /// نص حفص (الرسم العثماني) للآية، أو النص العادي إذا ما انقرا
  static String hafs(int surahNo, int ayah) => _hafs == null
      ? verse(surahNo, ayah)
      : _hafs![_offsets![surahNo - 1] + ayah - 1];

  /// البسملة كعنوان فوق السورة، بنفس رسم النص المعروض
  static String get displayBasmala => _uthmaniOn ? _hafs![0] : basmala;

  static Surah surah(int n) => _surahs![n - 1];

  static List<PageSegment> page(int page) => _pages![page - 1];

  /// نص الآية. إذا [stripBasmala] صحيح، نشيل البسملة من أول آية بالسور
  /// (لأن البسملة تنعرض كعنوان مستقل فوق السورة)
  static String verse(int surahNo, int ayah, {bool stripBasmala = false}) {
    var text = _surahs![surahNo - 1].verses[ayah - 1];
    if (stripBasmala &&
        ayah == 1 &&
        surahNo != 1 &&
        surahNo != 9 &&
        text.startsWith(basmala)) {
      text = text.substring(basmala.length).trim();
    }
    return text;
  }

  /// أول صفحة للسورة
  static int firstPageOf(int surahNo) {
    for (var i = 0; i < _pages!.length; i++) {
      for (final seg in _pages![i]) {
        if (seg.surah == surahNo && seg.start == 1) return i + 1;
      }
    }
    return 1;
  }

  /// آخر صفحة للسورة
  static int lastPageOf(int surahNo) =>
      pageOf(surahNo, _surahs![surahNo - 1].verses.length);

  static int pageOf(int surahNo, int ayah) {
    for (var i = 0; i < _pages!.length; i++) {
      for (final seg in _pages![i]) {
        if (seg.surah == surahNo && seg.start <= ayah && seg.end >= ayah) {
          return i + 1;
        }
      }
    }
    return 1;
  }

  /// رقم الجزء للصفحة (حسب مصحف المدينة ٦٠٤ صفحة)
  static int juzOfPage(int page) {
    const starts = [
      1,
      22,
      42,
      62,
      82,
      102,
      121,
      142,
      162,
      182,
      201,
      222,
      242,
      262,
      282,
      302,
      322,
      342,
      362,
      382,
      402,
      422,
      442,
      462,
      482,
      502,
      522,
      542,
      562,
      582,
    ];
    var juz = 1;
    for (var i = 0; i < starts.length; i++) {
      if (page >= starts[i]) juz = i + 1;
    }
    return juz;
  }

  /// بحث باسم السورة (يقبل بدون تشكيل وبدون "ال") أو برقمها
  static List<Surah> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return surahs;
    final asNumber = int.tryParse(_latinDigits(q));
    if (asNumber != null && asNumber >= 1 && asNumber <= 114) {
      return [surah(asNumber)];
    }
    final nq = Arabic.normalize(q);
    return surahs.where((s) => s.searchKey.contains(nq)).toList();
  }

  static List<List<String>>? _looseVerses;

  /// بحث بكلمة أو جملة من الآيات (يتجاهل التشكيل والهمزات والألفات).
  /// يرجّع (السورة، الآية) لأول [limit] نتيجة.
  static List<(int, int)> searchAyat(String query, {int limit = 100}) {
    final q = Arabic.looseKey(query);
    if (q.length < 3) return const [];
    _looseVerses ??= [
      for (final s in _surahs!) [for (final v in s.verses) Arabic.looseKey(v)],
    ];
    final out = <(int, int)>[];
    for (var si = 0; si < _looseVerses!.length; si++) {
      final vs = _looseVerses![si];
      for (var ai = 0; ai < vs.length; ai++) {
        if (vs[ai].contains(q)) {
          out.add((si + 1, ai + 1));
          if (out.length >= limit) return out;
        }
      }
    }
    return out;
  }

  static String _latinDigits(String s) {
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = ar.indexOf(ch);
      b.write(i >= 0 ? i.toString() : ch);
    }
    return b.toString();
  }

  /// نص مجموعة آيات متتالية مع رقم كل آية
  static String versesText(int surahNo, int from, int to) {
    final b = StringBuffer();
    for (var a = from; a <= to; a++) {
      b.write(verse(surahNo, a, stripBasmala: true));
      b.write(' ﴿${Arabic.digits(a)}﴾ ');
    }
    return b.toString().trim();
  }

  static String reference(int surahNo, int from, int to) {
    final name = surah(surahNo).name;
    if (from == to) return 'سورة $name - الآية ${Arabic.digits(from)}';
    return 'سورة $name - الآيات ${Arabic.digits(from)}-${Arabic.digits(to)}';
  }
}
