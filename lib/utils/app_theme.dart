// lib/utils/app_theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Note color palette (like Google Keep)
  static const List<int> noteColors = [
    0xFFFFFFFF, // White
    0xFFFF8A80, // Red
    0xFFFFD180, // Orange
    0xFFFFFF8D, // Yellow
    0xFFCCFF90, // Green
    0xA7FFEB80, // Teal
    0xFF80D8FF, // Cyan
    0xFF82B1FF, // Blue
    0xFFEA80FC, // Purple
    0xFFFF80AB, // Pink
    0xFFBCAAA4, // Brown
    0xFFCFD8DC, // Gray
  ];

  static ThemeData lightTheme() {
    return ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFFFBBC04),
      scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFF202124),
        secondary: const Color(0xFFFBBC04),
        surface: Colors.white,
        error: Colors.red.shade400,
      ),
      textTheme: GoogleFonts.nunitoTextTheme().copyWith(
        headlineLarge: GoogleFonts.nunito(
            fontWeight: FontWeight.w800, color: const Color(0xFF202124)),
        headlineMedium: GoogleFonts.nunito(
            fontWeight: FontWeight.w700, color: const Color(0xFF202124)),
        bodyLarge: GoogleFonts.nunito(color: const Color(0xFF202124)),
        bodyMedium: GoogleFonts.nunito(color: const Color(0xFF5F6368)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFFF8F9FA),
        elevation: 0,
        titleTextStyle: GoogleFonts.nunito(
          color: const Color(0xFF202124),
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: Color(0xFF5F6368)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Color(0xFFF8F9FA),
        foregroundColor: Color(0xFF202124),
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDADCE0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFDADCE0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF202124), width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      useMaterial3: true,
    );
  }

  static ThemeData darkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFFFBBC04),
      scaffoldBackgroundColor: const Color(0xFF202124),
      colorScheme: ColorScheme.dark(
        primary: Colors.white,
        secondary: const Color(0xFFFBBC04),
        surface: const Color(0xFF303134),
        error: Colors.red.shade400,
      ),
      textTheme: GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF202124),
        elevation: 0,
        titleTextStyle: GoogleFonts.nunito(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: Color(0xFF9AA0A6)),
      ),
      useMaterial3: true,
    );
  }
}

extension on GoogleFonts {
  static TextTheme nunitoTextTheme([TextTheme? base]) =>
      GoogleFonts.nunitoTextTheme(base);
}