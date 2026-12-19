import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppPalette {
  const AppPalette({
    required this.accent,
    required this.scaffold,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.textHint,
    required this.error,
    required this.errorSoft,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
  });

  final Color accent;
  final Color scaffold;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color textHint;
  final Color error;
  final Color errorSoft;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;

  static const light = AppPalette(
    accent: AppColors.primary,
    scaffold: AppColors.scaffold,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    border: AppColors.border,
    text: AppColors.text,
    textMuted: AppColors.textMuted,
    textHint: AppColors.textHint,
    error: AppColors.error,
    errorSoft: AppColors.errorSoft,
    success: AppColors.success,
    successSoft: AppColors.successSoft,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoft,
  );

  static const dark = AppPalette(
    accent: Color(0xFFF87171),
    scaffold: Color(0xFF140D0E),
    surface: Color(0xFF1F1517),
    surfaceMuted: Color(0xFF2B1C1F),
    border: Color(0xFF3E272B),
    text: Color(0xFFFAF5F5),
    textMuted: Color(0xFFD6C7C7),
    textHint: Color(0xFF9C8989),
    error: Color(0xFFFCA5A5),
    errorSoft: Color(0xFF450A0A),
    success: Color(0xFF4ADE80),
    successSoft: Color(0xFF052E16),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF451A03),
  );
}

abstract final class AppTheme {
  static final light = _build(Brightness.light);
  static final dark = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final p = isDark ? AppPalette.dark : AppPalette.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
    ).copyWith(
      primary: p.accent,
      onPrimary: isDark ? p.scaffold : Colors.white,
      primaryContainer: p.surfaceMuted,
      onPrimaryContainer: p.text,
      secondary: p.accent,
      onSecondary: isDark ? p.scaffold : Colors.white,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.textMuted,
      surfaceContainerHighest: p.surfaceMuted,
      outline: p.border,
      outlineVariant: p.border,
      error: p.error,
      onError: isDark ? p.scaffold : Colors.white,
      errorContainer: p.errorSoft,
      onErrorContainer: p.error,
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: p.surfaceMuted,
      disabledForegroundColor: p.textHint,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
      shape: buttonShape,
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.scaffold,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      disabledColor: p.textHint,
      dividerColor: p.border,
      iconTheme: IconThemeData(color: p.textMuted),
      appBarTheme: AppBarTheme(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: p.text,
          letterSpacing: .3,
        ),
        iconTheme: IconThemeData(color: p.text),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceMuted,
        hintStyle: TextStyle(color: p.textHint),
        labelStyle: TextStyle(color: p.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: buttonStyle),
      filledButtonTheme: FilledButtonThemeData(style: buttonStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.accent,
          side: BorderSide(color: p.border),
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.snackBar,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
