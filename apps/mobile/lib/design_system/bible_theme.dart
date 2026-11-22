import 'package:material_ui/material_ui.dart';

/// Tokens from the planning palette. Contrast is checked in tests.
abstract final class BibleColors {
  static const background = Color(0xFFF7F4ED);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF29263D);
  static const muted = Color(0xFF625F73);
  static const primary = Color(0xFF146B60);
  static const primarySoft = Color(0xFFE4F1EC);
  static const accent = Color(0xFFE0A747);
  static const success = Color(0xFF176746);
  static const error = Color(0xFFB23A48);
  static const border = Color(0xFFDDD8E5);
}

ThemeData bibleTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: BibleColors.background,
    colorScheme: const ColorScheme.light(
      primary: BibleColors.primary,
      onPrimary: BibleColors.surface,
      surface: BibleColors.surface,
      onSurface: BibleColors.ink,
      error: BibleColors.error,
      onError: BibleColors.surface,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: BibleColors.ink,
      displayColor: BibleColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: BibleColors.background,
      foregroundColor: BibleColors.ink,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      color: BibleColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
        side: BorderSide(color: BibleColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: BibleColors.primary,
        foregroundColor: BibleColors.surface,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: BibleColors.primary,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        side: const BorderSide(color: BibleColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: BibleColors.primary,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

const scriptureStyle = TextStyle(fontSize: 20, height: 1.5, color: BibleColors.ink);
