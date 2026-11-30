import 'package:flutter/material.dart';

/// Warna dari `static/css/style.css` (:root) di website Bakara.
class BakaraColors {
  BakaraColors._();

  static const primary = Color(0xFF1E3A5F);
  static const secondary = Color(0xFF5B7EA6);
  static const bg = Color(0xFFF7F9FC);
  static const surface = Color(0xFFFFFFFF);
  static const accentGold = Color(0xFFFFC445);
  static const accentGoldHover = Color(0xFFE6B03E);
  static const accentLight = Color(0xFFFFF7E0);
  static const success = Color(0xFF2E7D32);
  static const error = Color(0xFFE57373);
  static const border = Color(0xFFE2E8F0);
}

/// Font sama dengan web: Plus Jakarta Sans (judul) dan Inter (isi).
class BakaraFonts {
  BakaraFonts._();

  static const heading = 'PlusJakartaSans';
  static const body = 'Inter';
}

ThemeData buildBakaraTheme() {
  const radiusMd = BorderRadius.all(Radius.circular(12));
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: radiusMd,
        borderSide: BorderSide(color: color, width: 1.5),
      );

  final base = ThemeData(
    useMaterial3: true,
    fontFamily: BakaraFonts.body,
    colorScheme: ColorScheme.fromSeed(
      seedColor: BakaraColors.primary,
      primary: BakaraColors.primary,
      secondary: BakaraColors.secondary,
      surface: BakaraColors.surface,
      error: BakaraColors.error,
    ),
    scaffoldBackgroundColor: BakaraColors.bg,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: BakaraColors.primary,
      displayColor: BakaraColors.primary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: BakaraColors.surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: BakaraColors.primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: BakaraColors.border)),
    ),
    // .form-group input / select
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: BakaraColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: const TextStyle(color: Color(0xFF9AA5B4), fontSize: 15),
      border: border(BakaraColors.border),
      enabledBorder: border(BakaraColors.border),
      focusedBorder: border(BakaraColors.secondary),
      errorBorder: border(BakaraColors.error),
      focusedErrorBorder: border(BakaraColors.error),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
