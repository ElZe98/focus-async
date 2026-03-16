import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Impeccable Colors: Warm, Organic & Soft
  // scaffoldBackground = Deeper beige for better contrast and "paper" feel
  static const Color scaffoldBackground = Color(0xFFF0E8D9);
  // cardColor = Pure White surface
  static const Color cardColor = Color(0xFFFFFFFF);
  
  static const Color accentColor = Color(0xFFFFB347); // Soft light orange
  static const Color accentHover = Color(0xFFFFC67A);  // Lighter orange for hover
  static const Color accentPressed = Color(0xFFE59C35); // Slightly deeper orange
  
  // Impeccable Contrast: Ensure readability on light backgrounds
  static const Color textMain = Color(0xFF5C5852); // Softer warm charcoal
  static const Color textMuted = Color(0xFFA69D91); // Soft warm grey for secondary text
  static const Color dividerColor = Color(0xFFE5DECE); // Subtle "paper edge" divider

  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme);
    
    // Impeccable Typography: Modular Scale & Line Heights (Soft & Bold)
    final customTextTheme = baseTextTheme.copyWith(
      displayLarge: const TextStyle(
        color: textMain, 
        fontWeight: FontWeight.w800, // Extra bold for stats numbers
        letterSpacing: -1.0, // Tighter for a unified, punchy look 
        // We rely on the natural font's thickness instead of monospace
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        color: textMain, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.2
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        color: textMain, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2, height: 1.3
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        color: textMain, fontSize: 16, fontWeight: FontWeight.normal, height: 1.5
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        color: textMuted, fontSize: 14, fontWeight: FontWeight.normal, height: 1.5
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        color: textMuted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.5, height: 1.4
      ),
    );

    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: scaffoldBackground,
      primaryColor: accentColor,
      colorScheme: const ColorScheme.light(
        primary: accentColor,
        surface: cardColor,
        onSurface: textMain,
      ),
      textTheme: customTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: textMain,
        elevation: 0,
        scrolledUnderElevation: 0, // Prevent color change on scroll
        centerTitle: false,
        titleTextStyle: customTextTheme.titleLarge,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: scaffoldBackground,
          statusBarBrightness: Brightness.light, // For iOS
          statusBarIconBrightness: Brightness.dark, // For Android
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) return cardColor.withValues(alpha: 0.5);
            if (states.contains(WidgetState.pressed)) return accentPressed;
            if (states.contains(WidgetState.hovered)) return accentHover;
            return accentColor;
          }),
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) return textMuted;
            return Colors.white; // White text on orange accent button
          }),
          elevation: WidgetStateProperty.all(0),
          minimumSize: WidgetStateProperty.all(const Size(88, 48)), // Interaction min 48px for softer feel
          shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))), // Squircle pill
          padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith<Color>((states) {
            if (states.contains(WidgetState.disabled)) return textMuted.withValues(alpha: 0.5);
            if (states.contains(WidgetState.hovered)) return accentColor;
            return textMuted;
          }),
          side: WidgetStateProperty.resolveWith<BorderSide>((states) {
            if (states.contains(WidgetState.disabled)) return BorderSide(color: textMuted.withValues(alpha: 0.2));
            if (states.contains(WidgetState.hovered)) return const BorderSide(color: accentColor);
            return BorderSide(color: dividerColor);
          }),
          minimumSize: WidgetStateProperty.all(const Size(88, 48)),
          shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))), // Squircle pill
          padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
          overlayColor: WidgetStateProperty.all(Colors.transparent),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Colors.transparent, // Disable standard dividers
        thickness: 0,
        space: 0,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scaffoldBackground,
        elevation: 0,
        unselectedIconTheme: IconThemeData(color: textMuted),
        selectedIconTheme: const IconThemeData(color: accentColor),
        useIndicator: false, // Totally disable the oval indicator pill feature
        labelType: NavigationRailLabelType.none,
      ),
    );
  }
}
