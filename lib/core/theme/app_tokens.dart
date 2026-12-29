import 'package:flutter/material.dart';

/// Centralized NexVolt design tokens for color, spacing, radius, and elevation.
class NexvoltColors {
  NexvoltColors._();

  // Brand & Accent
  static const Color primary = Color(0xFF00E676);
  static const Color primaryDark = Color(0xFF00B85E);
  static const Color primaryLight = Color(0xFFB6FFDC);
  static const Color navy = Color(0xFF101713);
  static const Color accent = Color(0xFF39D98A);

  // Light Neutrals (preserved for light-mode toggle compatibility)
  static const Color lightBackground = Color(0xFFF6F9F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEDF3EF);
  static const Color lightText = Color(0xFF0A120D);
  static const Color lightSecondaryText = Color(0xFF526358);
  static const Color lightBorder = Color(0xFFDCE6DF);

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
    BoxShadow(color: Color(0x0F050706), blurRadius: 12, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> emeraldGlow = [
    BoxShadow(color: Color(0x2800E676), blurRadius: 20, spreadRadius: -2),
  ];

  static const List<BoxShadow> none = [];
}
