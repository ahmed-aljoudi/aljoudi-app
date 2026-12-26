/// التسميع بالصوت: نقارن الكلام اللي سمعه الموبايل بنص القرآن نفسه.
///
/// القاعدة: الكلمة تنكتب بس إذا طابقت الكلمة الجاية بالمصحف. أي كلمة
/// ما تطابق ما تنكتب أبداً، والتطبيق يطلب يعيدها. ما نطلّع كلام الموبايل
/// نفسه للشاشة، نطلّع بس كلمات المصحف اللي طابقت.
library;

/// يشيل التشكيل وعلامات المصحف ويوحّد الحروف المتشابهة (أ إ آ ٱ = ا،
/// ى = ي، ة = ه ...). يخلي الحروف العربية بس.
String reciteNormal(String word) => word
    // رسم المصحف: الواو اللي فوكها ألف صغيرة تنقرأ ألف (ٱلصَّلَوٰةَ)
    .replaceAll('و\u0670', 'ا')
    // والألف المقصورة اللي فوكها ألف صغيرة بنص الكلمة تنقرأ ألف (هَدَىٰكُمۡ)
    .replaceAll(RegExp(r'ى\u0670(?=[^\s]*[\u0621-\u064A])'), 'ا')
    // الصاد اللي فوكها سين صغيرة تنقرأ سين (وَيَبۡصُۜطُ)
    .replaceAll(RegExp(r'ص(?=[\u064B-\u065F]*\u06DC)'), 'س')
    // الياء والواو الصغيرة بآخر الكلمة صلة (بِهِۦ، إِنَّهُۥ) ما تنكتب بالإملاء
    .replaceAll(RegExp(r'[\u06E5-\u06E7](?=[^\u0621-\u064A]*$)'), '')
    // وبنص الكلمة حرف ينقرأ (إِبۡرَٰهِـۧمَ، دَاوُۥدَ)
    .replaceAll(RegExp('[\u06E6\u06E7]'), 'ي')
    .replaceAll('\u06E5', 'و')
    // التشكيل والعلامات الصغيرة وعلامات الوقف والتطويل
    .replaceAll(
      RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
      '',
    )
    .replaceAll(RegExp('[ٱأإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[^\u0621-\u064A]'), '');

/// كل أشكال الهمزة والألف تصير ألف وحدة (آل = ءال، شيئا = شَيۡـٔٗا)
String _loose(String normal) =>
    normal.replaceAll(RegExp('[ءئؤ]'), 'ا').replaceAll(RegExp('ا+'), 'ا');

/// "هيكل" الكلمة: بدون ألف ولا همزة، لأن رسم المصحف يكتبها غير الإملاء
/// العادي (مثلاً ٱلْعَٰلَمِينَ تنقرأ العالمين).
String reciteSkeleton(String word) =>
    reciteNormal(word).replaceAll(RegExp('[اءئؤ]'), '');

/// كلمات الكلام اللي انسمع (مقسّمة على الفراغات)، بدون الفارغة
List<String> reciteTokens(String heard) => [
  for (final t in heard.split(RegExp(r'\s+')))
    if (reciteNormal(t).isNotEmpty) t,
];

int _distance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [
        prev[j] + 1,
        cur[j - 1] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// هل الكلمة المسموعة نفس كلمة المصحف؟
/// - نفس الحروف (بدون تشكيل): صح.
/// - الفرق بس بالألف أو الهمزة (رسم المصحف)، والكلمة ٤ حروف أو أكثر: صح.
/// - غير هيج نسمح بفرق حرف بالكلمات الطويلة (٦ حروف) وحرفين بالأطول (٩).
///   الأقصر لازم تطابق، حتى "واحد" ما تنحسب "أَحَدٌ".
/// - الكلمات القصيرة (٣ حروف أو أقل) لازم تطابق تماماً، حتى "قال" ما
///   تنحسب "قُلْ".
bool reciteWordMatches(String heard, String quranWord) {
  if (_matches(reciteNormal(heard), reciteNormal(quranWord))) return true;
  // ١.١٥.١ (أحمد: «كلها تشكي من الترتيل»): نموذج التسميع يكتب الهمزة على
  // كرسيها حرف (أولئك = اوليك، يؤتكم = يوتكم، دائرة = دايره)، والألف
  // المقصورة اللي فوكها ألف صغيرة ياء (أَرَىٰكُمۡ = اريكم). نقبل هالشكل هم.
  final a = _seatFold(reciteNormal(heard));
  final b = _seatFold(reciteNormal(quranWord));
  if (_matches(a, b)) return true;
  if (quranWord.contains('ى\u0670')) {
    final alt = _seatFold(reciteNormal(quranWord.replaceAll('ى\u0670', 'ى')));
    if (_matches(a, alt)) return true;
  }
  return false;
}

/// الهمزة على الياء أو الواو تنكتب ياء أو واو (مثل ما يكتبها نموذج التسميع)
String _seatFold(String normal) =>
    normal.replaceAll('ئ', 'ي').replaceAll('ؤ', 'و');

bool _matches(String a, String b) {
  if (a.isEmpty || b.isEmpty) return false;
  if (a == b || _loose(a) == _loose(b)) return true;
  final len = a.length > b.length ? a.length : b.length;
  if (len <= 3) return false;
  if (reciteSkeleton(a) == reciteSkeleton(b)) return true;
  // حرف مكرر زيادة: ٱلَّيۡلِ = الليل، يُحۡىِ = يحيي
  if (_dupDiff(_loose(a), _loose(b))) return true;
  if (len <= 5) return false;
  final allowed = len <= 8 ? 1 : 2;
  return _distance(_loose(a), _loose(b)) <= allowed;
}

/// الفرق بين الكلمتين حرف واحد مكرر جنب نفسه (مو حرف جديد)
bool _dupDiff(String a, String b) {
  if (a.length == b.length) return false;
  final (long, short) = a.length > b.length ? (a, b) : (b, a);
  if (long.length != short.length + 1 || short.length < 2) return false;
  for (var i = 1; i < long.length; i++) {
    if (long[i] == long[i - 1] &&
        long.substring(0, i) + long.substring(i + 1) == short) {
      return true;
    }
  }
  return false;
}

/// نتيجة مقارنة جلسة استماع وحدة
class ReciteStep {
  /// كم كلمة من المصحف صارت مطابقة (من البداية)
  final int matched;

  /// كلمات انسمعت وما طابقت الكلمة الجاية (يعني لازم يعيد)
  final int wrong;

  /// كم كلمة من البسملة طابقت (٠ لحد ٤)
  final int basmala;

  /// أول كلمة انسمعت غلط (مثل ما فهمها الموبايل)، أو null
  final String? wrongWord;
  const ReciteStep(this.matched, this.wrong, this.basmala, [this.wrongWord]);
}

/// الاستعاذة: إذا قالها قبل يبدي ما نحسبها غلط
const List<String> kIstiadha = ['أعوذ', 'بالله', 'من', 'الشيطان', 'الرجيم'];
const List<String> kBasmala = ['بسم', 'الله', 'الرحمن', 'الرحيم'];
const List<String> kSadaqa = ['صدق', 'الله', 'العظيم'];

bool _inList(String t, List<String> list) =>
    list.any((w) => reciteNormal(w) == reciteNormal(t));

/// يقارن الكلام اللي انسمع بجلسة وحدة ([heard]) بكلمات المصحف [words]،
/// ابتداءً من الكلمة [start] (اللي طابقت قبل هاي الجلسة).
///
/// - كل كلمة مسموعة لازم تطابق الكلمة الجاية بالمصحف، أو كلمتين ملزوقات
///   (مثل "يا أيها" = يَٰٓأَيُّهَا).
/// - إذا كرر كلمات طابقت قبل (رجع شوية) ما نحسبها غلط.
/// - الاستعاذة والبسملة بالبداية، و"صدق الله العظيم" بالنهاية، ما تنحسب غلط.
/// - أول كلمة ما تطابق: نوقف هنا، وكل اللي بعدها ما ينكتب.
/// - [basmalaPoints]: أماكن ثانية بنص الكلمات تبدي بيها سورة جديدة (بصفحة
///   المصحف)، نقبل قبلها البسملة والاستعاذة مثل البداية.
ReciteStep matchRecitation(
  List<String> words,
  String heard, {
  int start = 0,
  int basmalaDone = 0,
  bool allowBasmala = true,
  Set<int> basmalaPoints = const {},
}) {
  final toks = reciteTokens(heard);
  var e = start;
  var b = basmalaDone;
  var wrong = 0;
  String? wrongWord;
  var i = 0;
  while (i < toks.length) {
    final t = toks[i];
    if (e >= words.length) {
      // خلّص المقطع: "صدق الله العظيم" وأي تكرار ما نحسبه
      if (!_inList(t, kSadaqa) && !_recent(words, e, t)) {
        wrong++;
        wrongWord ??= t;
      }
      i++;
      continue;
    }
    final atStart = e == 0 || basmalaPoints.contains(e);
    // بنص البسملة: نكملها قبل (مثل «الرحمن» بسورة الرحمن، أولها نفس كلمة البسملة)
    if (atStart &&
        (allowBasmala || e != 0) &&
        b > 0 &&
        b < kBasmala.length &&
        reciteWordMatches(t, kBasmala[b])) {
      b++;
      i++;
      continue;
    }
    if (reciteWordMatches(t, words[e])) {
      e++;
      i++;
      if (basmalaPoints.isNotEmpty) b = 0;
      continue;
    }
    // كلمتين مسموعات = كلمة وحدة بالمصحف
    if (i + 1 < toks.length && reciteWordMatches(t + toks[i + 1], words[e])) {
      e++;
      i += 2;
      if (basmalaPoints.isNotEmpty) b = 0;
      continue;
    }
    // كلمة وحدة مسموعة = كلمتين بالمصحف (نادر، بس يصير)
    if (e + 1 < words.length && reciteWordMatches(t, words[e] + words[e + 1])) {
      e += 2;
      i++;
      if (basmalaPoints.isNotEmpty) b = 0;
      continue;
    }
    if (e == 0 || basmalaPoints.contains(e)) {
      // قبل ما يبدي (أو قبل سورة جديدة بالصفحة): الاستعاذة والبسملة
      if ((allowBasmala || e != 0) &&
          b < kBasmala.length &&
          reciteWordMatches(t, kBasmala[b])) {
        b++;
        i++;
        continue;
      }
      if (_inList(t, kIstiadha)) {
        i++;
        continue;
      }
    }
    if (_recent(words, e, t)) {
      // رجع وكرر كلمة قالها قبل: ما يضر
      i++;
      continue;
    }
    // كلمة غلط: ما نكمل بعدها
    wrong++;
    wrongWord ??= t;
    break;
  }
  return ReciteStep(e, wrong, b, wrongWord);
}

/// هل الكلمة وحدة من آخر الكلمات اللي طابقت؟ (تكرار)
bool _recent(List<String> words, int e, String t) {
  for (var k = e - 1; k >= 0 && k >= e - 6; k--) {
    if (reciteWordMatches(t, words[k])) return true;
  }
  return false;
}
