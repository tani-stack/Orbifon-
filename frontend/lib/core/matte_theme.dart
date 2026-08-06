import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class OrbifonMatteTheme {
  // Matte Color Palette (Inspired by Linear & Apple)
  static const Color backgroundDark = Color(0xFF0C0C0C);
  static const Color surfaceDark = Color(0xFF161616);
  static const Color borderDark = Color(0xFF262626);
  static const Color accentPurple = Color(0xFF8B5CF6);
  static const Color textPrimary = Color(0xFFEDEDED);
  static const Color textSecondary = Color(0xFFA1A1AA);

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: backgroundDark,
    primaryColor: accentPurple,
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
      displayLarge: GoogleFonts.inter(fontWeight: FontWeight.bold, color: textPrimary),
      bodyMedium: GoogleFonts.inter(color: textSecondary, fontSize: 15),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: backgroundDark,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary),
    ),
    cardTheme: CardTheme(
      color: surfaceDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: borderDark, width: 1),
      ),
    ),
  );

  static BoxDecoration matteContainer = BoxDecoration(
    color: surfaceDark,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: borderDark, width: 1),
  );
}
