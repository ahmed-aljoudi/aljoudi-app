import 'package:material_ui/material_ui.dart';
import '../l10n/lang_base.dart';
import 'quran_service.dart';

/// حكم من أحكام التجويد: لونه واسمه وشرح مبسّط ومثال من القرآن
class TajweedRule {
  final String code; // الحرف المستعمل بنص المصحف الملوّن
  final Color color;
  final String nameAr, nameEn, descAr, descEn;
  final (int, int) example; // سورة، آية
  const TajweedRule(
    this.code,
    this.color,
    this.nameAr,
    this.nameEn,
    this.descAr,
    this.descEn,
    this.example,
  );

  String name(String lang) => isArabicBase(lang) ? nameAr : nameEn;
  String desc(String lang) => isArabicBase(lang) ? descAr : descEn;

  /// اللون المعروض: الهادئ (الافتراضي) أو الزاهي الأصلي، حسب اختيار المستخدم
  Color get shown => Tajweed.calm ? (kTajweedCalm[code] ?? color) : color;

  /// بالوضع الليلي نفتّح اللون حتى يبين على الخلفية الغامقة
  Color colorOn(bool dark) {
    if (!dark) return shown;
    final h = HSLColor.fromColor(shown);
    return h.withLightness((h.lightness + 0.32).clamp(0.55, 0.8)).toColor();
  }
}

/// المصدر: نسخة "المصحف الملوّن بأحكام التجويد" من alquran.cloud
const List<TajweedRule> kTajweedRules = [
  TajweedRule(
    'g',
    Color(0xFFFF7E1E),
    'الغنّة',
    'Ghunnah',
    'صوت من الأنف بمقدار حركتين، في النون والميم المشددتين.',
    'A nasal sound held for two counts on a doubled noon or meem.',
    (108, 3),
  ),
  TajweedRule(
    'f',
    Color(0xFF9400A8),
    'الإخفاء',
    'Ikhfa',
    'النون الساكنة أو التنوين يُخفى عند ١٥ حرفًا، مع غنّة.',
    'Noon sakinah or tanween is hidden before 15 letters, with ghunnah.',
    (113, 2),
  ),
  TajweedRule(
    'a',
    Color(0xFF169777),
    'الإدغام بغنّة',
    'Idgham with ghunnah',
    'النون الساكنة أو التنوين تُدغم في حروف (ي ن م و) مع غنّة.',
    'Noon sakinah or tanween merges into ي ن م و with ghunnah.',
    (99, 7),
  ),
  TajweedRule(
    'u',
    Color(0xFF169200),
    'الإدغام بلا غنّة',
    'Idgham without ghunnah',
    'النون الساكنة أو التنوين تُدغم في اللام والراء دون غنّة.',
    'Noon sakinah or tanween merges into ل and ر without ghunnah.',
    (2, 5),
  ),
  TajweedRule(
    'i',
    Color(0xFF26BFFD),
    'الإقلاب',
    'Iqlab',
    'النون الساكنة أو التنوين قبل الباء تُقلب ميمًا مخفاة مع غنّة.',
    'Noon sakinah or tanween before ب turns into a hidden meem with ghunnah.',
    (2, 27),
  ),
  TajweedRule(
    'q',
    Color(0xFFDD0008),
    'القلقلة',
    'Qalqalah',
    'اهتزاز الصوت في حروف (ق ط ب ج د) عندما تكون ساكنة.',
    'A slight bounce on ق ط ب ج د when they carry sukoon.',
    (113, 1),
  ),
  TajweedRule(
    'n',
    Color(0xFF537FFF),
    'المد الطبيعي',
    'Natural madd',
    'مد بمقدار حركتين في حروف المد.',
    'A natural lengthening of two counts.',
    (1, 4),
  ),
  TajweedRule(
    'p',
    Color(0xFF4050FF),
    'المد الجائز المنفصل',
    'Permissible madd',
    'حرف مد في آخر كلمة وبعده همزة في أول الكلمة التالية: أربع أو خمس حركات.',
    'A madd letter at the end of a word followed by hamzah: 4 or 5 counts.',
    (2, 4),
  ),
  TajweedRule(
    'o',
    Color(0xFF2144C1),
    'المد الواجب المتصل',
    'Obligatory madd',
    'حرف مد وبعده همزة في الكلمة نفسها: أربع أو خمس حركات.',
    'A madd letter followed by hamzah in the same word: 4 or 5 counts.',
    (110, 1),
  ),
  TajweedRule(
    'm',
    Color(0xFF000EBC),
    'المد اللازم',
    'Necessary madd',
    'حرف مد وبعده سكون أصلي: ست حركات.',
    'A madd letter followed by an original sukoon: 6 counts.',
    (1, 7),
  ),
  TajweedRule(
    'c',
    Color(0xFFD500B7),
    'الإخفاء الشفوي',
    'Labial ikhfa',
    'الميم الساكنة قبل الباء تُخفى مع غنّة.',
    'Meem sakinah before ب is hidden with ghunnah.',
    (105, 4),
  ),
  TajweedRule(
    'w',
    Color(0xFF58B800),
    'الإدغام الشفوي',
    'Labial idgham',
    'الميم الساكنة تُدغم في الميم التي بعدها مع غنّة.',
    'Meem sakinah merges into a following meem with ghunnah.',
    (106, 4),
  ),
  TajweedRule(
    'd',
    Color(0xFFA1A1A1),
    'إدغام المتجانسين',
    'Idgham mutajanisayn',
    'حرفان من المخرج نفسه، الأول ساكن يُدغم في الثاني.',
    'Two letters from the same point of articulation merge.',
    (2, 256),
  ),
  TajweedRule(
    'b',
    Color(0xFFA1A1A1),
    'إدغام المتقاربين',
    'Idgham mutaqaribayn',
    'حرفان متقاربان في المخرج، الأول ساكن يُدغم في الثاني.',
    'Two letters with close articulation points merge.',
    (77, 20),
  ),
  TajweedRule(
    'l',
    Color(0xFFAAAAAA),
    'اللام الشمسية',
    'Silent laam (shamsiyyah)',
    'لام "ال" لا تُلفظ وتُدغم في الحرف الذي بعدها.',
    'The laam of "al" is not pronounced and merges into the next letter.',
    (1, 3),
  ),
  TajweedRule(
    'h',
    Color(0xFFAAAAAA),
    'همزة الوصل',
    'Hamzat al-wasl',
    'همزة تُلفظ عند البدء فقط، وتسقط عند وصل الكلام.',
    'A hamzah pronounced only when starting, dropped when joining.',
    (1, 2),
  ),
  TajweedRule(
    's',
    Color(0xFFAAAAAA),
    'حرف لا يُلفظ',
    'Silent letter',
    'حرف مكتوب لكنه لا يُلفظ عند القراءة.',
    'A letter that is written but not pronounced.',
    (2, 5),
  ),
];

/// ألوان هادئة للتجويد: أخضر ناعم للغنّة والإدغام، أزرق ناعم للمد،
/// أحمر خافت للمد الواجب واللازم والقلقلة، ورمادي للحروف اللي ما تنلفظ
const Map<String, Color> kTajweedCalm = {
  'g': Color(0xFF4E8A57),
  'f': Color(0xFF8A6FA6),
  'a': Color(0xFF3E8C78),
  'u': Color(0xFF6E9658),
  'i': Color(0xFF4F8DAE),
  'q': Color(0xFFB0564F),
  'n': Color(0xFF5E80C2),
  'p': Color(0xFF4A6DB3),
  'o': Color(0xFFA8473F),
  'm': Color(0xFF8C3238),
  'c': Color(0xFF9E6A96),
  'w': Color(0xFF739A50),
  'd': Color(0xFF8E8E8E),
  'b': Color(0xFF8E8E8E),
  'l': Color(0xFF999999),
  'h': Color(0xFF999999),
  's': Color(0xFF999999),
};

final Map<String, TajweedRule> _byCode = {
  for (final r in kTajweedRules) r.code: r,
};

/// قطعة من نص الآية: نص عادي أو نص عليه حكم
class TajweedPiece {
  final String text;
  final TajweedRule? rule;
  const TajweedPiece(this.text, this.rule);
}

class Tajweed {
  Tajweed._();

  /// ألوان هادئة (الافتراضي) أو زاهية
  static bool calm = true;

  /// نسخة المصحف الملوّن بخدمة alquran.cloud
  static const edition = 'quran-tajweed';

  static bool startsWithBasmala(List<TajweedPiece> pieces) {
    final p = plain(
      pieces,
    ).replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
    return p.startsWith('بسم');
  }

  static final _open = RegExp(r'\[([a-z])(?::\d+)?\[');
  static final _spaceBeforeMark = RegExp(
    r' +(?=(?:\[[a-z](?::\d+)?\[)?[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED])',
  );

  /// يحوّل نص المصحف الملوّن (مثل: هُ[a:21[دًى م]ّ) لقطع ملوّنة
  static List<TajweedPiece> parse(String src) {
    // علامة وقف بعد فراغ (حتى لو قبلها بداية لون) تلتصق بالكلمة اللي قبلها
    src = src.replaceAll(_spaceBeforeMark, '');
    final out = <TajweedPiece>[];
    var i = 0;
    final buf = StringBuffer();
    void flush() {
      if (buf.isNotEmpty) {
        out.add(TajweedPiece(buf.toString(), null));
        buf.clear();
      }
    }

    while (i < src.length) {
      final m = _open.matchAsPrefix(src, i);
      if (m != null) {
        final end = src.indexOf(']', m.end);
        if (end > 0) {
          flush();
          final text = src.substring(m.end, end);
          if (text.isNotEmpty) out.add(TajweedPiece(text, _byCode[m.group(1)]));
          i = end + 1;
          continue;
        }
      }
      buf.write(src[i]);
      i++;
    }
    flush();
    return _noSplitAfterNonJoining(_keepMarksWithLetters(_dropBadTatweel(out)));
  }

  /// حروف ما تتصل بالحرف اللي بعدها (ا د ذ ر ز و ة ء وأخواتها)
  static bool _nonJoining(int c) =>
      c == 0x0621 || // ء
      (c >= 0x0622 && c <= 0x0625) || // آ أ ؤ إ
      c == 0x0627 || // ا
      c == 0x0629 || // ة
      (c >= 0x062F && c <= 0x0632) || // د ذ ر ز
      c == 0x0648 || // و
      c == 0x0671 || // ٱ
      c == 0x0672 ||
      c == 0x0673 ||
      c == 0x0675;

  /// خدمة التجويد تكتب المدّ «ـٰ» (تطويل + ألف صغيرة). بعد حرف ما يتصل
  /// (مثل الواو بـ ٱلصَّلَوٰةَ والراء بـ إِسْرَٰٓءِيلَ والذال بـ ذَٰلِكَ) التطويل
  /// ما إله مكان، والموبايل يرسم بداله دائرة منقطة. مصحف المدينة نفسه ما بي
  /// تطويل هنا، فنشيله ونخلي الألف الصغيرة على حرفها.
  static List<TajweedPiece> _dropBadTatweel(List<TajweedPiece> pieces) {
    final out = <TajweedPiece>[];
    var prevBase = -1;
    for (final p in pieces) {
      final b = StringBuffer();
      final t = p.text;
      for (var i = 0; i < t.length; i++) {
        final c = t.codeUnitAt(i);
        if (c == 0x0640 && (prevBase == -1 || _nonJoining(prevBase))) {
          continue;
        }
        b.write(t[i]);
        if (!_isMark(c) && c != 0x0640) prevBase = c;
      }
      if (b.isNotEmpty) out.add(TajweedPiece(b.toString(), p.rule));
    }
    return out;
  }

  /// حماية ثانية: قطعة ملوّنة تبدي بحرف ما يتصل ويا علاماته بس (مثل «وٰ»)
  /// نخليها بلون الكلام اللي قبلها، حتى ماكو أي فاصل لون جوه هاي الكلمة.
  /// الألف الصغيرة تبقى بمكانها، بس بدون لون المدّ.
  static List<TajweedPiece> _noSplitAfterNonJoining(List<TajweedPiece> pieces) {
    final out = <TajweedPiece>[];
    for (final p in pieces) {
      final t = p.text;
      final runes = t.runes.toList();
      final onlyOneBase =
          runes.isNotEmpty &&
          _nonJoining(runes.first) &&
          runes.skip(1).every((c) => _isMark(c)) &&
          runes.skip(1).contains(0x0670);
      if (p.rule != null && onlyOneBase && out.isNotEmpty) {
        final prev = out.removeLast();
        out.add(TajweedPiece(prev.text + t, prev.rule));
        continue;
      }
      if (out.isNotEmpty && out.last.rule == p.rule) {
        final prev = out.removeLast();
        out.add(TajweedPiece(prev.text + t, p.rule));
        continue;
      }
      out.add(p);
    }
    return out;
  }

  /// علامة تتركّب على الحرف اللي قبلها (حركة، ألف صغيرة، مدّ، علامات المصحف)
  /// كل علامة تتركّب (\p{M}) وكل حرف خفي (\p{Cf} مثل ZWJ وCGJ):
  /// ما تقدر تبدي قطعة لوحدها، وإلا الشاشة ترسم دائرة منقطة
  static final _mark = RegExp(
    r'[\p{M}\p{Cf}\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]',
    unicode: true,
  );

  /// إذا قطعة ملوّنة تبدي بعلامة (مثل الألف الصغيرة بـ ٱلصَّلَوٰةَ)،
  /// الشاشة ترسمها على دائرة منقطة لأنها انفصلت عن حرفها.
  /// فنسحب الحرف (ويا علاماته) من القطعة اللي قبلها لهاي القطعة،
  /// حتى العلامة تبقى ويا حرفها دائماً. النص نفسه ما يتغير ولا حرف.
  static List<TajweedPiece> _keepMarksWithLetters(List<TajweedPiece> pieces) {
    final out = <TajweedPiece>[];
    for (final p in pieces) {
      var text = p.text;
      // «while» مو «if»: إذا القطعة اللي قبل كلها علامات، نرجع لورا أكثر
      while (out.isNotEmpty && _startsWithMark(text)) {
        final prev = out.removeLast();
        final t = prev.text;
        // آخر حرف أساسي بالقطعة اللي قبل، ويا كل العلامات اللي بعده
        var cut = t.length;
        while (cut > 0 && _isMark(t.codeUnitAt(cut - 1))) {
          cut--;
        }
        if (cut > 0) cut--;
        final head = t.substring(0, cut);
        text = t.substring(cut) + text;
        if (head.isNotEmpty) out.add(TajweedPiece(head, prev.rule));
      }
      out.add(TajweedPiece(text, p.rule));
    }
    return out;
  }

  static bool _isMark(int unit) => _mark.hasMatch(String.fromCharCode(unit));

  static bool _startsWithMark(String t) =>
      t.isNotEmpty && _mark.hasMatch(String.fromCharCode(t.runes.first));

  /// للفحص: هل اكو قطعة (غير الأولى) تبدي بعلامة أو حرف خفي؟
  static bool hasOrphanMark(List<TajweedPiece> pieces) {
    for (var i = 1; i < pieces.length; i++) {
      if (_startsWithMark(pieces[i].text)) return true;
    }
    return false;
  }

  /// يشيل البسملة (أول ٤ كلمات) من الآية الأولى بالسور
  static List<TajweedPiece> stripBasmala(List<TajweedPiece> pieces) {
    var spaces = 0;
    final out = <TajweedPiece>[];
    for (var p = 0; p < pieces.length; p++) {
      final t = pieces[p].text;
      if (spaces >= 4) {
        out.add(pieces[p]);
        continue;
      }
      for (var c = 0; c < t.length; c++) {
        if (t[c] == ' ') {
          spaces++;
          if (spaces == 4) {
            final rest = t.substring(c + 1);
            if (rest.isNotEmpty) out.add(TajweedPiece(rest, pieces[p].rule));
            break;
          }
        }
      }
    }
    return out;
  }

  /// حرف أساسي (مو علامة ولا فراغ ولا تطويل): الحروف العربية بس
  static bool _isLetter(int c) =>
      (c >= 0x0621 && c <= 0x063A) ||
      (c >= 0x0641 && c <= 0x064A) ||
      (c >= 0x0671 && c <= 0x06D3) ||
      c == 0x06D5;

  /// حروف متشابهة بالرسمين (ألف وصل/همزة، ياء/ألف مقصورة...) نعتبرها نفس الحرف
  static int _fold(int c) {
    if (c == 0x0671 ||
        c == 0x0622 ||
        c == 0x0623 ||
        c == 0x0625 ||
        c == 0x0627 ||
        c == 0x0672 ||
        c == 0x0673 ||
        c == 0x0675) {
      return 0x0627;
    }
    if (c == 0x0649 || c == 0x06CC) return 0x064A;
    if (c == 0x06C1) return 0x0647;
    return c;
  }

  /// ألوان التجويد على نص مصحف المدينة نفسه (نص مجمع الملك فهد).
  ///
  /// نص خدمة التجويد مكتوب بترميز ثاني (تطويل قبل الألف الصغيرة، علامات
  /// بغير ترتيب)، وخط مصحف المدينة يرسم بعض هاي الأماكن دائرة منقطة على
  /// الموبايل (ذَٰلِكَ، ٱلصَّلَوٰةَ). فهنا ناخذ بس «أي حرف عليه أي حكم» من
  /// نص التجويد، ونلوّن حروف نص المصحف نفسه، كل حرف ويا كل علاماته بلون
  /// واحد. فالنص المعروض هو نص المجمع حرفياً، وما اكو حد لون جوه حرف أبد.
  /// يرجّع null إذا الحروف ما تطابقت (فالآية تنعرض بدون ألوان، بأمان).
  static List<TajweedPiece>? onText(List<TajweedPiece> pieces, String target) {
    // ١. حروف نص التجويد ويا حكم كل حرف (الحكم اللي على علامة أو تطويل
    //    بعد الحرف يروح للحرف نفسه)
    final src = <int>[];
    final srcRule = <TajweedRule?>[];
    for (final p in pieces) {
      for (final c in p.text.runes) {
        if (_isLetter(c)) {
          src.add(_fold(c));
          srcRule.add(p.rule);
        } else if (p.rule != null && srcRule.isNotEmpty && c != 0x20) {
          srcRule[srcRule.length - 1] ??= p.rule;
        }
      }
    }
    // ٢. حروف نص المصحف، ووين يبدي كل حرف (ويا علاماته) بالنص
    final runes = target.runes.toList();
    final dst = <int>[];
    final dstAt = <int>[];
    for (var i = 0; i < runes.length; i++) {
      if (_isLetter(runes[i])) {
        dst.add(_fold(runes[i]));
        dstAt.add(i);
      }
    }
    if (src.isEmpty || dst.isEmpty) return null;
    // ٣. مطابقة الحرفين (أطول تسلسل مشترك)
    final n = src.length, m = dst.length;
    final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        dp[i][j] = src[i] == dst[j]
            ? dp[i + 1][j + 1] + 1
            : (dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
      }
    }
    // لازم تقريباً كل الحروف تتطابق، وإلا نرجع بدون ألوان
    if (dp[0][0] < m * 0.93 || dp[0][0] < n * 0.85) return null;
    final dstRule = List<TajweedRule?>.filled(m, null);
    var i = 0, j = 0;
    while (i < n && j < m) {
      if (src[i] == dst[j]) {
        dstRule[j] = srcRule[i];
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        i++;
      } else {
        j++;
      }
    }
    // ٤. القطع: كل حرف ويا علاماته (لحد الحرف الجاي) بلون حرفه
    final out = <TajweedPiece>[];
    void add(String t, TajweedRule? r) {
      if (t.isEmpty) return;
      if (out.isNotEmpty && out.last.rule == r) {
        final prev = out.removeLast();
        out.add(TajweedPiece(prev.text + t, r));
      } else {
        out.add(TajweedPiece(t, r));
      }
    }

    add(String.fromCharCodes(runes.sublist(0, dstAt.first)), null);
    for (var k = 0; k < m; k++) {
      final end = k + 1 < m ? dstAt[k + 1] : runes.length;
      // الفراغ وعلامة الوقف بعد الكلمة يبقون بدون لون
      var cut = end;
      final seg = runes.sublist(dstAt[k], end);
      final sp = seg.indexOf(0x20);
      if (sp > 0) cut = dstAt[k] + sp;
      add(String.fromCharCodes(runes.sublist(dstAt[k], cut)), dstRule[k]);
      add(String.fromCharCodes(runes.sublist(cut, end)), null);
    }
    return out;
  }

  /// القطع الجاهزة للعرض بالمصحف: إذا الخط «مصحف المدينة» الألوان تنحط على
  /// نص المجمع نفسه، وإذا ما تطابقت الآية تنعرض بدون ألوان. باقي الخطوط على
  /// نص التجويد مثل ما هو.
  static List<TajweedPiece> forDisplay(
    List<TajweedPiece> pieces,
    int surah,
    int ayah,
  ) {
    if (!QuranService.uthmaniOn) return pieces;
    final target = QuranService.display(surah, ayah, stripBasmala: true);
    return onText(pieces, target) ?? [TajweedPiece(target, null)];
  }

  /// النص بدون أي علامات (للمقارنة والاختبار)
  static String plain(List<TajweedPiece> pieces) =>
      pieces.map((p) => p.text).join();
}
