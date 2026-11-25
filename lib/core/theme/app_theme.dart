import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Palette
  static const Color primaryGreen = Color(0xFF167A57);
  static const Color darkGreen = Color(0xFF0E543C);
  static const Color accentOrange = Color(0xFFF59E0B);
  static const Color creamBackground = Color(0xFFFFF7E6);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color cardBorder = Color(0xFFE5E7EB);
  static const Color alertRed = Color(0xFFDC2626);
  static const Color successGreen = Color(0xFF10B981);

  static ThemeData get lightTheme {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      primary: primaryGreen,
      secondary: accentOrange,
      tertiary: darkGreen,
      surface: creamBackground,
      onPrimary: Colors.white,
      onSecondary: darkGreen,
      onSurface: textDark,
      brightness: Brightness.light,
    );

    final TextTheme baseTextTheme = ThemeData.light().textTheme;
    final TextTheme poppinsTextTheme =
        GoogleFonts.poppinsTextTheme(baseTextTheme).copyWith(
      displayLarge: GoogleFonts.poppins(
          textStyle: baseTextTheme.displayLarge
              ?.copyWith(fontWeight: FontWeight.bold, color: textDark)),
      displayMedium: GoogleFonts.poppins(
          textStyle: baseTextTheme.displayMedium
              ?.copyWith(fontWeight: FontWeight.bold, color: textDark)),
      headlineLarge: GoogleFonts.poppins(
          textStyle: baseTextTheme.headlineLarge
              ?.copyWith(fontWeight: FontWeight.w700, color: textDark)),
      headlineMedium: GoogleFonts.poppins(
          textStyle: baseTextTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w600, color: textDark)),
      headlineSmall: GoogleFonts.poppins(
          textStyle: baseTextTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w600, color: textDark)),
      titleLarge: GoogleFonts.poppins(
          textStyle: baseTextTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w600, color: textDark)),
      titleMedium: GoogleFonts.poppins(
          textStyle: baseTextTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w500, color: textDark)),
      titleSmall: GoogleFonts.poppins(
          textStyle: baseTextTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w500, color: textDark)),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: creamBackground,
      textTheme: poppinsTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceWhite,
        elevation: 2,
        shadowColor: Colors.black.withAlpha(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: cardBorder, width: 0.8),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentOrange,
        foregroundColor: darkGreen,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:
              GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          side: const BorderSide(color: primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:
              GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceWhite,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: alertRed),
        ),
        labelStyle: GoogleFonts.poppins(color: textMuted),
        hintStyle: GoogleFonts.poppins(color: textMuted),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceWhite,
        indicatorColor: primaryGreen.withAlpha(40),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primaryGreen);
          }
          return const IconThemeData(color: textMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.poppins(
                fontSize: 12, fontWeight: FontWeight.w600, color: primaryGreen);
          }
          return GoogleFonts.poppins(
              fontSize: 12, fontWeight: FontWeight.normal, color: textMuted);
        }),
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: surfaceWhite,
        indicatorColor: primaryGreen.withAlpha(40),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primaryGreen);
          }
          return const IconThemeData(color: textMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return GoogleFonts.poppins(
                fontSize: 14, fontWeight: FontWeight.w600, color: primaryGreen);
          }
          return GoogleFonts.poppins(
              fontSize: 14, fontWeight: FontWeight.w500, color: textDark);
        }),
      ),
    );
  }
}
