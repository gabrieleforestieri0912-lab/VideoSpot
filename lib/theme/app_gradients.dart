import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Reusable LinearGradient tokens used across the entire app.
class AppGradients {
  AppGradients._();

  /// Full-screen background: vertical deep black to faint violet.
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.pureBlack,
      AppColors.deepVoid,
      AppColors.carbon,
    ],
    stops: [0.0, 0.55, 1.0],
  );

  /// Diagonal magical glow: violet bloom on the bottom-right corner.
  static const LinearGradient ambient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.pureBlack,
      AppColors.deepVoid,
      AppColors.purple900,
      AppColors.purple800,
    ],
    stops: [0.0, 0.4, 0.75, 1.0],
  );

  /// Auth-screen glow: violet light bursting from the top.
  static const LinearGradient authGlow = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.purple700,
      AppColors.purple900,
      AppColors.pureBlack,
    ],
    stops: [0.0, 0.45, 1.0],
  );

  /// Primary action button: vivid violet horizontal sheen.
  static const LinearGradient primaryButton = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      AppColors.purple700,
      AppColors.purple500,
      AppColors.purple400,
    ],
  );

  /// Vip / premium chip gradient (highlights).
  static const LinearGradient premium = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.purple400,
      AppColors.purple200,
      AppColors.purple100,
    ],
  );

  /// Subtle card surface lift.
  static const LinearGradient cardLift = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.carbonLight,
      AppColors.purple900,
    ],
  );

  /// Favourite (heart) glow.
  static const LinearGradient favorite = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.warning,
      AppColors.purple400,
    ],
  );
}
