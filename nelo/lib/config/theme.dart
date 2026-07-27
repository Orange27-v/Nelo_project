import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nelo/config/constants.dart';

// --- CONSTANT COLORS ---
const Color kGrey100 = Color(0xFFF5F5F5);
const Color kGrey200 = Color(0xFFEEEEEE);
const Color kGrey400 = Color(0xFFBDBDBD);
const Color kPrimaryColor = Color(0xFF01AE66);
const Color kWhiteColor = Colors.white;

/// Accent for the BUSINESS side of the app.
///
/// Both sides share the brand green — business screens are distinguished by
/// their copy, structure and the "Business account" chip rather than by
/// colour. Kept as its own name so the merchant palette can diverge again
/// from one place if that changes.
const Color kBusinessAccent = kPrimaryColor;

class AppTheme {
  // --- PRIVATE TEXT STYLES (without color) ---
  static const TextStyle _displayLarge = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.5,
  );

  static const TextStyle _headlineLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle _headlineSmall = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
  );

  static const TextStyle _titleLarge = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle _titleMedium = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle _bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle _bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
  );

  static const TextStyle _labelLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle _labelMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle _labelSmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  // Shared text theme logic
  static TextTheme _buildTextTheme(TextTheme base, Color color) {
    final fontTheme = GoogleFonts.urbanistTextTheme(base);
    return fontTheme.copyWith(
      displayLarge:
          fontTheme.displayLarge?.merge(_displayLarge).copyWith(color: color),
      headlineLarge: fontTheme.headlineLarge
          ?.merge(_headlineLarge)
          .copyWith(color: color),
      headlineSmall: fontTheme.headlineSmall
          ?.merge(_headlineSmall)
          .copyWith(color: color),
      titleLarge:
          fontTheme.titleLarge?.merge(_titleLarge).copyWith(color: color),
      titleMedium:
          fontTheme.titleMedium?.merge(_titleMedium).copyWith(color: color),
      bodyLarge:
          fontTheme.bodyLarge?.merge(_bodyLarge).copyWith(color: color),
      bodyMedium:
          fontTheme.bodyMedium?.merge(_bodyMedium).copyWith(color: color),
      labelLarge:
          fontTheme.labelLarge?.merge(_labelLarge).copyWith(color: color),
      labelMedium:
          fontTheme.labelMedium?.merge(_labelMedium).copyWith(color: color),
      labelSmall:
          fontTheme.labelSmall?.merge(_labelSmall).copyWith(color: color),
    );
  }

  // --- LIGHT THEME ---
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: kPrimaryColor,
        primary: kPrimaryColor,
        surface: Colors.white,
        onSurface: Colors.black,
        secondary: kPrimaryColor.withValues(alpha: 0.8),
        outlineVariant: kGrey200,
      ),
      scaffoldBackgroundColor: kGrey100,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      textTheme: _buildTextTheme(ThemeData.light().textTheme, Colors.black),
      appBarTheme: const AppBarTheme(
        backgroundColor: kGrey100,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      // Full circle. Material 3 otherwise rounds a regular FAB to 16 and a
      // small one to 12, which is why they did not match; one theme shape
      // overrides the per-size defaults for all of them.
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        shape: CircleBorder(),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(kButtonHeight),
          elevation: 0,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: kGrey200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: kGrey200),
        ),
      ),
    );
  }

  // --- DARK THEME ---
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: kPrimaryColor,
        brightness: Brightness.dark,
        primary: kPrimaryColor,
        surface: const Color(0xFF1E1E1E),
        onSurface: Colors.white,
        secondary: kPrimaryColor.withValues(alpha: 0.8),
        outlineVariant: Colors.white12,
      ),
      scaffoldBackgroundColor: Colors.black,
      cardTheme: CardThemeData(
        color: const Color(0xFF1E1E1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      textTheme: _buildTextTheme(ThemeData.dark().textTheme, Colors.white),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // Full circle. Material 3 otherwise rounds a regular FAB to 16 and a
      // small one to 12, which is why they did not match; one theme shape
      // overrides the per-size defaults for all of them.
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        shape: CircleBorder(),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(kButtonHeight),
          elevation: 0,
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        filled: true,
        fillColor: const Color(0xFF1E1E1E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.white12),
        ),
      ),
    );
  }
}

// The AppTextStyles class is no longer needed,
// as these styles are now part of the main ThemeData.
