import 'package:flutter/material.dart';

/// Centralized NexVolt design tokens for color, spacing, radius, and elevation.
class NexvoltColors {
  NexvoltColors._();

  // Brand & Accent
  static const Color primary = Color(0xFF00E676);
  static const Color primaryDark = Color(0xFF008744);
  static const Color primaryLight = Color(0xFFB6FFDC);
  static const Color navy = Color(0xFF101713);
  static const Color accent = Color(0xFF39D98A);

  // Light Neutrals (Frosted Ice Glassmorphism)
  static const Color lightBackground = Color(0xFFE6EFEA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFDCE8E1);
  static const Color lightText = Color(0xFF09140E);
  static const Color lightSecondaryText = Color(0xFF425449);
  static const Color lightMutedText = Color(0xFF5A6D61);
  static const Color lightBorder = Color(0xFFD2E2D8);

  // Black Glass Dark Neutrals
  static const Color darkBackground = Color(0xFF050706);
  static const Color darkSurface = Color(0xFF101713);
  static const Color darkSurfaceElevated = Color(0xFF1B2921);
  static const Color darkText = Color(0xFFFFFFFF);
  static const Color darkSecondaryText = Color(0xFFA3AEA7);
  static const Color darkMutedText = Color(0xFF6F7D74);
  static const Color darkBorder = Color(0x1FFFFFFF);

  // Semantic Status
  static const Color success = Color(0xFF00E676);
  static const Color warning = Color(0xFFFFB84D);
  static const Color error = Color(0xFFFF5B63);
  static const Color darkError = Color(0xFFFF5B63);
  static const Color info = Color(0xFF39D98A);
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

class AppShadows {
  AppShadows._();

  static const List<BoxShadow> cardLight = [
    BoxShadow(color: Color(0x1409140E), blurRadius: 20, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A008744), blurRadius: 8, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> emeraldGlow = [
    BoxShadow(color: Color(0x2800E676), blurRadius: 20, spreadRadius: -2),
  ];

  static const List<BoxShadow> none = [];
}
