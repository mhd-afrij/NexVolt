import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ═══════════════════════════════════════════════════════════════
  // BLACK GLASS + EMERALD GLOW PALETTE
  // ═══════════════════════════════════════════════════════════════

  static const Color background = Color(0xFF050706);
  static const Color voidBase = background;
  static const Color surface = Color(0xFF101713);
  static const Color elevated = Color(0xFF1B2921);

  static const Color primary = Color(0xFF00E676);
  static const Color accent = Color(0xFF39D98A);
  static const Color mint = Color(0xFFB6FFDC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFA3AEA7);
  static const Color mutedText = Color(0xFF6F7D74);
  static const Color border = Color(0x1FFFFFFF);
  static const Color error = Color(0xFFFF5B63);
  static const Color warning = Color(0xFFFFB84D);

  // ── Surface Hierarchy (Tonal Layering) ──────────────────────────
  static const Color surfaceContainerLowest = background;
  static const Color surfaceContainerLow = surface;
  static const Color surfaceContainer = Color(0xFF131C17);
  static const Color surfaceContainerHigh = elevated;
  static const Color surfaceContainerHighest = Color(0xFF223329);

  // ── Primary Variants ────────────────────────────────────────────
  static const Color primaryDim = Color(0xFF00B85E);
  static const Color primaryContainer = Color(0xFF0D3822);
  static const Color onPrimary = background;
  static const Color onPrimaryContainer = mint;

  // ── Secondary / Accent Variants ─────────────────────────────────
  static const Color secondary = accent;
  static const Color secondaryDim = Color(0xFF259E63);
  static const Color secondaryContainer = Color(0xFF133324);
  static const Color onSecondary = background;
  static const Color onSecondaryContainer = mint;

  // ── Tertiary ────────────────────────────────────────────────────
  static const Color tertiary = mint;
  static const Color onTertiary = background;

  // ── Error ───────────────────────────────────────────────────────
  static const Color onError = background;
  static const Color errorContainer = Color(0xFF3D1417);
  static const Color onErrorContainer = error;

  // ── On-Surface (Text Hierarchy) ─────────────────────────────────
  static const Color onSurface = white;
  static const Color onSurfaceVariant = secondaryText;
  static const Color outline = border;
  static const Color outlineVariant = Color(0x14FFFFFF);

  // ── Ghost Border ────────────────────────────────────────────────
  static const Color ghostBorder = border;
  static const Color ghostBorderSecondary = Color(0x4000E676);

  // ═══════════════════════════════════════════════════════════════
  // GRADIENTS (Controlled & Minimal)
  // ═══════════════════════════════════════════════════════════════

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [surface, background],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient accentGlowGradient = LinearGradient(
    colors: [Color(0x2200E676), Color(0x00050706)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient vehicleCardGradient = LinearGradient(
    colors: [elevated, surface],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ═══════════════════════════════════════════════════════════════
  // SHADOWS & GLOWS (Controlled Emerald Ambient Glow)
  // ═══════════════════════════════════════════════════════════════

  static Color primaryGlow = primary.withValues(alpha: 0.14);
  static Color primaryGlowStrong = primary.withValues(alpha: 0.24);
  static Color secondaryGlow = accent.withValues(alpha: 0.12);
  static Color secondaryGlowStrong = accent.withValues(alpha: 0.20);
  static Color cardShadow = Colors.black.withValues(alpha: 0.40);
  static Color cardShadowStrong = primary.withValues(alpha: 0.16);

  // ═══════════════════════════════════════════════════════════════
  // NAVIGATION & INPUTS
  // ═══════════════════════════════════════════════════════════════

  static const Color navSelected = primary;
  static const Color navUnselected = mutedText;
  static const Color navBackground = Color(0xE6101713);
  static const Color navInactive = mutedText;

  static const Color inputFill = surface;
  static const Color inputBorder = border;
  static const Color inputFocusedBorder = primary;
  static const Color inputFocusedGlow = Color(0x3300E676);

  // ═══════════════════════════════════════════════════════════════
  // STATUS COLORS
  // ═══════════════════════════════════════════════════════════════

  static const Color success = primary;
  static const Color info = accent;

  static const Color batteryLow = error;
  static const Color batteryMedium = warning;
  static const Color batteryHigh = primary;

  static const Color charging = primary;
  static const Color chargingComplete = mint;

  // ═══════════════════════════════════════════════════════════════
  // MISC & LEGACY ALIASES
  // ═══════════════════════════════════════════════════════════════

  static const Color divider = border;
  static const Color shimmerBase = surface;
  static const Color shimmerHighlight = elevated;

  static const Color otpBoxFill = surface;
  static const Color otpBoxFocused = primary;

  static const Color cardBackground = surface;
  static const BorderRadius cardBorderRadius = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(24),
  );

  static const Color electricBlue = accent;
  static const Color emeraldGreen = primary;
  static const Color textPrimary = white;
  static const Color textSecondary = secondaryText;
  static const Color textHint = mutedText;
  static const Color cardBorder = border;
  static const Color backgroundTop = background;
  static const Color backgroundBottom = surface;
  static const Color cardBackgroundElevated = elevated;
  static const Color star = warning;
  static const Color weatherCard = elevated;

  static const Color buttonTextColor = onPrimary;
  static const Color buttonDisabled = elevated;

  static const Color stepActive = primary;
  static const Color stepDone = accent;
  static const Color stepInactive = border;

  static const Color snackBarError = error;
  static const Color snackBarSuccess = primary;
  static const Color snackBarInfo = accent;

  static const Color langSelectedBg = Color(0x2600E676);
  static const Color langUnselectedBg = surface;
  static const Color langSelectedBorder = primary;

  static const Color dropdownSelected = primary;
  static const Color dropdownUnselected = surface;
}
