import 'package:material_ui/material_ui.dart';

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
  });
}

/// كل مجموعات الألوان. أول وحدة هي الافتراضية.
/// حتى تضيف مجموعة: انسخ وحدة وغيّر ألوانها (تأكد الكتابة البيضاء تبين على primary).
const List<AppPalette> kPalettes = [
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

AppPalette paletteById(String id) =>
    kPalettes.firstWhere((p) => p.id == id, orElse: () => kPalettes.first);

/// ألوان الجودي: الافتراضية دافية ومريحة، برتقالي يميل للأصفر ولمسة وردي هادي.
/// المستخدم يقدر يختار مجموعة ثانية من الإعدادات ([kPalettes]).
class AppColors {
  AppColors._();

  /// الوضع الليلي لكل التطبيق. يتغيّر من [AppTheme.applyDark] بس.
  static bool dark = false;

  /// مجموعة الألوان الحالية. تتغيّر من [AppTheme.applyPalette] بس.
  static AppPalette palette = kPalettes.first;

  static const Color _darkBg = Color(0xFF17110D);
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
  static Color get surface =>
      dark ? const Color(0xFF241C17) : const Color(0xFFFFFFFF);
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
  static const String duaFont = 'Amiri';
  static const String quranFont = 'AmiriQuran';

  /// خط Tajawal ما بيه حروف الكردية (ڕ ێ ۆ ڵ ە)، فللكردية نستعمل خط
  /// النظام (Noto) اللي يدعمها كاملة.
  /// خط تجوال ما بيه بعض الحروف (مثل ğ ş İ التركية، والكردية)، فاللغات
  /// الثانية تاخذ خط الجهاز
  static String? fontFor(String lang) =>
      lang == 'ar' || lang == 'en' ? uiFont : null;

  /// يغيّر مجموعة ألوان التطبيق. يرجّع true إذا تغيّر شي.
  static bool applyPalette(String id) {
    final p = paletteById(id);
    if (identical(AppColors.palette, p)) return false;
    AppColors.palette = p;
    return true;
  }

  /// يغيّر ألوان التطبيق كله لليلي أو النهاري. يرجّع true إذا تغيّر شي.
  static bool applyDark(bool dark) {
    if (AppColors.dark == dark) return false;
    AppColors.dark = dark;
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
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: base.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
        fontFamily: font,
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
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 1.5,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.accentSoft, width: 1),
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
