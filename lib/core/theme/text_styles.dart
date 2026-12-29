import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_tokens.dart';

class AppTextStyles {
  AppTextStyles._();

  static TextStyle display({Color color = NexvoltColors.darkText}) =>
      GoogleFonts.manrope(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.15,
        color: color,
      );

  static TextStyle h1({Color color = NexvoltColors.darkText}) =>
      GoogleFonts.manrope(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
        color: color,
      );

  static TextStyle h2({Color color = NexvoltColors.darkText}) =>
      GoogleFonts.manrope(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        height: 1.25,
        color: color,
      );

  static TextStyle h3({Color color = NexvoltColors.darkText}) =>
      GoogleFonts.manrope(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        height: 1.3,
        color: color,
      );

  static TextStyle body({
    Color color = NexvoltColors.darkText,
    double size = 15,
  }) => GoogleFonts.manrope(
    fontSize: size,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: color,
  );

  static TextStyle caption({Color color = NexvoltColors.darkSecondaryText}) =>
      GoogleFonts.manrope(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: color,
      );

  static TextStyle button({Color color = NexvoltColors.darkBackground}) =>
      GoogleFonts.manrope(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: color,
      );

  static TextTheme buildTextTheme({
    required Color onSurface,
    required Color onSurfaceVariant,
  }) {
    return TextTheme(
      displaySmall: display(color: onSurface),
      headlineLarge: h1(color: onSurface),
      headlineMedium: h1(color: onSurface),
      headlineSmall: h2(color: onSurface),
      titleLarge: h3(color: onSurface),
      titleMedium: GoogleFonts.manrope(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      titleSmall: GoogleFonts.manrope(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: onSurface,
      ),
      bodyLarge: body(color: onSurface, size: 16),
      bodyMedium: body(color: onSurface, size: 14),
      bodySmall: caption(color: onSurfaceVariant),
      labelLarge: button(color: onSurface),
      labelMedium: GoogleFonts.manrope(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: onSurfaceVariant,
      ),
      labelSmall: GoogleFonts.manrope(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: onSurfaceVariant,
      ),
    );
  }

  static TextTheme get textTheme => buildTextTheme(
    onSurface: NexvoltColors.darkText,
    onSurfaceVariant: NexvoltColors.darkSecondaryText,
  );
}
