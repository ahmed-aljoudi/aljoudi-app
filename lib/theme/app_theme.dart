import 'package:material_ui/material_ui.dart';

/// ألوان الجودي: أخضر غامق، ذهبي، أبيض
class AppColors {
  AppColors._();
  static const Color green = Color(0xFF0B3D2E);
  static const Color greenMid = Color(0xFF145A41);
  static const Color greenLight = Color(0xFFE3EFE8);
  static const Color gold = Color(0xFFC9A227);
  static const Color goldLight = Color(0xFFF3E6B8);
  static const Color cream = Color(0xFFFBF8EF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF1B2A24);
  static const Color textSoft = Color(0xFF4A5A52);
  static const Color danger = Color(0xFFB3261E);
}

class AppTheme {
  AppTheme._();

  static const String uiFont = 'Tajawal';
  static const String duaFont = 'Amiri';
  static const String quranFont = 'AmiriQuran';

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.green,
      primary: AppColors.green,
      onPrimary: AppColors.white,
      secondary: AppColors.gold,
      onSecondary: AppColors.green,
      surface: AppColors.white,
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
      colorScheme: scheme,
      fontFamily: uiFont,
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: base.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
        fontFamily: uiFont,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.green,
        foregroundColor: AppColors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: uiFont,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.white,
        ),
        iconTheme: IconThemeData(color: AppColors.gold, size: 28),
        actionsIconTheme: IconThemeData(color: AppColors.gold, size: 28),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 1.5,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.goldLight, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.green,
        indicatorColor: AppColors.gold,
        height: 76,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 30,
            color: selected ? AppColors.green : AppColors.white,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: uiFont,
            fontSize: 15,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.gold : AppColors.white,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.green,
          foregroundColor: AppColors.white,
          minimumSize: const Size(64, 56),
          textStyle: const TextStyle(
            fontFamily: uiFont,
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
          foregroundColor: AppColors.green,
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: AppColors.gold, width: 1.5),
          textStyle: const TextStyle(
            fontFamily: uiFont,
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
          (s) => s.contains(WidgetState.selected) ? AppColors.gold : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.green : null,
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.goldLight),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.green,
        contentTextStyle: TextStyle(
          fontFamily: uiFont,
          fontSize: 18,
          color: AppColors.white,
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 23,
          fontWeight: FontWeight.w700,
          color: AppColors.green,
        ),
        contentTextStyle: const TextStyle(
          fontFamily: uiFont,
          fontSize: 19,
          color: AppColors.text,
          height: 1.5,
        ),
      ),
    );
  }
}
