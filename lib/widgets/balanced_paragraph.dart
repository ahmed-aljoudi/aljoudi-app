import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// علامة (رقم آية، علامة توقف) بقياس معروف، حتى نعرف عرضها قبل الرسم.
class SizedWidgetSpan extends WidgetSpan {
  SizedWidgetSpan({
    required this.size,
    required Widget child,
    super.alignment = PlaceholderAlignment.middle,
  }) : super(
         child: SizedBox(width: size.width, height: size.height, child: child),
       );

  final Size size;
}

/// فقرة مصحف مضبوطة الطرفين بدون فراغات كبيرة بين الكلمات.
///
/// أحمد ٣١ ك١: «القران اكو بي دائما فراغات بين الاسطر». السبب: الضبط العادي
/// (TextAlign.justify) يكسر الأسطر كلمة كلمة (أول ما ما توسع الكلمة ينزل)،
/// وبعدين يوزّع الباقي على مسافات السطر بس، فالسطر اللي بيه كلمات قليلة
/// تطلع بيه فراغات كبيرة. هنا نختار أماكن كسر الأسطر للفقرة كلها مرة وحدة
/// (مثل برامج الطباعة)، حتى يتقارب امتلاء الأسطر، وبعدين كل سطر ينضبط
/// للطرفين بتوسيع المسافات بالتساوي. النص نفسه ما يتغيّر ولا حرف.
///
/// ومن نفس الشغلة: رقم الآية ما يبدي بيه سطر (يبقى لاصق بآخر كلمة من آيته)،
/// وعلامة الحزب (۞) تبقى ويا الكلمة اللي بعدها.
class BalancedParagraph extends StatelessWidget {
  const BalancedParagraph({
    super.key,
    required this.spans,
    required this.style,
    this.textDirection = TextDirection.rtl,
  });

  /// قطع مسطّحة: TextSpan بلا أولاد، أو SizedWidgetSpan.
  final List<InlineSpan> spans;
  final TextStyle style;
  final TextDirection textDirection;

  static final Map<String, double> _widthCache = {};

  /// أحمد ١ ك٢ ٢٠٢٧ («بدون فراغات»، مع خط المجمع ٣٫٠): مثل برامج الطباعة،
  /// المسافة بين الكلمات تكدر تضيق شوية (لحد الربع) حتى كلمة تدخل بسطرها،
  /// بدل ما تنزل وتخلي السطر فاضي بفراغات كبيرة. الحروف نفسها ما تتغيّر.
  static const double shrink = 0.25;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final simple = spans.any(
          (s) =>
              (s is WidgetSpan && s is! SizedWidgetSpan) ||
              (s is TextSpan && (s.children?.isNotEmpty ?? false)),
        );
        if (!c.maxWidth.isFinite || simple) {
          return Text.rich(
            TextSpan(children: spans),
            textAlign: TextAlign.justify,
            textDirection: textDirection,
            style: style,
          );
        }
        final base = DefaultTextStyle.of(context).style.merge(style);
        final scaler = MediaQuery.textScalerOf(context);
        final locale = Localizations.maybeLocaleOf(context);
        final lines = layoutLines(
          units(spans),
          c.maxWidth,
          (pieces) => _measure(pieces, base, scaler, locale),
          _measure([const TextSpan(text: ' ')], base, scaler, locale),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final l in lines)
              _line(
                l,
                c.maxWidth,
                _measure(l.pieces, base, scaler, locale),
                _measure([const TextSpan(text: ' ')], base, scaler, locale),
              ),
          ],
        );
      },
    );
  }

  Widget _line(BalancedLine l, double width, double natural, double space) {
    // آخر سطر بالفقرة يبقى على طبيعته، مثل الضبط العادي. العرض يتقاس
    // للسطر كله مرة ثانية حتى يوصل للطرفين بالضبط.
    // المسافة اللي بعد رقم الآية مباشرة ما يوسّعها المحرّك (تنحسب ويا الرقم)،
    // فنحط قبلها رابط كلمات صفري العرض (U+2060) حتى تصير مسافة عادية تتوسّع.
    var spaces = 0;
    final pieces = <InlineSpan>[];
    InlineSpan? prev;
    for (final p in l.pieces) {
      var q = p;
      if (p is TextSpan) {
        final t = p.text ?? '';
        spaces += ' '.allMatches(t).length;
        if (prev is WidgetSpan && t.startsWith(' ')) q = _copy(p, '\u2060$t');
      }
      pieces.add(q);
      prev = p;
    }
    final extra = spaces <= 0 || (l.last && natural <= width)
        ? 0.0
        : math.max(-space * shrink, (width - natural - 0.5) / spaces);
    final text = Text.rich(
      TextSpan(
        style: extra == 0 ? null : TextStyle(wordSpacing: extra),
        children: pieces,
      ),
      textDirection: textDirection,
      textAlign: TextAlign.start,
      softWrap: false,
      maxLines: 1,
      overflow: TextOverflow.visible,
      style: style,
    );
    if (natural + extra * spaces > width) {
      // كلمة وحدة أعرض من السطر (خط كبير جدًا): تصغر شوية بدل ما تنقص
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: text,
      );
    }
    return text;
  }

  static double _measure(
    List<InlineSpan> pieces,
    TextStyle base,
    TextScaler scaler,
    Locale? locale,
  ) {
    final key = StringBuffer()
      ..write(base.fontFamily)
      ..write('|')
      ..write(base.fontSize)
      ..write('|')
      ..write(base.fontWeight?.value)
      ..write('|')
      ..write(scaler.scale(100))
      ..write('|');
    for (final p in pieces) {
      if (p is SizedWidgetSpan) {
        key.write('\u0000${p.size.width}x${p.size.height}\u0000');
      } else if (p is TextSpan) {
        key
          ..write(p.style?.fontWeight?.value ?? '')
          ..write(p.style?.fontSize ?? '')
          ..write('\u0001')
          ..write(p.text ?? '');
      }
    }
    final k = key.toString();
    final hit = _widthCache[k];
    if (hit != null) return hit;
    final tp = TextPainter(
      text: TextSpan(style: base, children: pieces),
      textDirection: TextDirection.rtl,
      textScaler: scaler,
      locale: locale,
    );
    final dims = [
      for (final p in pieces)
        if (p is SizedWidgetSpan)
          PlaceholderDimensions(size: p.size, alignment: p.alignment),
    ];
    if (dims.isNotEmpty) tp.setPlaceholderDimensions(dims);
    tp.layout();
    final w = tp.width;
    tp.dispose();
    if (_widthCache.length > 6000) _widthCache.clear();
    _widthCache[k] = w;
    return w;
  }

  /// يقسّم القطع إلى وحدات ما ينكسر السطر بداخلها، ويا المسافة اللي بعد كل
  /// وحدة (بنفس شكل مكانها، مثل لون التظليل).
  static List<BalancedUnit> units(List<InlineSpan> spans) {
    final words = <BalancedUnit>[];
    var cur = <InlineSpan>[];
    var curText = StringBuffer();
    void flush(TextSpan? sep) {
      if (cur.isEmpty) {
        // مسافتين ورا بعض: الثانية تنحسب ويا اللي قبلها
        if (sep != null && words.isNotEmpty && words.last.sep == null) {
          words.last.sep = sep;
        }
        return;
      }
      words.add(BalancedUnit(cur, curText.toString())..sep = sep);
      cur = <InlineSpan>[];
      curText = StringBuffer();
    }

    for (final s in spans) {
      if (s is SizedWidgetSpan) {
        if (cur.isEmpty && words.isNotEmpty) {
          // رقم الآية بعد مسافة: يلتصق بالكلمة اللي قبله
          final w = words.removeLast();
          cur = [...w.pieces, if (w.sep != null) w.sep!];
          curText = StringBuffer('${w.text} ');
        }
        cur.add(s);
        curText.write('\uFFFC');
        continue;
      }
      if (s is! TextSpan) continue;
      final t = s.text ?? '';
      var i = 0;
      while (i < t.length) {
        final sp = t.indexOf(' ', i);
        final end = sp < 0 ? t.length : sp;
        if (end > i) {
          cur.add(_copy(s, t.substring(i, end)));
          curText.write(t.substring(i, end));
        }
        if (sp < 0) break;
        flush(_copy(s, ' '));
        i = sp + 1;
      }
    }
    flush(null);

    // لصق: الرقم الكلاسيكي ﴿..﴾ ويا الكلمة قبله، و۞ ويا الكلمة بعده
    final out = <BalancedUnit>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (out.isNotEmpty && _attachBack(w.text)) {
        final prev = out.removeLast();
        out.add(prev.join(w));
        continue;
      }
      out.add(w);
    }
    final res = <BalancedUnit>[];
    for (var i = 0; i < out.length; i++) {
      var w = out[i];
      while (_attachForward(w.text) && i + 1 < out.length) {
        w = w.join(out[++i]);
      }
      res.add(w);
    }
    return res;
  }

  static bool _attachBack(String t) => t.startsWith('﴿') || t == '\uFFFC';

  static bool _attachForward(String t) {
    final s = t.trim();
    if (s.isEmpty) return false;
    // علامة الحزب أو أي رمز بلا حروف عربية ولا أرقام
    return !RegExp(
      r'[\u0621-\u064A\u0671-\u06D3\u0660-\u0669\uFFFC0-9a-zA-Z]',
    ).hasMatch(s);
  }

  static TextSpan _copy(TextSpan s, String text) => TextSpan(
    text: text,
    style: s.style,
    recognizer: s.recognizer,
    semanticsLabel: null,
    mouseCursor: s.mouseCursor,
    onEnter: s.onEnter,
    onExit: s.onExit,
  );

  /// يختار أماكن الكسر للفقرة كلها حتى يتقارب امتلاء الأسطر (أقل مجموع
  /// لمربّع التوسيع بكل مسافة)، وآخر سطر حر.
  static List<BalancedLine> layoutLines(
    List<BalancedUnit> units,
    double maxWidth,
    double Function(List<InlineSpan>) measure,
    double space,
  ) {
    final n = units.length;
    if (n == 0) return const [];
    final w = [for (final u in units) measure(u.pieces)];
    final inner = [for (final u in units) u.innerSpaces];
    final cost = List<double>.filled(n + 1, double.infinity);
    final from = List<int>.filled(n + 1, 0);
    cost[0] = 0;
    for (var j = 1; j <= n; j++) {
      // السطر من i إلى j-1
      var width = 0.0;
      var spaces = 0;
      for (var i = j - 1; i >= 0; i--) {
        width += w[i] + (i < j - 1 ? space : 0);
        spaces += inner[i] + (i < j - 1 ? 1 : 0);
        final squeeze = spaces * space * shrink;
        if (width > maxWidth + squeeze && i < j - 1) break;
        final last = j == n;
        double c;
        if (width > maxWidth + squeeze) {
          c = 1e9; // كلمة وحدة أعرض من السطر
        } else if (width > maxWidth) {
          // يدخل بتضييق المسافات: أغلى شوية من السطر المضبوط
          final per = (width - maxWidth) / spaces;
          c = 2 * per * per;
        } else if (last) {
          c = 0;
        } else {
          final slack = maxWidth - width;
          final per = spaces == 0 ? slack * 3 : slack / spaces;
          c = per * per;
        }
        final total = cost[i] + c;
        if (total < cost[j]) {
          cost[j] = total;
          from[j] = i;
        }
      }
    }
    final lines = <BalancedLine>[];
    var j = n;
    while (j > 0) {
      final i = from[j];
      final pieces = <InlineSpan>[];
      var width = 0.0;
      var spaces = 0;
      for (var x = i; x < j; x++) {
        pieces.addAll(units[x].pieces);
        width += w[x];
        spaces += inner[x];
        if (x < j - 1) {
          pieces.add(units[x].sep ?? const TextSpan(text: ' '));
          width += space;
          spaces++;
        }
      }
      lines.add(BalancedLine(pieces, width, spaces, j == n));
      j = i;
    }
    return lines.reversed.toList();
  }
}

class BalancedUnit {
  BalancedUnit(this.pieces, this.text);
  final List<InlineSpan> pieces;
  final String text;
  TextSpan? sep;

  int get innerSpaces => ' '.allMatches(text).length;

  BalancedUnit join(BalancedUnit next) {
    final u = BalancedUnit([
      ...pieces,
      sep ?? const TextSpan(text: ' '),
      ...next.pieces,
    ], '$text ${next.text}');
    u.sep = next.sep;
    return u;
  }
}

class BalancedLine {
  BalancedLine(this.pieces, this.width, this.spaces, this.last);
  final List<InlineSpan> pieces;
  final double width;
  final int spaces;
  final bool last;
}

// للاختبارات: يتأكد إن القطع ما تضيع ولا تتكرر
@visibleForTesting
String balancedPlainText(List<InlineSpan> pieces) =>
    pieces.map((p) => p is TextSpan ? (p.text ?? '') : '\uFFFC').join();
