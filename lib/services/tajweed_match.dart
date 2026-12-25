/// يلقى كلمات مثال التجويد داخل نص الآية المعروض (إملائي أو عثماني)
/// بمقارنة هيكل الحروف فقط، بلا تشكيل ولا ألفات، حتى ما نكتب أي نص قرآني
/// ونلوّن الكلمة نفسها من نص المصحف.
class TajweedMatch {
  TajweedMatch._();

  static final _marks = RegExp(
    '[\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08D3-\u08FF]',
  );
  static final _letters = RegExp('[\u0621-\u064A\u0671]');

  /// هيكل الكلمة: الحروف بلا تشكيل، والألفات والهمزات المنفردة تنشال،
  /// والياء والألف المقصورة سوا
  static String skeleton(String w) {
    var t = w.replaceAll(_marks, '');
    t = t
        .replaceAll(RegExp('[اٱأإآءٰ]'), '')
        .replaceAll('ى', 'ي')
        .replaceAll('ئ', 'ي')
        .replaceAll('ؤ', 'و');
    return t.replaceAll(RegExp('[^\u0621-\u064A]'), '');
  }

  /// كلمات النص (الرموز اللي بيها حروف بس)، مع مكان كل وحدة بالنص
  static List<(int, int)> tokens(String text) {
    final out = <(int, int)>[];
    for (final m in RegExp(r'\S+').allMatches(text)) {
      if (_letters.hasMatch(m.group(0)!)) out.add((m.start, m.end));
    }
    return out;
  }

  /// مواضع كلمات المثال بالنص: أول مكان تجي بيه الكلمات ورا بعض.
  /// كل كلمة ممكن تكون رسمين مفصولين بـ | . ترجع null إذا ما لقتها.
  static List<(int, int)>? find(String text, List<String> words) {
    if (words.isEmpty) return const [];
    final tk = tokens(text);
    final sk = [for (final (a, b) in tk) skeleton(text.substring(a, b))];
    final want = [
      for (final w in words) {for (final v in w.split('|')) skeleton(v)},
    ];
    for (var i = 0; i + want.length <= sk.length; i++) {
      var ok = true;
      for (var j = 0; j < want.length && ok; j++) {
        ok = want[j].contains(sk[i + j]);
      }
      if (ok) return tk.sublist(i, i + want.length);
    }
    return null;
  }
}
