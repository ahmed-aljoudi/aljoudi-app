import 'package:material_ui/material_ui.dart';
import '../widgets/app_bar.dart';

/// مجموعة ألوان يختارها المستخدم من الإعدادات. الافتراضية: "دافئ".
class AppPalette {
  final String id;
  final String nameAr;
  final String nameEn;
  final Color primary; // للأشرطة والأزرار (الكتابة البيضاء تبين عليه)
  final Color primaryDark; // نفسه بالوضع الليلي (أفتح شوية)
  final Color primaryMid;
  final Color primarySoft;
  final Color accent;
  final Color accentSoft;
  final Color pink;
  final Color pinkSoft;
  final Color cream; // خلفية الشاشات بالنهار
  final List<Color> gradient; // تدرّج العناوين
  /// خلفية وبطاقات خاصة بالوضع الليلي (للألوان الليلية)، وإلا الافتراضية.
  final Color? nightBg;
  final Color? nightSurface;

  /// من مجموعة الألوان الهادئة
  final bool calm;
  const AppPalette({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.primary,
    required this.primaryDark,
    required this.primaryMid,
    required this.primarySoft,
    required this.accent,
    required this.accentSoft,
    required this.pink,
    required this.pinkSoft,
    required this.cream,
    required this.gradient,
    this.nightBg,
    this.nightSurface,
    this.calm = false,
  });

  /// لون هادئ من ثلاث ألوان بس: الأساسي والمساعد والخلفية.
  /// الأساسي يتغمّق وحده لحد ما الكتابة البيضاء تبين عليه.
  factory AppPalette.calm(
    String id,
    String nameAr,
    String nameEn, {
    required int base,
    required int accent,
    required int cream,
    int? nightBg,
  }) {
    final b = Color(base);
    final a = Color(accent);
    final c = Color(cream);
    final night = nightBg == null ? null : Color(nightBg);
    final primary = ensureWhiteContrast(b, 4.5);
    return AppPalette(
      id: id,
      nameAr: nameAr,
      nameEn: nameEn,
      primary: primary,
      primaryDark: ensureWhiteContrast(
        Color.lerp(b, Colors.white, night == null ? .12 : .0)!,
        3.2,
      ),
      primaryMid: Color.lerp(b, Colors.white, .1)!,
      primarySoft: Color.lerp(b, Colors.white, .84)!,
      accent: a,
      accentSoft: Color.lerp(a, Colors.white, .72)!,
      pink: const Color(0xFFD8A7B1),
      pinkSoft: const Color(0xFFF8E9EC),
      cream: c,
      gradient: [
        Color.lerp(primary, Colors.black, .08)!,
        Color.lerp(b, Colors.white, .12)!,
        Color.lerp(a, Colors.white, .2)!,
      ],
      nightBg: night,
      nightSurface: night == null ? null : Color.lerp(night, Colors.white, .07),
      calm: true,
    );
  }

  /// نسخة فاتحة أو غامقة من نفس الألوان (اختيار المستخدم).
  AppPalette shaded(String shade) {
    if (shade == 'light') {
      Color l(Color c, double t) => Color.lerp(c, Colors.white, t)!;
      return AppPalette(
        id: id,
        nameAr: nameAr,
        nameEn: nameEn,
        primary: ensureWhiteContrast(l(primary, .22), 3.4),
        primaryDark: ensureWhiteContrast(l(primaryDark, .15), 3.0),
        primaryMid: l(primaryMid, .15),
        primarySoft: l(primarySoft, .35),
        accent: accent,
        accentSoft: l(accentSoft, .3),
        pink: pink,
        pinkSoft: pinkSoft,
        cream: l(cream, .4),
        gradient: [for (final c in gradient) l(c, .18)],
        nightBg: nightBg,
        nightSurface: nightSurface,
        calm: calm,
      );
    }
    if (shade == 'deep') {
      Color k(Color c, double t) => Color.lerp(c, Colors.black, t)!;
      return AppPalette(
        id: id,
        nameAr: nameAr,
        nameEn: nameEn,
        primary: k(primary, .22),
        primaryDark: k(primaryDark, .12),
        primaryMid: k(primaryMid, .18),
        primarySoft: Color.lerp(primarySoft, primary, .08)!,
        accent: k(accent, .08),
        accentSoft: accentSoft,
        pink: pink,
        pinkSoft: pinkSoft,
        cream: Color.lerp(cream, primary, .03)!,
        gradient: [for (final c in gradient) k(c, .16)],
        nightBg: nightBg,
        nightSurface: nightSurface,
        calm: calm,
      );
    }
    return this;
  }
}

/// نسبة التباين بين لونين (معيار WCAG).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// يغمّق اللون شوية شوية لحد ما الكتابة البيضاء تبين عليه بوضوح.
Color ensureWhiteContrast(Color c, double ratio) {
  var out = c;
  for (var i = 0; i < 40 && contrastRatio(out, Colors.white) < ratio; i++) {
    out = Color.lerp(out, Colors.black, .04)!;
  }
  return out;
}

/// كل مجموعات الألوان. أول وحدة هي الافتراضية.
/// حتى تضيف لون هادئ: زيد سطر بـ [_calmPalettes] (الأساسي والمساعد والخلفية بس).
final List<AppPalette> kPalettes = [..._classicPalettes, ..._calmPalettes];

/// الألوان الهادئة: ١٤ نهاري و٤ ليلي. كلها اختيارية من الإعدادات.
final List<AppPalette> _calmPalettes = [
  AppPalette.calm(
    'olive',
    'زيتوني هادئ',
    'Soft olive',
    base: 0xFF5F7A61,
    accent: 0xFFC9A96E,
    cream: 0xFFF6F3EC,
  ),
  AppPalette.calm(
    'green_gold',
    'أخضر وذهبي',
    'Green and gold',
    base: 0xFF2F5D50,
    accent: 0xFFC8A24A,
    cream: 0xFFFAF6EC,
  ),
  AppPalette.calm(
    'mint',
    'نعناعي',
    'Mint',
    base: 0xFF5E9A8A,
    accent: 0xFFE2C39A,
    cream: 0xFFF2F8F5,
  ),
  AppPalette.calm(
    'teal',
    'تركوازي هادئ',
    'Soft teal',
    base: 0xFF4E8C8A,
    accent: 0xFFD6B37E,
    cream: 0xFFEFF7F6,
  ),
  AppPalette.calm(
    'sky',
    'أزرق سماوي',
    'Sky blue',
    base: 0xFF5B86A8,
    accent: 0xFFD8B48A,
    cream: 0xFFF1F5F9,
  ),
  AppPalette.calm(
    'slate',
    'أزرق رمادي',
    'Slate',
    base: 0xFF5E6B78,
    accent: 0xFFB89F7A,
    cream: 0xFFF3F4F6,
  ),
  AppPalette.calm(
    'lavender',
    'خزامى',
    'Lavender',
    base: 0xFF8C7BAE,
    accent: 0xFFD7B98E,
    cream: 0xFFF6F3FA,
  ),
  AppPalette.calm(
    'mauve',
    'بنفسجي رمادي',
    'Mauve',
    base: 0xFF8E7184,
    accent: 0xFFCBA882,
    cream: 0xFFF8F3F6,
  ),
  AppPalette.calm(
    'dusty_rose',
    'وردي هادئ',
    'Dusty rose',
    base: 0xFFB07A84,
    accent: 0xFFD9B48F,
    cream: 0xFFFBF3F3,
  ),
  AppPalette.calm(
    'peach',
    'خوخي',
    'Peach',
    base: 0xFFC98B6B,
    accent: 0xFFE6C08F,
    cream: 0xFFFFF5EE,
  ),
  AppPalette.calm(
    'soft_orange',
    'برتقالي دافئ',
    'Soft orange',
    base: 0xFFC2874E,
    accent: 0xFFE3BE7E,
    cream: 0xFFFFF7EC,
  ),
  AppPalette.calm(
    'sand',
    'رملي',
    'Sand',
    base: 0xFFA08460,
    accent: 0xFFCDB58C,
    cream: 0xFFF8F3EA,
  ),
  AppPalette.calm(
    'soft_gold',
    'ذهبي هادئ',
    'Soft gold',
    base: 0xFFA98B52,
    accent: 0xFF7A6A4F,
    cream: 0xFFFBF7EE,
  ),
  AppPalette.calm(
    'coffee',
    'قهوة',
    'Coffee',
    base: 0xFF7A5C48,
    accent: 0xFFC9A27A,
    cream: 0xFFF7F1EB,
  ),
  AppPalette.calm(
    'night_blue',
    'ليلي أزرق',
    'Night blue',
    base: 0xFF8FA8D0,
    accent: 0xFFD4B47C,
    cream: 0xFFF1F4FA,
    nightBg: 0xFF141B2D,
  ),
  AppPalette.calm(
    'night_green',
    'ليلي أخضر',
    'Night green',
    base: 0xFF7FA89B,
    accent: 0xFFC9A96E,
    cream: 0xFFF2F7F5,
    nightBg: 0xFF151B19,
  ),
  AppPalette.calm(
    'night_violet',
    'ليلي بنفسجي',
    'Night violet',
    base: 0xFFA898C8,
    accent: 0xFFD2B58A,
    cream: 0xFFF6F4FA,
    nightBg: 0xFF1A1724,
  ),
  AppPalette.calm(
    'night_grey',
    'داكن رمادي',
    'Dark grey',
    base: 0xFF9AA6B2,
    accent: 0xFFC9A96E,
    cream: 0xFFF4F5F6,
    nightBg: 0xFF16181B,
  ),
];

const List<AppPalette> _classicPalettes = [
  AppPalette(
    id: 'warm',
    nameAr: 'دافئ (برتقالي وأصفر ووردي)',
    nameEn: 'Warm (orange, yellow, pink)',
    primary: Color(0xFFB4501A),
    primaryDark: Color(0xFFD46C30),
    primaryMid: Color(0xFFE07B39),
    primarySoft: Color(0xFFFDE8D7),
    accent: Color(0xFFF2B33D),
    accentSoft: Color(0xFFFCEBC4),
    pink: Color(0xFFEE9FB2),
    pinkSoft: Color(0xFFFCE6EC),
    cream: Color(0xFFFFF8F1),
    gradient: [Color(0xFFD9692B), Color(0xFFF2A93B), Color(0xFFEE9FB2)],
  ),
  AppPalette(
    id: 'rose',
    nameAr: 'وردي',
    nameEn: 'Rose',
    primary: Color(0xFFA8385A),
    primaryDark: Color(0xFFCC5C7D),
    primaryMid: Color(0xFFD9668A),
    primarySoft: Color(0xFFFCE4EC),
    accent: Color(0xFFF2B33D),
    accentSoft: Color(0xFFFCEBC4),
    pink: Color(0xFFEE9FB2),
    pinkSoft: Color(0xFFFCE6EC),
    cream: Color(0xFFFFF7F8),
    gradient: [Color(0xFFC2456B), Color(0xFFE98AA6), Color(0xFFF6C27A)],
  ),
  AppPalette(
    id: 'gold',
    nameAr: 'ذهبي',
    nameEn: 'Gold',
    primary: Color(0xFF8A5A00),
    primaryDark: Color(0xFFB37A1A),
    primaryMid: Color(0xFFC98A14),
    primarySoft: Color(0xFFFBEFD3),
    accent: Color(0xFFE8B84A),
    accentSoft: Color(0xFFFAEDC8),
    pink: Color(0xFFEE9FB2),
    pinkSoft: Color(0xFFFCE6EC),
    cream: Color(0xFFFFFAF0),
    gradient: [Color(0xFFA86A08), Color(0xFFE2A93A), Color(0xFFF4D58A)],
  ),
  AppPalette(
    id: 'green',
    nameAr: 'أخضر',
    nameEn: 'Green',
    primary: Color(0xFF1E6B4F),
    primaryDark: Color(0xFF3A8F6C),
    primaryMid: Color(0xFF3E9A74),
    primarySoft: Color(0xFFDDF0E6),
    accent: Color(0xFFD4A73A),
    accentSoft: Color(0xFFF6EBCF),
    pink: Color(0xFFEE9FB2),
    pinkSoft: Color(0xFFFCE6EC),
    cream: Color(0xFFF7FAF5),
    gradient: [Color(0xFF17543E), Color(0xFF2F8A63), Color(0xFFC9A646)],
  ),
  AppPalette(
    id: 'blue',
    nameAr: 'أزرق هادئ',
    nameEn: 'Calm blue',
    primary: Color(0xFF1F5F8B),
    primaryDark: Color(0xFF3D83B5),
    primaryMid: Color(0xFF3D8BC0),
    primarySoft: Color(0xFFDCEBF6),
    accent: Color(0xFFE9B649),
    accentSoft: Color(0xFFF8EBCB),
    pink: Color(0xFFEE9FB2),
    pinkSoft: Color(0xFFFCE6EC),
    cream: Color(0xFFF6F9FC),
    gradient: [Color(0xFF1B4F75), Color(0xFF3D8BC0), Color(0xFF8FC6E6)],
  ),
  AppPalette(
    id: 'violet',
    nameAr: 'بنفسجي',
    nameEn: 'Violet',
    primary: Color(0xFF6A3E91),
    primaryDark: Color(0xFF9060BA),
    primaryMid: Color(0xFF9466BE),
    primarySoft: Color(0xFFEDE3F6),
    accent: Color(0xFFE9B649),
    accentSoft: Color(0xFFF8EBCB),
    pink: Color(0xFFEE9FB2),
    pinkSoft: Color(0xFFFCE6EC),
    cream: Color(0xFFFAF7FC),
    gradient: [Color(0xFF5A3380), Color(0xFF9466BE), Color(0xFFE5A8C8)],
  ),
];

AppPalette paletteById(String id) => id == kCustomPaletteId
    ? customPalette(Color(AppTheme.customColor))
    : kPalettes.firstWhere((p) => p.id == id, orElse: () => kPalettes.first);

/// رقم مجموعة "لونك الخاص" اللي يختاره المستخدم من دائرة قوس قزح.
const String kCustomPaletteId = 'custom';

/// اللون اللي يرجعله زر «رجوع للأصلي».
const String kDefaultPaletteId = 'teal';

/// يبني مجموعة ألوان كاملة من لون واحد يختاره المستخدم.
/// الأساسي يتغمّق وحده لحد ما الكتابة البيضاء تبين عليه، والمساعد من نفس
/// العائلة بدرجة قريبة، والخلفية فاتحة جداً حتى الكتابة الغامقة تبين.
AppPalette customPalette(Color c) {
  final hsv = HSVColor.fromColor(c.withValues(alpha: 1));
  final accent = hsv
      .withHue((hsv.hue + 28) % 360)
      .withSaturation((hsv.saturation * .9).clamp(.25, 1.0))
      .withValue(hsv.value.clamp(.75, 1.0))
      .toColor();
  final cream = Color.lerp(c, Colors.white, .93)!;
  return AppPalette.calm(
    kCustomPaletteId,
    'لونك الخاص',
    'Your colour',
    base: c.withValues(alpha: 1).toARGB32(),
    accent: accent.toARGB32(),
    cream: cream.toARGB32(),
  );
}

/// لون كتابة يبين على أي خلفية: غامق على الفاتح، وفاتح على الغامق.
Color readableOn(Color bg) =>
    contrastRatio(bg, const Color(0xFF1F1A15)) >=
        contrastRatio(bg, const Color(0xFFFFFBF3))
    ? const Color(0xFF1F1A15)
    : const Color(0xFFFFFBF3);

/// ألوان الجودي: الافتراضية دافية ومريحة، برتقالي يميل للأصفر ولمسة وردي هادي.
/// المستخدم يقدر يختار مجموعة ثانية من الإعدادات ([kPalettes]).
class AppColors {
  AppColors._();

  /// الوضع الليلي لكل التطبيق. يتغيّر من [AppTheme.applyDark] بس.
  static bool dark = false;

  /// مجموعة الألوان الحالية. تتغيّر من [AppTheme.applyPalette] بس.
  static AppPalette palette = kPalettes.first;

  static const Color _defaultDarkBg = Color(0xFF17110D);

  /// ليلي أسود كامل (لشاشات AMOLED). يتغيّر من [AppTheme.applyDark] بس.
  static bool black = false;
  static Color get _darkBg =>
      black ? Colors.black : (palette.nightBg ?? _defaultDarkBg);
  static Color _mixDark(Color c, double t) => Color.lerp(_darkBg, c, t)!;

  // اللون الأساسي (للأشرطة والأزرار، والكتابة البيضاء تبين عليه)
  static Color get primary => dark ? palette.primaryDark : palette.primary;
  static Color get primaryMid => dark
      ? Color.lerp(palette.primaryMid, Colors.white, .12)!
      : palette.primaryMid;
  static Color get primarySoft =>
      dark ? _mixDark(palette.primaryDark, .2) : palette.primarySoft;
  // اللون المساعد
  static Color get accent => palette.accent;
  static Color get accentSoft =>
      dark ? _mixDark(palette.accent, .16) : palette.accentSoft;
  // وردي هادي
  static Color get pink => palette.pink;
  static Color get pinkSoft =>
      dark ? _mixDark(palette.pink, .16) : palette.pinkSoft;
  // خلفية الشاشات
  static Color get cream => dark ? _darkBg : palette.cream;
  // خلفية البطاقات والحقول والنوافذ
  static Color get surface => dark
      ? (black
            ? Color.lerp(const Color(0xFF121212), palette.primaryDark, .08)!
            : palette.nightSurface ?? const Color(0xFF241C17))
      : const Color(0xFFFFFFFF);
  // أبيض دائماً (للكتابة على الأشرطة والأزرار الملوّنة)
  static Color get white => const Color(0xFFFFFFFF);
  // كريمي فاتح دائماً (كتابة ثانوية على الخلفيات الملوّنة)
  static Color get onColorSoft => const Color(0xFFFCEBC4);
  static Color get text =>
      dark ? const Color(0xFFF3E6DC) : const Color(0xFF3A2418);
  static Color get textSoft =>
      dark ? const Color(0xFFC9B4A6) : const Color(0xFF6E5446);
  static Color get danger =>
      dark ? const Color(0xFFF2867E) : const Color(0xFFB3261E);

  /// تدرّج الألوان للعناوين
  static LinearGradient get warmGradient => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: dark
        ? [for (final c in palette.gradient) Color.lerp(c, Colors.black, .4)!]
        : palette.gradient,
  );
}

class AppTheme {
  AppTheme._();

  static const String uiFont = 'Tajawal';
  static const List<String> uiFallback = ['NotoNaskhArabic'];
  static const String duaFont = 'Amiri';

  /// خط القرآن المختار (يتغيّر من الإعدادات). الافتراضي مصحف المدينة.
  static String quranFont = 'UthmanicHafs3';

  /// خط المجمع ٣٫٠ ما بيه حرف «آ» (U+0622)، والنص العادي (الأذكار، القلب،
  /// الرئيسية) بيه. ما نعدّل الخط (رخصته)، فالحرف ياخذه من نفس خط المجمع
  /// الإصدار القديم، بنفس الرسم.
  static List<String>? get quranFallback =>
      quranFont == 'UthmanicHafs3' ? const ['UthmanicHafs'] : null;

  /// خطوط القرآن المتوفرة، كلها محفوظة داخل التطبيق (تشتغل بدون نت):
  /// خط مصحف المدينة لمجمع الملك فهد (مجاني بشرط ما ينباع ولا يتعدّل)،
  /// والباقي مجانية برخصة OFL.
  /// (المعرّف، اسم الخط، مفتاح الاسم الظاهر)
  static const List<(String, String, String)> quranFonts = [
    ('madinah', 'UthmanicHafs', 'qfont_madinah'),
    // خيار إضافي (أحمد ١ ك٢ ٢٠٢٧): نفس خط المجمع، الإصدار ٣٫٠
    ('madinah3', 'UthmanicHafs3', 'qfont_madinah3'),
    ('amiri_quran', 'AmiriQuran', 'qfont_amiri_quran'),
    ('amiri', 'Amiri', 'qfont_amiri'),
    ('scheherazade', 'ScheherazadeNew', 'qfont_scheherazade'),
    ('naskh', 'NotoNaskhArabic', 'qfont_naskh'),
    ('lateef', 'Lateef', 'qfont_lateef'),
    ('harmattan', 'Harmattan', 'qfont_harmattan'),
    ('kufi', 'NotoKufiArabic', 'qfont_kufi'),
    ('sans', 'NotoSansArabic', 'qfont_sans'),
  ];

  /// خط المصحف الافتراضي
  /// أحمد ١ ك٢ ٢٠٢٧ («اي الجديد أساسي، بس مفحوص»): خط المجمع ٣٫٠ هو الأساسي
  /// لكل من ما اختار خط بنفسه؛ القديم ٠٫١٨ والباقي خيارات.
  static const String defaultQuranFontId = 'madinah3';

  /// خط مصحف المدينة يحتاج النص بالرسم العثماني حتى يطلع مثل المطبوع
  static const String madinahFontId = 'madinah';

  /// خطوط المجمع (الإصدار القديم و٣٫٠) كلها تحتاج النص بالرسم العثماني
  static bool isUthmaniFont(String id) => id == 'madinah' || id == 'madinah3';

  static String quranFamilyFor(String id) => quranFonts
      .firstWhere(
        (f) => f.$1 == id,
        orElse: () => quranFonts.firstWhere((f) => f.$1 == defaultQuranFontId),
      )
      .$2;

  /// خط «أميري قرآن» يكتب الهمزة المكسورة على الياء أو الواو (ئِ ؤِ) تحت مع
  /// الكسرة مثل بعض المصاحف، فبالموبايل تبين مثل باء (طابركم، أوليك)،
  /// وعلامات الوقف اللي قبلها فراغ تطيح بمكان ثاني. هنا نصحح النص قبل
  /// الرسم بس: الياء بلا نقاط + كسرة + همزة فوگ (نفس الشكل المعتاد)،
  /// وعلامة الوقف تلتصق بالكلمة اللي قبلها. النص الأصلي ما يتغيّر
  /// (البحث والنسخ والتسميع يبقون عليه).
  static String qt(String text) =>
      quranFont == 'AmiriQuran' ? amiriQuranFix(text) : text;

  static final RegExp _yehHamzaKasra = RegExp(
    '([\u0626\u0624])([\u064B-\u0652]*[\u0650\u064D][\u064B-\u0652]*)',
  );
  static final RegExp _spaceWaqf = RegExp('(\\S) ([\u06D6-\u06DC])');

  static String amiriQuranFix(String text) => text
      .replaceAllMapped(
        _yehHamzaKasra,
        // الواو تحتاج فاصل (CGJ) حتى الخط ما يرجّع الهمزة تحت
        (m) => m[1] == '\u0626'
            ? '\u0649${m[2]}\u0654'
            : '\u0648${m[2]}\u034F\u0654',
      )
      .replaceAllMapped(_spaceWaqf, (m) => '${m[1]}${m[2]}');

  /// يغيّر خط القرآن. يرجّع true إذا تغيّر.
  static bool applyQuranFont(String id) {
    final family = quranFamilyFor(id);
    if (quranFont == family) return false;
    quranFont = family;
    return true;
  }

  /// خط Tajawal ما بيه حروف الكردية (ڕ ێ ۆ ڵ ە)، فللكردية نستعمل خط
  /// النظام (Noto) اللي يدعمها كاملة.
  /// خط تجوال ما بيه بعض الحروف (مثل ğ ş İ التركية، والكردية)، فاللغات
  /// الثانية تاخذ خط الجهاز
  static String? fontFor(String lang) =>
      lang == 'ar' || lang == 'en' ? uiFont : null;

  static String _paletteKey = '';

  /// لون "لونك الخاص" (ARGB). يُستعمل لما تكون المجموعة [kCustomPaletteId].
  static int customColor = 0xFF3F7F8C;

  /// يغيّر مجموعة ألوان التطبيق ودرجتها (light / mid / deep).
  /// يرجّع true إذا تغيّر شي.
  static bool applyPalette(String id, [String shade = 'mid', int? custom]) {
    if (custom != null && custom != 0) customColor = custom;
    final key = id == kCustomPaletteId
        ? '$id/$shade/$customColor'
        : '$id/$shade';
    if (key == _paletteKey) return false;
    _paletteKey = key;
    AppColors.palette = paletteById(id).shaded(shade);
    return true;
  }

  /// يغيّر شكل الواجهة: flat مسطّح، 3d مجسّم، soft ناعم بارز.
  static bool applyStyle(String style) {
    if (AppDeco.style == style) return false;
    AppDeco.style = const {'flat', '3d', 'soft', 'glass'}.contains(style)
        ? style
        : 'flat';
    return true;
  }

  /// يغيّر ألوان التطبيق كله لليلي أو النهاري. يرجّع true إذا تغيّر شي.
  static bool applyDark(bool dark, {bool black = false}) {
    if (AppColors.dark == dark && AppColors.black == black) return false;
    AppColors.dark = dark;
    AppColors.black = black;
    return true;
  }

  static ThemeData light({String? font = uiFont}) {
    final scheme = ColorScheme.fromSeed(
      brightness: AppColors.dark ? Brightness.dark : Brightness.light,
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      onPrimary: AppColors.white,
      secondary: AppColors.accent,
      onSecondary: AppColors.primary,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      error: AppColors.danger,
    );

    const base = TextTheme(
      displaySmall: TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
      headlineMedium: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
      headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      titleLarge: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: 21, fontWeight: FontWeight.w500),
      titleSmall: TextStyle(fontSize: 19, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontSize: 20, height: 1.6),
      bodyMedium: TextStyle(fontSize: 18, height: 1.6),
      bodySmall: TextStyle(fontSize: 16, height: 1.5),
      labelLarge: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
      labelMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: AppColors.dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      fontFamily: font,
      // تجوال ما بيه حرف ﷺ، فناخذه من نسخ (موجود بالتطبيق) بدل مربع فارغ
      fontFamilyFallback: font == null ? null : uiFallback,
      // الزجاجي: كل صفحة ترسم خلفيتها المتدرجة بنفسها (GlassBackdrop)
      scaffoldBackgroundColor: AppDeco.glass
          ? Colors.transparent
          : AppColors.cream,
      textTheme: base.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
        fontFamily: font,
        fontFamilyFallback: font == null ? null : uiFallback,
      ),
      // سهم الرجوع بارز (دائرة خفيفة وراه) حتى الكبار بالعمر يلكونه بسهولة
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => prominentBackIcon(context),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.white,
        ),
        iconTheme: IconThemeData(color: AppColors.accent, size: 28),
        actionsIconTheme: IconThemeData(color: AppColors.accent, size: 28),
      ),
      pageTransitionsTheme: AppDeco.glass
          ? const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: GlassPageTransitions(),
                TargetPlatform.iOS: GlassPageTransitions(),
                TargetPlatform.linux: GlassPageTransitions(),
                TargetPlatform.macOS: GlassPageTransitions(),
                TargetPlatform.windows: GlassPageTransitions(),
                TargetPlatform.fuchsia: GlassPageTransitions(),
              },
            )
          : null,
      cardTheme: CardThemeData(
        color: AppDeco.glass
            ? AppDeco.glassFill
            : AppDeco.soft
            ? AppColors.cream
            : AppColors.surface,
        elevation: switch (AppDeco.style) {
          '3d' => 5,
          'soft' => 4,
          'glass' => 0,
          _ => 1.5,
        },
        shadowColor: AppDeco.soft
            ? AppDeco.shadeOf(AppColors.cream, .5)
            : AppDeco.depth
            ? const Color(0x66000000)
            : null,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppDeco.soft || AppDeco.glass ? 22 : 18,
          ),
          side: AppDeco.glass
              ? BorderSide(color: AppDeco.glassEdge, width: 1.2)
              : AppDeco.soft
              ? BorderSide(color: AppDeco.lightOf(AppColors.cream), width: 1.2)
              : BorderSide(color: AppColors.accentSoft, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.primary,
        indicatorColor: AppColors.accent,
        height: 76,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 30,
            color: selected ? AppColors.primary : AppColors.white,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: font,
            fontSize: 15,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.accent : AppColors.white,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          minimumSize: const Size(64, 56),
          textStyle: TextStyle(
            fontFamily: font,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: AppColors.accent, width: 1.5),
          textStyle: TextStyle(
            fontFamily: font,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primary : null,
        ),
      ),
      dividerTheme: DividerThemeData(color: AppColors.accentSoft),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.primary,
        contentTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 18,
          color: AppColors.white,
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: AppColors.primary,
        ),
        contentTextStyle: TextStyle(
          fontFamily: font,
          fontSize: 19,
          color: AppColors.text,
          height: 1.5,
        ),
      ),
    );
  }
}

/// ألوان صفحة المصحف اللي يختار منها المستخدم
class MushafPalette {
  final String nameKey; // مفتاح الاسم بملف النصوص
  final Color background; // خلفية الشاشة
  final Color page; // لون الورقة
  final Color text; // لون الآيات
  final Color frame; // إطار الصفحة وأرقام الآيات
  final Color banner; // شريط اسم السورة
  final Color bannerText;
  const MushafPalette(
    this.nameKey, {
    required this.background,
    required this.page,
    required this.text,
    required this.frame,
    required this.banner,
    required this.bannerText,
  });
}

/// صفحة مصحف من لون يختاره المستخدم. الكتابة تصير غامقة أو فاتحة وحدها
/// حسب اللون، حتى الآيات تبين دائماً.
MushafPalette customMushafPalette(Color c) {
  final page = c.withValues(alpha: 1);
  final text = readableOn(page);
  final lightPage = text != const Color(0xFFFFFBF3);
  final hsv = HSVColor.fromColor(page);
  final banner = ensureWhiteContrast(
    hsv
        .withSaturation((hsv.saturation + .25).clamp(0.0, 1.0))
        .withValue((hsv.value * .7).clamp(0.0, 1.0))
        .toColor(),
    4.8,
  );
  return MushafPalette(
    'mushaf_color_custom',
    background: Color.lerp(page, lightPage ? Colors.black : Colors.white, .05)!,
    page: page,
    text: text,
    frame: lightPage
        ? Color.lerp(banner, page, .25)!
        : Color.lerp(page, Colors.white, .45)!,
    banner: banner,
    bannerText: const Color(0xFFFFFBF3),
  );
}

/// لون صفحة المصحف الأصلي: «عاجي هادئ» (أحمد ٣١ ك١: «اضبطة انته كرئيسية
/// ولي يريد يغير يغير»). اللي اختار لون قبل يبقى على اختياره.
const int kDefaultMushafColor = 4;

const List<MushafPalette> kMushafColors = [
  MushafPalette(
    'mushaf_color_white',
    background: Color(0xFFFFFDF6),
    page: Color(0xFFFFFFFF),
    text: Color(0xFF3A2418),
    frame: Color(0xFFF2B33D),
    banner: Color(0xFFB4501A),
    bannerText: Color(0xFFFCEBC4),
  ),
  MushafPalette(
    'mushaf_color_cream',
    background: Color(0xFFF7EBD6),
    page: Color(0xFFFFF4DF),
    text: Color(0xFF3A2418),
    frame: Color(0xFFD9692B),
    banner: Color(0xFF8C4A1E),
    bannerText: Color(0xFFFCEBC4),
  ),
  MushafPalette(
    'mushaf_color_pink',
    background: Color(0xFFFCE6EC),
    page: Color(0xFFFFF5F7),
    text: Color(0xFF3A2418),
    frame: Color(0xFFEE9FB2),
    banner: Color(0xFFB4501A),
    bannerText: Color(0xFFFFF5F7),
  ),
  MushafPalette(
    'mushaf_color_green',
    background: Color(0xFFE8F1E6),
    page: Color(0xFFF6FBF4),
    text: Color(0xFF22311F),
    frame: Color(0xFFC9A24A),
    banner: Color(0xFF3F6B3A),
    bannerText: Color(0xFFF3E3B4),
  ),
  // عاجي هادئ: ورقة كريمية فاتحة وخط غامق وزخرفة برونزية
  MushafPalette(
    'mushaf_color_ivory',
    background: Color(0xFFF8F2E6),
    page: Color(0xFFFCF7EE),
    text: Color(0xFF1F1A15),
    frame: Color(0xFF9A6A3A),
    banner: Color(0xFF8A6440),
    bannerText: Color(0xFFFCF7EE),
  ),
];

/// الوضع الليلي للمصحف: خلفية غامقة وخط فاتح يريّح العين
const MushafPalette kMushafNight = MushafPalette(
  'night_mode',
  background: Color(0xFF14100D),
  page: Color(0xFF1F1915),
  text: Color(0xFFEDE3D6),
  frame: Color(0xFF8A6A3A),
  banner: Color(0xFF3A2A1E),
  bannerText: Color(0xFFF2B33D),
);

/// زخرفة البطاقات والأزرار حسب شكل الواجهة اللي اختاره المستخدم:
/// مسطّح (الافتراضي)، مجسّم (عمق وضوء من فوق)، أو ناعم بارز (نيومورفك).
/// كل الأشكال تحافظ على وضوح الكتابة.
class AppDeco {
  AppDeco._();
  static String style = 'flat';
  static bool get soft => style == 'soft';
  static bool get depth => style == '3d';

  /// «زجاجي»: بطاقات شبه شفافة بإطار فاتح وتوهج ناعم فوق خلفية متدرجة.
  /// بدون تغبيش حي (BackdropFilter) حتى ما يثقل على الموبايلات الضعيفة.
  static bool get glass => style == 'glass';

  /// لون البطاقة الزجاجية: أبيض شفاف (مثل زجاج مغبّش) فوق خلفية ملوّنة،
  /// والكتابة تبقى واضحة لأن الخلفية ناعمة بلا تفاصيل
  static Color get glassFill => AppColors.dark
      ? Colors.white.withValues(alpha: .09)
      : Colors.white.withValues(alpha: .42);
  static Color get glassEdge =>
      Colors.white.withValues(alpha: AppColors.dark ? .22 : .85);
  static List<BoxShadow> get glassGlow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: AppColors.dark ? .30 : .10),
      blurRadius: 30,
      offset: const Offset(0, 14),
    ),
  ];

  /// لمعة الزجاج: أفتح من فوق اليسار وأشف من تحت اليمين
  static LinearGradient glassSheen({bool pressed = false}) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: AppColors.dark
        ? [
            Colors.white.withValues(alpha: pressed ? .07 : .16),
            Colors.white.withValues(alpha: pressed ? .03 : .05),
          ]
        : [
            Colors.white.withValues(alpha: pressed ? .45 : .66),
            Colors.white.withValues(alpha: pressed ? .18 : .26),
          ],
  );

  static Color lightOf(Color c) => AppColors.dark
      ? Color.lerp(c, Colors.white, .07)!
      : Color.lerp(c, Colors.white, .75)!;

  static Color shadeOf(Color c, [double t = .2]) =>
      Color.lerp(c, Colors.black, AppColors.dark ? .45 : t)!;

  /// ظلال البروز للشكل الناعم (ضوء من فوق اليسار وظل من تحت اليمين)
  static List<BoxShadow> softShadows(Color base, {double d = 6}) => [
    BoxShadow(
      color: lightOf(base).withValues(alpha: AppColors.dark ? .9 : .95),
      offset: Offset(-d * .8, -d * .8),
      blurRadius: d * 2,
    ),
    BoxShadow(
      color: shadeOf(base).withValues(alpha: AppColors.dark ? .8 : .55),
      offset: Offset(d * .8, d * .8),
      blurRadius: d * 2,
    ),
  ];

  /// بطاقة عادية (سطح فاتح)
  static BoxDecoration surface({double radius = 18, bool pressed = false}) {
    if (glass) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius + 4),
        gradient: glassSheen(pressed: pressed),
        border: Border.all(color: glassEdge, width: 1.4),
        boxShadow: pressed ? null : glassGlow,
      );
    }
    if (soft) {
      final base = AppColors.cream;
      return BoxDecoration(
        color: base,
        borderRadius: BorderRadius.circular(radius + 4),
        gradient: pressed
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [shadeOf(base, .08), lightOf(base)],
              )
            : null,
        boxShadow: pressed ? null : softShadows(base),
      );
    }
    if (depth) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(AppColors.surface, Colors.white, .5)!,
            Color.lerp(AppColors.surface, AppColors.primarySoft, .55)!,
          ],
        ),
        // حواف مدوّرة تحتاج لون حافة واحد، فالبروز يجي من التدرّج والظل
        border: Border.all(color: Colors.white.withValues(alpha: .55)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 14,
            offset: Offset(0, 7),
          ),
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      );
    }
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.accentSoft),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F000000),
          blurRadius: 3,
          offset: Offset(0, 1),
        ),
      ],
    );
  }

  /// بطاقة ملوّنة (مثل بطاقة الصلاة القادمة)، والكتابة عليها بيضاء
  static BoxDecoration colored({double radius = 22}) {
    final g = [AppColors.primary, AppColors.primaryMid];
    if (glass) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius + 4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          // زجاج ملوّن: لون الثيم بشفافية حتى تبين الألوان وراه
          colors: [g[1].withValues(alpha: .52), g[0].withValues(alpha: .70)],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: .6),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: g[0].withValues(alpha: .35),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      );
    }
    if (soft) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius + 4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(g[1], Colors.white, .08)!, g[0]],
        ),
        boxShadow: softShadows(AppColors.cream, d: 8),
      );
    }
    if (depth) {
      return BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(g[1], Colors.white, .12)!,
            g[0],
            shadeOf(g[0], .18),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: .28),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55000000),
            blurRadius: 18,
            offset: Offset(0, 9),
          ),
        ],
      );
    }
    return BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: g,
      ),
      border: Border.all(color: AppColors.accent, width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    );
  }

  /// خلفية الأيقونة داخل الزر (دائرة)
  static BoxDecoration iconBadge() {
    if (glass) {
      return BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: AppColors.dark ? .14 : .6),
        border: Border.all(color: glassEdge),
      );
    }
    if (soft) {
      final base = AppColors.cream;
      return BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [shadeOf(base, .07), lightOf(base)],
        ),
      );
    }
    if (depth) {
      return BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.3, -.4),
          colors: [
            Color.lerp(AppColors.primarySoft, Colors.white, .6)!,
            AppColors.primarySoft,
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      );
    }
    return BoxDecoration(shape: BoxShape.circle, color: AppColors.primarySoft);
  }
}

/// خلفية الثيم الزجاجي: تدرّج هادئ من ألوان الثيم وثلاث بقع ضوء ناعمة.
/// ترسم مرة وحدة بدون تغبيش حي، فخفيفة على الموبايل.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: const _GlassPainter(), child: child);
  }
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final base = AppColors.cream;
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, AppColors.primarySoft, .25)!,
            base,
            Color.lerp(base, AppColors.accentSoft, .45)!,
          ],
        ).createShader(r),
    );
    void glow(Offset c, double radius, Color color, double a) {
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: a),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }

    final w = size.width, h = size.height;
    // دوائر ملوّنة واضحة ورا الزجاج (مثل صور الثيمات الزجاجية)
    final k = AppColors.dark ? .75 : 1.0;
    // ألوان الثيم نفسها بس أزهى شوية حتى يبين الزجاج فوقها
    Color vivid(Color c) {
      final hsl = HSLColor.fromColor(c);
      return hsl
          .withSaturation((hsl.saturation + .35).clamp(0, .85))
          .withLightness(AppColors.dark ? .42 : .62)
          .toColor();
    }

    final rose = vivid(
      Color.lerp(AppColors.accent, const Color(0xFFE88AB0), .6)!,
    );
    glow(Offset(w * .95, h * .10), w * .75, vivid(AppColors.primary), .78 * k);
    glow(Offset(w * .02, h * .36), w * .70, vivid(AppColors.accent), .74 * k);
    glow(Offset(w * .90, h * .62), w * .60, rose, .62 * k);
    glow(
      Offset(w * .15, h * .92),
      w * .75,
      vivid(Color.lerp(AppColors.primary, AppColors.accent, .5)!),
      .68 * k,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) => true;
}

/// انتقال الصفحات بالثيم الزجاجي: نفس الانتقال العادي، وكل صفحة فوق خلفيتها
class GlassPageTransitions extends PageTransitionsBuilder {
  const GlassPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return const ZoomPageTransitionsBuilder().buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      GlassBackdrop(child: child),
    );
  }
}
