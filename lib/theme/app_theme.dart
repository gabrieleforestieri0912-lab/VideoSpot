import 'package:flutter/material.dart';
import 'app_colors.dart';

/// App-wide Material theme. Built exclusively from the black+violet palette.
class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: AppColors.purple500,
      onPrimary: AppColors.white,
      secondary: AppColors.purple300,
      onSecondary: AppColors.pureBlack,
      tertiary: AppColors.purple400,
      onTertiary: AppColors.pureBlack,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.pureBlack,
      surfaceContainerLow: AppColors.deepVoid,
      surfaceContainer: AppColors.carbon,
      surfaceContainerHigh: AppColors.carbonLight,
      surfaceContainerHighest: AppColors.purple900,
      error: AppColors.errorPink,
      onError: AppColors.pureBlack,
      outline: AppColors.border,
      outlineVariant: AppColors.borderStrong,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.pureBlack,
      splashColor: AppColors.purple700.withValues(alpha: 0.25),
      highlightColor: AppColors.purple700.withValues(alpha: 0.12),
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.pureBlack,
        foregroundColor: AppColors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.white,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.purple300,
        inactiveTrackColor: AppColors.purple800,
        thumbColor: AppColors.purple100,
        overlayColor: Color(0x337400FF),
        trackHeight: 3,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.purple400
              : AppColors.purple800,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.purple100
              : AppColors.purple300,
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.carbon,
        titleTextStyle: TextStyle(
          color: AppColors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(color: AppColors.lavenderWhite),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.carbon,
        modalBackgroundColor: AppColors.carbon,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.purple800,
        contentTextStyle: TextStyle(color: AppColors.white),
        behavior: SnackBarBehavior.floating,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.carbonLight,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.textMuted),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.purple300, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.errorPink),
        ),
      ),
    );
  }
}
