import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Stokya tasarım sistemi — Material 3 token'ları (mockup'larla birebir).
///
/// Mockup'taki renk sözleşmesi:
/// - primary-container / CTA: canlı turuncu `#f97316`
/// - primary (vurgu/yazı): sıcak koyu turuncu `#9d4300`
/// - marka laciverti: `#1e293b` / derin lacivert `#0f172a`
/// - arka plan: açık gri `#f7f9fb`, kartlar: beyaz `#ffffff`
/// - surface-container ailesi: `#f2f4f6 → #e0e3e5`
class AppTheme {
  // ---------------------------------------------------------------------
  // Marka renkleri (eski kullanımlarla uyumlu kalır)
  // ---------------------------------------------------------------------
  static const Color primaryColor = Color(0xFFF97316); // canlı turuncu (marka)
  static const Color secondaryColor = Color(0xFF9D4300); // koyu sıcak turuncu
  static const Color navyColor = Color(0xFF1E293B); // lacivert (marka)
  static const Color navyDarkColor = Color(0xFF0F172A); // derin lacivert
  static const Color backgroundColor = Color(0xFFF7F9FB);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color errorColor = Color(0xFFBA1A1A);
  static const Color successColor = Color(0xFF16A34A);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color textPrimary = Color(0xFF191C1E);
  static const Color textSecondary = Color(0xFF584237);

  // ---------------------------------------------------------------------
  // Material 3 token'ları (mockup konfigürasyonu)
  // ---------------------------------------------------------------------
  static const Color onSecondaryFixed = Color(0xFF341100);
  static const Color onSurfaceVariant = Color(0xFF584237);
  static const Color tertiaryContainer = Color(0xFF929AB2);
  static const Color inverseSurface = Color(0xFF2D3133);
  static const Color onSecondaryContainer = Color(0xFF582200);
  static const Color surfaceContainerHigh = Color(0xFFE6E8EA);
  static const Color tertiaryFixedDim = Color(0xFFBEC6E0);
  static const Color onBackground = Color(0xFF191C1E);
  static const Color onPrimaryFixedVariant = Color(0xFF783200);
  static const Color tertiaryFixed = Color(0xFFDAE2FD);
  static const Color secondaryFixed = Color(0xFFD8E3FB);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);
  static const Color surfaceContainerLow = Color(0xFFF2F4F6);
  static const Color onTertiaryFixed = Color(0xFF131B2E);
  static const Color surfaceTint = Color(0xFF9D4300);
  static const Color primaryFixed = Color(0xFFFFDBCA);
  static const Color inversePrimary = Color(0xFFFFB690);
  static const Color surfaceDim = Color(0xFFD8DADC);
  static const Color onTertiaryFixedVariant = Color(0xFF3F465C);
  static const Color surfaceBright = Color(0xFFF7F9FB);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color secondaryFixedDim = Color(0xFFBCC7DE);
  static const Color tertiary = Color(0xFF565E74);
  static const Color onTertiaryContainer = Color(0xFF2A3246);
  static const Color outlineVariant = Color(0xFFE0C0B1);
  static const Color surfaceVariant = Color(0xFFE0E3E5);
  static const Color surfaceContainerHighest = Color(0xFFE0E3E5);
  static const Color outline = Color(0xFF8C7164);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFECEEF0);
  static const Color inverseOnSurface = Color(0xFFEFF1F3);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color onSurface = Color(0xFF191C1E);
  static const Color primary = Color(0xFF9D4300);
  static const Color primaryContainer = Color(0xFFF97316);
  static const Color onPrimaryContainer = Color(0xFF582200);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondary = Color(0xFF545F73);
  static const Color secondaryContainer = Color(0xFFF97316);
  static const Color onSecondaryFixedVariant = Color(0xFF3C475A);
  static const Color primaryFixedDim = Color(0xFFFFB690);
  static const Color onPrimaryFixed = Color(0xFF341100);

  // ---------------------------------------------------------------------
  // Kenarlık / ayırıcı / gölge token'ları (mockup glass-panel dili)
  // ---------------------------------------------------------------------

  /// Kartlar için standart hafif kenarlık (showcase `#e2e8f0` ailesi).
  static const Color borderColor = Color(0xFFE2E8F0);

  /// İnce ayırıcılar / hairline'lar.
  static const Color dividerColor = Color(0xFFEAECEF);

  /// Kartlar için çok hafif gölge (alpha ~%4).
  static const Color shadowSubtle = Color(0x0A0F172A);

  /// Alt navigasyon / açılır menüler için orta gölge (alpha ~%8).
  static const Color shadowMedium = Color(0x140F172A);

  /// Turuncu CTA'lar için marka gölgesi.
  static const Color shadowOrange = Color(0x33F97316);

  // ---------------------------------------------------------------------
  // Boşluk / yarıçap / boyut token'ları
  // ---------------------------------------------------------------------
  static const double xs = 4;
  static const double base = 8;
  static const double sm = 12;
  static const double gutter = 16;
  static const double md = 24;
  static const double lg = 40;
  static const double containerMaxWidth = 1440;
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
    colors: [Color(0xFFF97316), Color(0xFFEA580C)],
  );

  /// CTA butonları için turuncu gradyan (wizard "Devam Et" gibi)
  static const LinearGradient gradientCta = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF97316), Color(0xFFD9480F)],
  );

  /// Glassmorphism paneller için standart dekorasyon
  static BoxDecoration glassDecoration({
    double opacity = 0.85,
    double radius = radiusXl,
    bool shadow = true,
  }) {
    return BoxDecoration(
      color: surfaceContainerLowest.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: outlineVariant.withValues(alpha: 0.6)),
      boxShadow: shadow
          ? const [
              BoxShadow(
                color: shadowSubtle,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ]
          : null,
    );
  }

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
      surface: backgroundColor,
      onSurface: onSurface,
      surfaceContainerHighest: surfaceContainerHighest,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      shadow: navyDarkColor,
      scrim: navyDarkColor,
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
        fontSize: 32,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.02,
        color: textPrimary,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 24,
        height: 1.33,
        fontWeight: FontWeight.w600,
        color: textPrimary,
      ),
      headlineSmall: GoogleFonts.inter(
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
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.01,
        color: textPrimary,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 11,
        height: 1.45,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.05,
        color: textSecondary,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 11,
        height: 1.45,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.05,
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

      // Butonlar — turuncu CTA (mockup `bg-primary-container text-on-primary`)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: onPrimary,
          disabledBackgroundColor: surfaceVariant,
          disabledForegroundColor: onSurfaceVariant.withValues(alpha: 0.6),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: md, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusLg),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: outline),
          padding: const EdgeInsets.symmetric(horizontal: md, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusLg),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Giriş alanları — beyaz zemin, yumuşak gri çerçeve
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainerLowest,
        hintStyle: const TextStyle(color: outline, fontSize: 14),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.01,
          color: textSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: surfaceVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: surfaceVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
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
          side: const BorderSide(color: borderColor),
        ),
      ),

      // Dialog / bottom sheet
      dialogTheme: const DialogThemeData(
        backgroundColor: surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusXl)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceContainerLowest,
        showDragHandle: true,
        dragHandleColor: surfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: surfaceContainerLow,
        selectedColor: primaryColor.withValues(alpha: 0.15),
        disabledColor: surfaceContainerLow,
        labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
        secondaryLabelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: primaryColor,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
          side: const BorderSide(color: surfaceVariant),
        ),
      ),

      // FAB — turuncu, yuvarlatılmış köşeli (rounded-2xl)
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),

      // Bottom navigation (mobil)
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: surfaceContainerLowest,
        selectedItemColor: primaryColor,
        unselectedItemColor: outline,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),

      // NavigationBar (Material 3)
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceContainerLowest,
        indicatorColor: primaryColor.withValues(alpha: 0.15),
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
        color: primaryColor,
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
        color: dividerColor,
        thickness: 1,
      ),

      splashFactory: InkRipple.splashFactory,
    );
  }
}
