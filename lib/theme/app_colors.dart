import 'package:flutter/material.dart';

/// Pure black + purple-only palette.
///
/// Every colour used anywhere in the app MUST come from here so we keep the
/// "solo nero e sfumature di viola" design directive.
class AppColors {
  AppColors._();

  // --- Base ---
  static const Color pureBlack = Color(0xFF000000);
  static const Color obsidian = Color(0xFF08000F); // slightly lifted black
  static const Color deepVoid = Color(0xFF0D0024); // original primary950
  static const Color carbon = Color(0xFF140033); // primary900
  static const Color carbonLight = Color(0xFF1A0040);

  // --- Purple scale (dark → light) ---
  static const Color purple950 = Color(0xFF0D0024);
  static const Color purple900 = Color(0xFF140033);
  static const Color purple800 = Color(0xFF2C0066);
  static const Color purple700 = Color(0xFF440099);
  static const Color purple600 = Color(0xFF5C00CC);
  static const Color purple500 = Color(0xFF7400FF); // primary accent
  static const Color purple400 = Color(0xFF882EFF);
  static const Color purple300 = Color(0xFF9C5CFF);
  static const Color purple200 = Color(0xFFB78AFF);
  static const Color purple150 = Color(0xFFD1B8FF);
  static const Color purple100 = Color(0xFFDBC4FF);
  static const Color purple50 = Color(0xFFEFE5FF);

  // --- Whites within the purple family (for text on dark) ---
  static const Color white = Color(0xFFFFFFFF);
  static const Color lavenderWhite = Color(0xFFF4ECFF); // soft tinted white

  // --- Functional-ish aliases (still in purple/pink spectrum) ---
  static const Color errorPink = Color(0xFFFF4D8A); // pink-purple for errors
  static const Color successViolet = Color(0xFFB14CFF);
  static const Color warning = Color(0xFFEE88FF);

  // --- Semantic aliases ---
  static const Color background = pureBlack;
  static const Color surface = deepVoid;
  static const Color surfaceElevated = carbon;
  static const Color surfaceHigher = carbonLight;
  static const Color primary = purple500;
  static const Color primaryAccent = purple400;
  static const Color primarySoft = purple300;
  static const Color textPrimary = white;
  static const Color textSecondary = lavenderWhite;
  static const Color textMuted = purple200;
  static const Color textDim = purple150;
  static const Color border = purple800;
  static const Color borderStrong = purple700;
}
