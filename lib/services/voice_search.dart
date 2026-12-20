import 'quran_service.dart';
import 'recite_matcher.dart';

/// آية لكيناها بالبحث بالصوت، و[score] كم من الكلام طابقها (٠ إلى ١)
class AyahHit {
  const AyahHit(this.surah, this.ayah, this.score, this.matched);
  final int surah;
  final int ayah;
  final double score;

  /// كم كلمة ورا بعض طابقت
  final int matched;
}

/// البحث عن آية من كلام انقرى بالصوت (بدون نت): نقارن «هيكل» الكلمات
/// (بلا تشكيل ولا ألف ولا همزة) حتى يتحمّل اختلاف الرسم والنطق الخفيف،
/// ونلكه أطول مقطع ورا بعض يطابق كلمات الآية.
class VoiceSearch {
  VoiceSearch._();

  /// كلمات كل آية (هيكلها) بالترتيب، تنبني مرة وحدة
  static List<(int, int, List<String>)>? _index;
  static Map<String, List<(int, int)>>? _where;

  static void _build() {
    if (_index != null) return;
    final idx = <(int, int, List<String>)>[];
    final where = <String, List<(int, int)>>{};
    for (final s in QuranService.surahs) {
      for (var a = 1; a <= s.ayahCount; a++) {
        final words = [
          for (final w in QuranService.verse(
            s.number,
            a,
            stripBasmala: true,
          ).split(RegExp(r'\s+')))
            if (reciteSkeleton(w).isNotEmpty) reciteSkeleton(w),
        ];
        final i = idx.length;
        idx.add((s.number, a, words));
        for (var j = 0; j < words.length; j++) {
          (where[words[j]] ??= []).add((i, j));
        }
      }
    }
    _index = idx;
    _where = where;
  }

  static bool _same(String a, String b) {
    if (a == b) return true;
    if (a.length < 3 || b.length < 3) return false;
    // كلمة طويلة بحرف واحد مختلف (الموبايل يغلط شوية بالسمع)
    if ((a.length - b.length).abs() > 1) return false;
    var diff = 0, i = 0, j = 0;
    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        i++;
        j++;
        continue;
      }
      diff++;
      if (diff > 1) return false;
      if (a.length > b.length) {
        i++;
      } else if (b.length > a.length) {
        j++;
      } else {
        i++;
        j++;
      }
    }
    return diff + (a.length - i) + (b.length - j) <= 1;
  }

  /// أحسن الآيات للكلام [heard]. يحتاج كلمتين على الأقل.
  static List<AyahHit> find(String heard, {int limit = 5}) {
    final tokens = [
      for (final t in heard.split(RegExp(r'\s+')))
        if (reciteSkeleton(t).isNotEmpty) reciteSkeleton(t),
    ];
    if (tokens.length < 2) return const [];
    _build();
    final idx = _index!;
    final best = <int, int>{}; // رقم الآية ← أطول مقطع طابق
    // نبدي من كل كلمة بأول ٤ كلمات (يمكن أول كلمة انسمعت غلط)
    for (var t0 = 0; t0 < tokens.length && t0 < 4; t0++) {
      final starts = <(int, int)>[];
      for (final e in _where!.entries) {
        if (_same(e.key, tokens[t0])) starts.addAll(e.value);
      }
      for (final (i, j0) in starts) {
        final words = idx[i].$3;
        var n = 0;
        var t = t0, j = j0;
        while (t < tokens.length && j < words.length) {
          if (_same(tokens[t], words[j])) {
            n++;
            t++;
            j++;
          } else if (t + 1 < tokens.length && _same(tokens[t + 1], words[j])) {
            t++; // كلمة زايدة بالكلام
          } else {
            break;
          }
        }
        if (n > (best[i] ?? 0)) best[i] = n;
      }
    }
    final hits =
        <AyahHit>[
          for (final e in best.entries)
            if (e.value >= 2)
              AyahHit(
                idx[e.key].$1,
                idx[e.key].$2,
                e.value / tokens.length,
                e.value,
              ),
        ]..sort((a, b) {
          final c = b.matched.compareTo(a.matched);
          if (c != 0) return c;
          final c2 = a.surah.compareTo(b.surah);
          return c2 != 0 ? c2 : a.ayah.compareTo(b.ayah);
        });
    return hits.take(limit).toList();
  }
}
