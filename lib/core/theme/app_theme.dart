import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Stokya tasarım sistemi — Material 3 token'ları (mockup'lardan birebir).
///
/// Özet:
/// - primary / primary-container: koyu lacivert (marka)
/// - secondary-container: #FD8B00 turuncu — ana CTA / aksan rengi
/// - surface ailesi: #FAF9FC → #FFFFFF
class AppTheme {
  // ---------------------------------------------------------------------
  // Marka renkleri (eski kullanımlarla uyumlu kalır)
  // ---------------------------------------------------------------------
  static const Color primaryColor = Color(0xFFFD8B00); // turuncu (secondary-container)
  static const Color secondaryColor = Color(0xFF904D00); // koyu turuncu
  static const Color navyColor = Color(0xFF001F3F); // koyu lacivert (primary-container)
  static const Color navyDarkColor = Color(0xFF000613); // neredeyse siyah (primary)
  static const Color backgroundColor = Color(0xFFFAF9FC);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color errorColor = Color(0xFFBA1A1A);
  static const Color successColor = Color(0xFF16A34A);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color textPrimary = Color(0xFF1A1C1E);
  static const Color textSecondary = Color(0xFF43474E);

  // ---------------------------------------------------------------------
  // Material 3 token'ları (mockup konfigürasyonu)
  // ---------------------------------------------------------------------
  static const Color onSecondaryFixed = Color(0xFF2F1500);
  static const Color onSurfaceVariant = Color(0xFF43474E);
  static const Color tertiaryContainer = Color(0xFF001D47);
  static const Color inverseSurface = Color(0xFF2F3033);
  static const Color onSecondaryContainer = Color(0xFF603100);
  static const Color surfaceContainerHigh = Color(0xFFE9E7EB);
  static const Color tertiaryFixedDim = Color(0xFFADC6FF);
  static const Color onBackground = Color(0xFF1A1C1E);
  static const Color onPrimaryFixedVariant = Color(0xFF2F486A);
  static const Color tertiaryFixed = Color(0xFFD8E2FF);
  static const Color secondaryFixed = Color(0xFFFFDCC3);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  static const Color surfaceContainerLow = Color(0xFFF4F3F6);
  static const Color onTertiaryFixed = Color(0xFF001A41);
  static const Color surfaceTint = Color(0xFF476083);
  static const Color primaryFixed = Color(0xFFD4E3FF);
  static const Color inversePrimary = Color(0xFFAFC8F0);
  static const Color surfaceDim = Color(0xFFDBD9DD);
  static const Color onTertiaryFixedVariant = Color(0xFF004493);
  static const Color surfaceBright = Color(0xFFFAF9FC);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondaryFixedDim = Color(0xFFFFB77D);
  static const Color tertiary = Color(0xFF000516);
  static const Color onTertiaryContainer = Color(0xFF2D83FF);
  static const Color outlineVariant = Color(0xFFC4C6CF);
  static const Color surfaceVariant = Color(0xFFE3E2E5);
  static const Color surfaceContainerHighest = Color(0xFFE3E2E5);
  static const Color outline = Color(0xFF74777F);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFEFEDF0);
  static const Color inverseOnSurface = Color(0xFFF2F0F3);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF1A1C1E);
  static const Color primary = Color(0xFF000613);
  static const Color primaryContainer = Color(0xFF001F3F);
  static const Color onPrimaryContainer = Color(0xFF6F88AD);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF904D00);
  static const Color secondaryContainer = Color(0xFFFD8B00);
  static const Color onSecondaryFixedVariant = Color(0xFF6E3900);
  static const Color primaryFixedDim = Color(0xFFAFC8F0);
  static const Color onPrimaryFixed = Color(0xFF001C3A);

  // ---------------------------------------------------------------------
  // Boşluk / yarıçap / boyut token'ları
  // ---------------------------------------------------------------------
  static const double xs = 4;
  static const double base = 8;
  static const double sm = 12;
  static const double gutter = 16;
  static const double md = 24;
  static const double lg = 40;
  static const double containerMaxWidth = 1200;
  static const double radiusLg = 8;
  static const double radiusXl = 12;
  static const double radiusFull = 9999;

  /// Web/masaüstü düzeni eşiği (mockup `md:` = 768px)
  static bool isWide(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 768;

  static bool isNarrow(BuildContext context) => !isWide(context);

  /// Hero / vurgu kartları için turuncu gradyan
  static const LinearGradient gradientOrange = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFD8B00), Color(0xFF904D00)],
  );

  /// CTA butonları için turuncu gradyan (wizard "Devam Et" gibi)
  static const LinearGradient gradientCta = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFFD8B00), Color(0xFF904D00)],
  );

  static ThemeData get lightTheme {
    const scheme = ColorScheme.light(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      tertiary: tertiary,
      onTertiary: onTertiary,
      tertiaryContainer: tertiaryContainer,
      onTertiaryContainer: onTertiaryContainer,
      error: errorColor,
      onError: onError,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      background: backgroundColor,
      onBackground: onBackground,
      surface: backgroundColor,
      onSurface: onSurface,
      surfaceVariant: surfaceVariant,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: Color(0xFF000613),
      scrim: Color(0xFF000613),
      inverseSurface: inverseSurface,
      inversePrimary: inversePrimary,
      surfaceTint: surfaceTint,
    );

    final baseText = GoogleFonts.interTextTheme();

    final textTheme = baseText.copyWith(
      displayLarge: GoogleFonts.inter(
        fontSize: 32,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.64,
        color: textPrimary,
      ),
      headlineLarge: GoogleFonts.inter(
        fontSize: 24,
        height: 1.33,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.24,
        color: textPrimary,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w500,
        color: textPrimary,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: textPrimary,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w400,
        color: textPrimary,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        height: 1.5,
        fontWeight: FontWeight.w400,
        color: textSecondary,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 12,
        height: 1.33,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: textPrimary,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 11,
        height: 1.45,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: textSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: backgroundColor,

      // Tipografi
      textTheme: textTheme,

      // AppBar — düz, arka planla aynı, gölgesiz
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundColor,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),

      // Butonlar — turuncu CTA
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: secondaryContainer,
          foregroundColor: onSecondaryContainer,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: md, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusLg)),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: outline),
          padding: const EdgeInsets.symmetric(horizontal: md, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusFull)),
          textStyle: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textPrimary,
          textStyle: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
      ),

      // Giriş alanları — beyaz zemin, outline-variant çerçeve
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainerLowest,
        hintStyle: const TextStyle(color: outline, fontSize: 14),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: textSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: primaryContainer, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: errorColor, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),

      // Kartlar — beyaz, hafif kenarlık + yumuşak gölge
      cardTheme: CardThemeData(
        color: surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
          side: const BorderSide(color: Color(0x1AC4C6CF)), // outline-variant/10
        ),
      ),

      // Dialog / bottom sheet
      dialogTheme: const DialogThemeData(
        backgroundColor: backgroundColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusXl)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: backgroundColor,
        showDragHandle: true,
        dragHandleColor: outlineVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: surfaceContainerLow,
        selectedColor: secondaryContainer.withValues(alpha: 0.15),
        disabledColor: surfaceContainerLow,
        labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
        secondaryLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: secondary,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
          side: const BorderSide(color: outlineVariant),
        ),
      ),

      // FAB — turuncu, yuvarlatılmış köşeli (rounded-2xl)
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: secondaryContainer,
        foregroundColor: onSecondaryContainer,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),

      // Bottom navigation (mobil)
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceContainerLowest,
        selectedItemColor: secondary,
        unselectedItemColor: outline,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // NavigationBar (Material 3)
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceContainerLowest,
        indicatorColor: secondaryContainer.withValues(alpha: 0.15),
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.all(
          GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
        ),
        iconTheme: const WidgetStatePropertyAll(
          IconThemeData(size: 24),
        ),
      ),

      // Progress
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: secondaryContainer,
        linearTrackColor: surfaceVariant,
      ),

      // SnackBar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navyDarkColor,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXl)),
      ),

      dividerTheme: const DividerThemeData(
        color: Color(0x1AC4C6CF),
        thickness: 1,
      ),

      splashFactory: InkRipple.splashFactory,
    );
  }
}
