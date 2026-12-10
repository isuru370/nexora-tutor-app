import 'package:material_ui/material_ui.dart';

/// Nexora brand colours (from the NexoraIT logo), same as the web panel.
class AppColors {
  AppColors._();

  static const navy = Color(0xFF13334C);
  static const navyMid = Color(0xFF2A5677);
  static const navyLight = Color(0xFFEEF3F7);

  static const cyan = Color(0xFF36C3D7);
  static const cyanDark = Color(0xFF1D87A2);
  static const cyanLight = Color(0xFFCFF4F9);

  static const background = Color(0xFFF7FAFC);
  static const border = Color(0xFFD5E1EA);
  static const muted = Color(0xFF5B7489);
  static const danger = Color(0xFFDC2626);
  static const success = Color(0xFF059669);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.cyan,
      surface: Colors.white,
      error: AppColors.danger,
    );

    final radius = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
        titleMedium: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy),
        bodyMedium: TextStyle(color: AppColors.navy),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: AppColors.cyan, width: 2)),
        errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: AppColors.danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: AppColors.danger, width: 2)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.cyanDark),
      ),
    );
  }
}
