import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Token warna Quiet-Luxury Clinical untuk SiKekar BKK Cilacap.
/// Light: Alabaster Porcelain & Deep Cypress | Dark: Noir Obsidian & Brushed Champagne.
@immutable
class SikekarColors extends ThemeExtension<SikekarColors> {
  const SikekarColors({
    required this.canvas,
    required this.surface,
    required this.elevatedWell,
    required this.surfaceRim,
    required this.brandPrimary,
    required this.brandSecondary,
    required this.champagne,
    required this.champagneTint,
    required this.champagneBorder,
    required this.darkPanelStart,
    required this.darkPanelEnd,
    required this.sidebarBg,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.inkMuted,
    required this.darkInkPrimary,
    required this.darkInkSecondary,
    required this.verifiedText,
    required this.verifiedBg,
    required this.waitingText,
    required this.waitingBg,
    required this.alertText,
    required this.alertBg,
    required this.ambientShadow,
    required this.contactShadow,
  });

  final Color canvas;
  final Color surface;
  final Color elevatedWell;
  final Color surfaceRim;
  final Color brandPrimary;
  final Color brandSecondary;
  final Color champagne;
  final Color champagneTint;
  final Color champagneBorder;
  final Color darkPanelStart;
  final Color darkPanelEnd;
  final Color sidebarBg;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color inkMuted;
  final Color darkInkPrimary;
  final Color darkInkSecondary;
  final Color verifiedText;
  final Color verifiedBg;
  final Color waitingText;
  final Color waitingBg;
  final Color alertText;
  final Color alertBg;
  final Color ambientShadow;
  final Color contactShadow;

  /// Mode Terang: Alabaster Porcelain & Deep Cypress
  static const light = SikekarColors(
    canvas: Color(0xFFF6F7F5),
    surface: Color(0xFFFFFFFF),
    elevatedWell: Color(0xFFEEF1EE),
    surfaceRim: Color(0xB3E9ECE9),
    brandPrimary: Color(0xFF0D3B35),
    brandSecondary: Color(0xFF15574E),
    champagne: Color(0xFFB68D40),
    champagneTint: Color(0xFFF7F1E3),
    champagneBorder: Color(0xFFE2CFA3),
    darkPanelStart: Color(0xFF0B1D1B),
    darkPanelEnd: Color(0xFF081312),
    sidebarBg: Color(0xFFFFFFFF),
    inkPrimary: Color(0xFF121817),
    inkSecondary: Color(0xFF52605C),
    inkMuted: Color(0xFF83918C),
    darkInkPrimary: Color(0xFFF2F4F2),
    darkInkSecondary: Color(0xFFA0B0AA),
    verifiedText: Color(0xFF146342),
    verifiedBg: Color(0xFFEBF5F0),
    waitingText: Color(0xFF8E6316),
    waitingBg: Color(0xFFFAF3E3),
    alertText: Color(0xFF9E322D),
    alertBg: Color(0xFFF9EDEC),
    ambientShadow: Color(0x0C0D3B35),
    contactShadow: Color(0x060D3B35),
  );

  /// Mode Gelap: Noir Obsidian & Brushed Champagne
  static const dark = SikekarColors(
    canvas: Color(0xFF0A0F0E),
    surface: Color(0xFF111918),
    elevatedWell: Color(0xFF172220),
    surfaceRim: Color(0x0FFFFFFF),
    brandPrimary: Color(0xFF43B09D),
    brandSecondary: Color(0xFF64CBB8),
    champagne: Color(0xFFD4B475),
    champagneTint: Color(0xFF231D12),
    champagneBorder: Color(0xFF4D3E23),
    darkPanelStart: Color(0xFF0B1D1B),
    darkPanelEnd: Color(0xFF081312),
    sidebarBg: Color(0xFF0C1716),
    inkPrimary: Color(0xFFF2F4F2),
    inkSecondary: Color(0xFFA0B0AA),
    inkMuted: Color(0xFF6B7D77),
    darkInkPrimary: Color(0xFFF2F4F2),
    darkInkSecondary: Color(0xFFA0B0AA),
    verifiedText: Color(0xFF6EE7B7),
    verifiedBg: Color(0xFF0F2A1F),
    waitingText: Color(0xFFE8C478),
    waitingBg: Color(0xFF292112),
    alertText: Color(0xFFE88B85),
    alertBg: Color(0xFF2B1716),
    ambientShadow: Color(0x28000000),
    contactShadow: Color(0x16000000),
  );

  List<BoxShadow> get cardShadows => [
        BoxShadow(
          color: ambientShadow,
          blurRadius: 30,
          spreadRadius: 0,
          offset: const Offset(0, 10),
        ),
        BoxShadow(
          color: contactShadow,
          blurRadius: 8,
          spreadRadius: 0,
          offset: const Offset(0, 2),
        ),
      ];

  LinearGradient get cypressGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [brandPrimary, brandSecondary],
      );

  LinearGradient get darkPanelGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [darkPanelStart, darkPanelEnd],
      );

  @override
  SikekarColors copyWith({
    Color? canvas,
    Color? surface,
    Color? elevatedWell,
    Color? surfaceRim,
    Color? brandPrimary,
    Color? brandSecondary,
    Color? champagne,
    Color? champagneTint,
    Color? champagneBorder,
    Color? darkPanelStart,
    Color? darkPanelEnd,
    Color? sidebarBg,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? inkMuted,
    Color? darkInkPrimary,
    Color? darkInkSecondary,
    Color? verifiedText,
    Color? verifiedBg,
    Color? waitingText,
    Color? waitingBg,
    Color? alertText,
    Color? alertBg,
    Color? ambientShadow,
    Color? contactShadow,
  }) {
    return SikekarColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      elevatedWell: elevatedWell ?? this.elevatedWell,
      surfaceRim: surfaceRim ?? this.surfaceRim,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandSecondary: brandSecondary ?? this.brandSecondary,
      champagne: champagne ?? this.champagne,
      champagneTint: champagneTint ?? this.champagneTint,
      champagneBorder: champagneBorder ?? this.champagneBorder,
      darkPanelStart: darkPanelStart ?? this.darkPanelStart,
      darkPanelEnd: darkPanelEnd ?? this.darkPanelEnd,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      darkInkPrimary: darkInkPrimary ?? this.darkInkPrimary,
      darkInkSecondary: darkInkSecondary ?? this.darkInkSecondary,
      verifiedText: verifiedText ?? this.verifiedText,
      verifiedBg: verifiedBg ?? this.verifiedBg,
      waitingText: waitingText ?? this.waitingText,
      waitingBg: waitingBg ?? this.waitingBg,
      alertText: alertText ?? this.alertText,
      alertBg: alertBg ?? this.alertBg,
      ambientShadow: ambientShadow ?? this.ambientShadow,
      contactShadow: contactShadow ?? this.contactShadow,
    );
  }

  @override
  SikekarColors lerp(ThemeExtension<SikekarColors>? other, double t) {
    if (other is! SikekarColors) return this;
    return SikekarColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedWell: Color.lerp(elevatedWell, other.elevatedWell, t)!,
      surfaceRim: Color.lerp(surfaceRim, other.surfaceRim, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandSecondary: Color.lerp(brandSecondary, other.brandSecondary, t)!,
      champagne: Color.lerp(champagne, other.champagne, t)!,
      champagneTint: Color.lerp(champagneTint, other.champagneTint, t)!,
      champagneBorder: Color.lerp(champagneBorder, other.champagneBorder, t)!,
      darkPanelStart: Color.lerp(darkPanelStart, other.darkPanelStart, t)!,
      darkPanelEnd: Color.lerp(darkPanelEnd, other.darkPanelEnd, t)!,
      sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      darkInkPrimary: Color.lerp(darkInkPrimary, other.darkInkPrimary, t)!,
      darkInkSecondary: Color.lerp(darkInkSecondary, other.darkInkSecondary, t)!,
      verifiedText: Color.lerp(verifiedText, other.verifiedText, t)!,
      verifiedBg: Color.lerp(verifiedBg, other.verifiedBg, t)!,
      waitingText: Color.lerp(waitingText, other.waitingText, t)!,
      waitingBg: Color.lerp(waitingBg, other.waitingBg, t)!,
      alertText: Color.lerp(alertText, other.alertText, t)!,
      alertBg: Color.lerp(alertBg, other.alertBg, t)!,
      ambientShadow: Color.lerp(ambientShadow, other.ambientShadow, t)!,
      contactShadow: Color.lerp(contactShadow, other.contactShadow, t)!,
    );
  }
}

extension SikekarThemeContext on BuildContext {
  SikekarColors get sikekarColors =>
      Theme.of(this).extension<SikekarColors>() ?? SikekarColors.light;
}

/// Helper tipografi mewah: Playfair Display (headline/wordmark), Plus Jakarta Sans (UI),
/// dan JetBrains Mono (kode tiket, NIK, koordinat).
class AppTypography {
  static TextStyle displaySerif({
    required Color color,
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w600,
    double height = 1.15,
    double letterSpacing = -0.4,
  }) {
    return GoogleFonts.playfairDisplay(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle mono({
    required Color color,
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    double letterSpacing = 0.4,
  }) {
    return GoogleFonts.jetBrainsMono(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle tabularKpi({
    required Color color,
    double fontSize = 26,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    return GoogleFonts.plusJakartaSans(
      color: color,
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: -0.6,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}

class AppTheme {
  static ThemeData get light =>
      _buildTheme(Brightness.light, SikekarColors.light);
  static ThemeData get dark =>
      _buildTheme(Brightness.dark, SikekarColors.dark);

  static ThemeData _buildTheme(Brightness brightness, SikekarColors colors) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.brandPrimary,
      onPrimary: isDark ? const Color(0xFF0A0F0E) : const Color(0xFFFFFFFF),
      secondary: colors.elevatedWell,
      onSecondary: colors.inkPrimary,
      tertiary: colors.champagne,
      onTertiary: isDark ? const Color(0xFF0A0F0E) : const Color(0xFFFFFFFF),
      error: colors.alertText,
      onError: isDark ? const Color(0xFF0A0F0E) : const Color(0xFFFFFFFF),
      surface: colors.surface,
      onSurface: colors.inkPrimary,
      outline: colors.surfaceRim,
      outlineVariant: colors.surfaceRim,
    );

    final baseTheme = ThemeData(brightness: brightness).textTheme;
    final jakartaBase = TextTheme(
      displayLarge: GoogleFonts.plusJakartaSans(textStyle: baseTheme.displayLarge),
      displayMedium: GoogleFonts.plusJakartaSans(textStyle: baseTheme.displayMedium),
      displaySmall: GoogleFonts.plusJakartaSans(textStyle: baseTheme.displaySmall),
      headlineLarge: GoogleFonts.plusJakartaSans(textStyle: baseTheme.headlineLarge),
      headlineMedium: GoogleFonts.plusJakartaSans(textStyle: baseTheme.headlineMedium),
      headlineSmall: GoogleFonts.plusJakartaSans(textStyle: baseTheme.headlineSmall),
      titleLarge: GoogleFonts.plusJakartaSans(textStyle: baseTheme.titleLarge),
      titleMedium: GoogleFonts.plusJakartaSans(textStyle: baseTheme.titleMedium),
      titleSmall: GoogleFonts.plusJakartaSans(textStyle: baseTheme.titleSmall),
      bodyLarge: GoogleFonts.plusJakartaSans(textStyle: baseTheme.bodyLarge),
      bodyMedium: GoogleFonts.plusJakartaSans(textStyle: baseTheme.bodyMedium),
      bodySmall: GoogleFonts.plusJakartaSans(textStyle: baseTheme.bodySmall),
      labelLarge: GoogleFonts.plusJakartaSans(textStyle: baseTheme.labelLarge),
      labelMedium: GoogleFonts.plusJakartaSans(textStyle: baseTheme.labelMedium),
      labelSmall: GoogleFonts.plusJakartaSans(textStyle: baseTheme.labelSmall),
    );

    final textTheme = jakartaBase.copyWith(
      headlineMedium: jakartaBase.headlineMedium?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
        color: colors.inkPrimary,
      ),
      titleLarge: jakartaBase.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.25,
        color: colors.inkPrimary,
      ),
      titleMedium: jakartaBase.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        height: 1.3,
        color: colors.inkPrimary,
      ),
      bodyMedium: jakartaBase.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: colors.inkPrimary,
      ),
      bodySmall: jakartaBase.bodySmall?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: colors.inkSecondary,
      ),
      labelSmall: jakartaBase.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: colors.inkMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.canvas,
      textTheme: textTheme,
      extensions: [colors],
      dividerTheme: DividerThemeData(
        color: colors.surfaceRim,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.brandPrimary,
          foregroundColor: isDark ? const Color(0xFF0A0F0E) : Colors.white,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.inkPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: colors.surfaceRim, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.brandPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.elevatedWell,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: isDark
              ? BorderSide(color: colors.surfaceRim, width: 0.8)
              : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.brandPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.alertText, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colors.alertText, width: 1.5),
        ),
        labelStyle: TextStyle(color: colors.inkSecondary, fontSize: 13.5),
        hintStyle: TextStyle(color: colors.inkMuted, fontSize: 13.5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: colors.brandPrimary.withValues(alpha: isDark ? 0.18 : 0.1),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colors.brandPrimary : colors.inkSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? colors.brandPrimary : colors.inkSecondary,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.darkPanelStart,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: colors.darkInkPrimary,
          fontSize: 13.5,
        ),
        actionTextColor: colors.champagne,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
