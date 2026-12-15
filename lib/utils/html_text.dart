/// يحوّل HTML بسيط لنص عادي مرتب (للكتب والتفاسير اللي تجي من النت).
class HtmlText {
  HtmlText._();

  static final _drop = RegExp(
    r'<(script|style|sup)[^>]*>[\s\S]*?</\1>',
    caseSensitive: false,
  );
  static final _comments = RegExp(r'<!--[\s\S]*?-->');
  static final _breaks = RegExp(
    r'<br\s*/?>|</(p|div|h[1-6]|li|tr|blockquote|dd|dt)>',
    caseSensitive: false,
  );
  static final _tags = RegExp(r'<[^>]+>');
  static final _spaces = RegExp(r'[ \t ]+');
  static final _blank = RegExp(r'\n\s*\n(\s*\n)+');
  static final _numEntity = RegExp(r'&#(x?)([0-9a-fA-F]+);');

  static const _named = {
    '&nbsp;': ' ',
    '&amp;': '&',
    '&lt;': '<',
    '&gt;': '>',
    '&quot;': '"',
    '&#39;': "'",
    '&apos;': "'",
    '&laquo;': '«',
    '&raquo;': '»',
    '&zwnj;': '‌',
    '&zwj;': '‍',
    '&rlm;': '‏',
    '&lrm;': '‎',
  };

  static String decode(String s) {
    var out = s.replaceAllMapped(_numEntity, (m) {
      final code = int.tryParse(m[2]!, radix: m[1]!.isEmpty ? 10 : 16);
      if (code == null || code < 1 || code > 0x10FFFF) return '';
      return String.fromCharCode(code);
    });
    _named.forEach((k, v) => out = out.replaceAll(k, v));
    return out;
  }

  static String toText(String html) {
    if (!html.contains('<') && !html.contains('&')) return html.trim();
    var s = html.replaceAll(_comments, '').replaceAll(_drop, '');
    s = s.replaceAll(_breaks, '\n').replaceAll(_tags, '');
    s = decode(s);
    final lines = s
        .split('\n')
        .map((l) => l.replaceAll(_spaces, ' ').trim())
        .join('\n');
    return lines.replaceAll(_blank, '\n\n').trim();
  }
}
