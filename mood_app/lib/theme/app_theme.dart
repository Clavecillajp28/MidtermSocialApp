// ─────────────────────────────────────────────────────────────
// lib/theme/app_theme.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ═══════════════════════════════════════════════════════════
// DESIGN TOKENS
// ═══════════════════════════════════════════════════════════

class AppSpacing {
  AppSpacing._();
  static const double xs   = 4;
  static const double sm   = 8;
  static const double md   = 12;
  static const double lg   = 16;
  static const double xl   = 20;
  static const double xxl  = 24;
  static const double xxxl = 32;
  static const double huge = 48;
}

class AppRadius {
  AppRadius._();
  static const double xs     = 6;
  static const double sm     = 8;
  static const double md     = 12;
  static const double lg     = 16;
  static const double xl     = 20;
  static const double xxl    = 24;
  static const double card   = 18;
  static const double button = 14;
  static const double input  = 13;
  static const double full   = 999;
}

class AppShadow {
  AppShadow._();

  static List<BoxShadow> get xs => [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 6,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get sm => [
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get md => [
    BoxShadow(
      color: Colors.black.withOpacity(0.08),
      blurRadius: 20,
      offset: const Offset(0, 4),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 6,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get lg => [
    BoxShadow(
      color: Colors.black.withOpacity(0.12),
      blurRadius: 32,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 12,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get card => [
    BoxShadow(
      color: Colors.black.withOpacity(0.055),
      blurRadius: 14,
      offset: const Offset(0, 3),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.025),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> get nav => [
    BoxShadow(
      color: Colors.black.withOpacity(0.10),
      blurRadius: 20,
      offset: const Offset(0, -4),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 6,
      offset: const Offset(0, -1),
    ),
  ];

  static List<BoxShadow> primaryGlow(Color color) => [
    BoxShadow(
      color: color.withOpacity(0.30),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];
}

// ═══════════════════════════════════════════════════════════
// MAIN THEME CLASS
// ═══════════════════════════════════════════════════════════

class AppTheme {
  // ── Brand Gradient ───────────────────────────────────────
  static const Color primaryStart = Color(0xFF8B5CF6);
  static const Color primaryEnd   = Color(0xFFEC4899);
  static const Color primaryMid   = Color(0xFFB44FE8);

  // ── Mood Colors ──────────────────────────────────────────
  static const Color happyColor      = Color(0xFFF59E0B);
  static const Color rantColor       = Color(0xFFEF4444);
  static const Color motivationColor = Color(0xFF8B5CF6);

  // ── Light Palette ─────────────────────────────────────────
  static const Color background  = Color(0xFFF8F7FF);
  static const Color cardColor   = Colors.white;
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecond  = Color(0xFF6B7280);
  static const Color inputFill   = Color(0xFFF3F4F6);
  static const Color borderColor = Color(0xFFE5E7EB);

  // ── Dark Palette ──────────────────────────────────────────
  static const Color darkBackground  = Color(0xFF0D0D1A);
  static const Color darkCard        = Color(0xFF18182E);
  static const Color darkCardElevated= Color(0xFF20203A);
  static const Color darkTextPrimary = Color(0xFFF1F0FF);
  static const Color darkTextSecond  = Color(0xFF9CA3AF);
  static const Color darkInputFill   = Color(0xFF252540);
  static const Color darkBorder      = Color(0xFF2A2A48);

  // ── Gradients ─────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryStart, primaryEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient primaryGradientDiag = LinearGradient(
    colors: [primaryStart, primaryEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFFEEE8FF), Color(0xFFFCE4F0), Color(0xFFF8F7FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
  );

  static const LinearGradient darkBackgroundGradient = LinearGradient(
    colors: [Color(0xFF150D2E), Color(0xFF1A1030), Color(0xFF0D0D1A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.4, 1.0],
  );

  // ── Light ThemeData ───────────────────────────────────────
  static ThemeData get lightTheme {
    final base = ThemeData(brightness: Brightness.light);
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      cardColor: cardColor,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryStart,
        brightness: Brightness.light,
      ).copyWith(
        primary: primaryStart,
        secondary: primaryEnd,
        surface: cardColor,
        background: background,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).copyWith(
        displayLarge:  GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.bold,   color: textPrimary, height: 1.2),
        displayMedium: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold,   color: textPrimary, height: 1.2),
        headlineLarge: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold,   color: textPrimary, height: 1.3),
        headlineMedium:GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600,   color: textPrimary, height: 1.3),
        titleLarge:    GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600,   color: textPrimary, height: 1.4),
        titleMedium:   GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600,   color: textPrimary, height: 1.4),
        bodyLarge:     GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.normal, color: textPrimary, height: 1.6),
        bodyMedium:    GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.normal, color: textPrimary, height: 1.5),
        bodySmall:     GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.normal, color: textSecond,  height: 1.5),
        labelLarge:    GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600,   color: textPrimary),
        labelMedium:   GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500,   color: textSecond),
        labelSmall:    GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500,   color: textSecond),
      ),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          fontFamily: 'Poppins',
        ),
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: borderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: primaryStart, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: rantColor, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: rantColor, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textSecond, fontSize: 14),
        prefixIconColor: textSecond,
        suffixIconColor: textSecond,
      ),
      dividerTheme: const DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: inputFill,
        selectedColor: primaryStart.withOpacity(0.15),
        labelStyle: const TextStyle(
            fontSize: 13, fontFamily: 'Poppins', fontWeight: FontWeight.w500),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.full)),
      ),
    );
  }

  // ── Dark ThemeData ────────────────────────────────────────
  static ThemeData get darkTheme {
    final base = ThemeData(brightness: Brightness.dark);
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      cardColor: darkCard,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryStart,
        brightness: Brightness.dark,
      ).copyWith(
        primary: primaryStart,
        secondary: primaryEnd,
        surface: darkCard,
        background: darkBackground,
        onSurface: darkTextPrimary,
      ),
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme).copyWith(
        displayLarge:  GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.bold,   color: darkTextPrimary, height: 1.2),
        displayMedium: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold,   color: darkTextPrimary, height: 1.2),
        headlineLarge: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold,   color: darkTextPrimary, height: 1.3),
        headlineMedium:GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600,   color: darkTextPrimary, height: 1.3),
        titleLarge:    GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600,   color: darkTextPrimary, height: 1.4),
        titleMedium:   GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600,   color: darkTextPrimary, height: 1.4),
        bodyLarge:     GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.normal, color: darkTextPrimary, height: 1.6),
        bodyMedium:    GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.normal, color: darkTextPrimary, height: 1.5),
        bodySmall:     GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.normal, color: darkTextSecond,  height: 1.5),
        labelLarge:    GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600,   color: darkTextPrimary),
        labelMedium:   GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500,   color: darkTextSecond),
        labelSmall:    GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500,   color: darkTextSecond),
      ),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      dialogBackgroundColor: darkCard,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkCard,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: darkTextPrimary),
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontWeight: FontWeight.bold,
          fontSize: 18,
          fontFamily: 'Poppins',
        ),
        centerTitle: false,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: darkCard,
        selectedItemColor: primaryStart,
        unselectedItemColor: darkTextSecond,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkInputFill,
        hintStyle: const TextStyle(color: darkTextSecond, fontSize: 14),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: darkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: primaryStart, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: rantColor, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.input),
          borderSide: const BorderSide(color: rantColor, width: 1.5),
        ),
        prefixIconColor: darkTextSecond,
        suffixIconColor: darkTextSecond,
      ),
      dividerTheme: const DividerThemeData(
        color: darkBorder,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkInputFill,
        selectedColor: primaryStart.withOpacity(0.20),
        labelStyle: const TextStyle(
            fontSize: 13, fontFamily: 'Poppins', fontWeight: FontWeight.w500,
            color: darkTextPrimary),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.full)),
      ),
    );
  }

  // ── Adaptive helpers ──────────────────────────────────────

  static Color adaptiveCard(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkCard : cardColor;

  static Color adaptiveCardElevated(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkCardElevated
          : const Color(0xFFFAF9FF);

  static Color adaptiveText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkTextPrimary
          : textPrimary;

  static Color adaptiveSubText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkTextSecond
          : textSecond;

  static Color adaptiveBorder(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkBorder
          : borderColor;

  static Color adaptiveInputFill(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkInputFill
          : inputFill;

  static Color adaptiveBg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkBackground
          : background;

  // ── Mood helpers ──────────────────────────────────────────

  static Color moodColor(String mood) {
    switch (mood.toLowerCase()) {
      case 'happy':      return happyColor;
      case 'rant':       return rantColor;
      case 'motivation': return motivationColor;
      default:           return primaryStart;
    }
  }

  static String moodEmoji(String mood) {
    switch (mood.toLowerCase()) {
      case 'happy':      return '😊';
      case 'rant':       return '😤';
      case 'motivation': return '✨';
      default:           return '💬';
    }
  }

  // ── Responsive helper ─────────────────────────────────────

  /// Wraps content in a horizontally-centered ConstrainedBox
  /// so cards never stretch too wide on tablets / large phones.
  static Widget constrainWidth(Widget child, {double maxWidth = 640}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }

  /// Returns responsive horizontal padding based on screen width.
  static EdgeInsets responsivePadH(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= 600) return const EdgeInsets.symmetric(horizontal: 32);
    if (w >= 400) return const EdgeInsets.symmetric(horizontal: 20);
    return const EdgeInsets.symmetric(horizontal: 16);
  }
}