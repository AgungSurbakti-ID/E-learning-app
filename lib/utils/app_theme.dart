// lib/utils/app_theme.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ─── Brand Colors ─────────────────────────────────────
  static const Color primary    = Color(0xFF0F766E); // Teal utama
  static const Color primaryDark= Color(0xFF0D5E57);
  static const Color primaryLight= Color(0xFFE0F2F1);
  static const Color secondary  = Color(0xFF3882F6); // Biru aksen
  static const Color secondaryLight = Color(0xFFEBF3FF);

  static const Color success    = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning    = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color danger     = Color(0xFFDC2626);
  static const Color dangerLight= Color(0xFFFEE2E2);

  static const Color textPrimary   = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textTertiary  = Color(0xFF9CA3AF);

  static const Color bgPage    = Color(0xFFF8FAFC);
  static const Color bgCard    = Color(0xFFFFFFFF);
  static const Color bgSurface = Color(0xFFF1F5F9);
  static const Color border    = Color(0xFFE2E8F0);

  // Compatibility aliases
  static const Color indigoPrimary  = primary;
  static const Color indigoLight    = Color(0xFF14B8A6);
  static const Color cyanAccent     = secondary;
  static const Color emeraldAccent  = success;
  static const Color roseAccent     = danger;
  static const Color amberAccent    = warning;
  static const Color violetAccent   = Color(0xFF7C3AED);
  static const Color deepNavy       = bgPage;
  static const Color richNavy       = bgCard;
  static const Color cardNavy       = bgCard;
  static const Color surfaceNavy    = bgSurface;
  static const Color textWhite      = textPrimary;
  static const Color textSoft       = textSecondary;
  static const Color textMuted      = textTertiary;
  static const Color textDim        = Color(0xFFD1D5DB);
  static const Color primaryColor   = primary;
  static const Color secondaryColor = secondary;
  static const Color successColor   = success;
  static const Color dangerColor    = danger;
  static const Color warningColor   = warning;
  static const Color textPrimary2   = textPrimary;
  static const Color textSecondary2 = textSecondary;
  static const Color cardColor      = bgCard;
  static const Color surfaceColor   = bgSurface;

  // ─── Gradients ────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF0D5E57)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient indigoGradient = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient cyanGradient = LinearGradient(
    colors: [Color(0xFF3882F6), Color(0xFF60A5FA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF16A34A), Color(0xFF22C55E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient roseGradient = LinearGradient(
    colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Shadows ──────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
    BoxShadow(color: Colors.black.withOpacity(0.06),
        blurRadius: 10, offset: const Offset(0, 2)),
    BoxShadow(color: Colors.black.withOpacity(0.04),
        blurRadius: 4, offset: const Offset(0, 1)),
  ];
  static List<BoxShadow> get subtleShadow => [
    BoxShadow(color: Colors.black.withOpacity(0.05),
        blurRadius: 6, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> get glowShadow => [
    BoxShadow(color: primary.withOpacity(0.25),
        blurRadius: 16, offset: const Offset(0, 4)),
  ];

  // ─── Decorations ──────────────────────────────────────
  static BoxDecoration glassMorphCard({double radius = 16, Color? borderColor}) =>
      BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? border, width: 1),
        boxShadow: cardShadow,
      );

  // ─── Theme Data ───────────────────────────────────────
  static ThemeData get theme {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: bgPage,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));

    final base = GoogleFonts.poppinsTextTheme();
    final textTheme = base.copyWith(
      displayLarge:  GoogleFonts.poppins(fontSize: 32, fontWeight: FontWeight.w700, color: textPrimary),
      displayMedium: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.w700, color: textPrimary),
      headlineLarge: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700, color: textPrimary),
      headlineMedium:GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: textPrimary),
      titleLarge:    GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: textPrimary),
      titleMedium:   GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500, color: textSecondary),
      bodyLarge:     GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w400, color: textSecondary, height: 1.6),
      bodyMedium:    GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w400, color: textTertiary, height: 1.5),
      labelLarge:    GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: textSecondary),
      labelMedium:   GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w500, color: textTertiary),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bgPage,
      colorScheme: ColorScheme.light(
        primary: primary,
        primaryContainer: primaryLight,
        secondary: secondary,
        secondaryContainer: secondaryLight,
        surface: bgCard,
        background: bgPage,
        error: danger,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        onBackground: textPrimary,
        outline: border,
        surfaceVariant: bgSurface,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: bgCard,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: border,
        centerTitle: false,
        titleTextStyle: GoogleFonts.poppins(
            fontSize: 17, fontWeight: FontWeight.w600, color: textPrimary),
        iconTheme: const IconThemeData(color: textSecondary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: MaterialStateProperty.resolveWith((states) {
            if (states.contains(MaterialState.disabled)) return border;
            if (states.contains(MaterialState.pressed)) return primaryDark;
            return primary;
          }),
          foregroundColor: MaterialStateProperty.all(Colors.white),
          elevation: MaterialStateProperty.all(0),
          padding: MaterialStateProperty.all(
              const EdgeInsets.symmetric(horizontal: 28, vertical: 16)),
          shape: MaterialStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          textStyle: MaterialStateProperty.all(
              GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        labelStyle: GoogleFonts.poppins(color: textSecondary, fontSize: 14),
        hintStyle: GoogleFonts.poppins(color: textTertiary, fontSize: 14),
        floatingLabelStyle: GoogleFonts.poppins(color: primary, fontSize: 13, fontWeight: FontWeight.w500),
        prefixIconColor: textTertiary,
        suffixIconColor: textTertiary,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primary, width: 2)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: danger)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: danger, width: 2)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: bgSurface,
        selectedColor: primaryLight,
        labelStyle: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: border)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimary,
        contentTextStyle: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: bgSurface,
        linearMinHeight: 4,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: bgCard,
        selectedItemColor: primary,
        unselectedItemColor: textTertiary,
        selectedLabelStyle: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.poppins(fontSize: 10),
        elevation: 8,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}