import 'package:flutter/material.dart';

import 'app_tokens.dart';
import 'text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: NexvoltColors.primaryDark,
      onPrimary: Colors.white,
      primaryContainer: NexvoltColors.primaryLight,
      onPrimaryContainer: NexvoltColors.primaryDark,
      secondary: NexvoltColors.accent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFD1FAE5),
      onSecondaryContainer: NexvoltColors.primaryDark,
      tertiary: NexvoltColors.navy,
      onTertiary: Colors.white,
      error: NexvoltColors.error,
      onError: Colors.white,
      errorContainer: Color(0xFFFEE2E2),
      onErrorContainer: NexvoltColors.error,
      surface: NexvoltColors.lightSurface,
      onSurface: NexvoltColors.lightText,
      surfaceContainerLowest: NexvoltColors.lightSurface,
      surfaceContainerLow: NexvoltColors.lightBackground,
      surfaceContainer: NexvoltColors.lightSurfaceMuted,
      surfaceContainerHigh: Color(0xFFE2EBE5),
      surfaceContainerHighest: Color(0xFFCFDCD4),
      onSurfaceVariant: NexvoltColors.lightSecondaryText,
      outline: NexvoltColors.lightBorder,
      outlineVariant: NexvoltColors.lightBorder,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: NexvoltColors.lightBackground,
      cardBg: NexvoltColors.lightSurface,
      borderColor: NexvoltColors.lightBorder,
      navBg: NexvoltColors.lightSurface,
      navInactive: NexvoltColors.lightSecondaryText,
      inputFill: NexvoltColors.lightSurface,
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: NexvoltColors.primary,
      onPrimary: NexvoltColors.darkBackground,
      primaryContainer: Color(0xFF0D3822),
      onPrimaryContainer: NexvoltColors.primaryLight,
      secondary: NexvoltColors.accent,
      onSecondary: NexvoltColors.darkBackground,
      secondaryContainer: Color(0xFF133324),
      onSecondaryContainer: NexvoltColors.primaryLight,
      tertiary: NexvoltColors.primaryLight,
      onTertiary: NexvoltColors.darkBackground,
      error: NexvoltColors.darkError,
      onError: NexvoltColors.darkBackground,
      errorContainer: Color(0xFF3D1417),
      onErrorContainer: NexvoltColors.darkError,
      surface: NexvoltColors.darkSurface,
      onSurface: NexvoltColors.darkText,
      surfaceContainerLowest: NexvoltColors.darkBackground,
      surfaceContainerLow: NexvoltColors.darkSurface,
      surfaceContainer: Color(0xFF131C17),
      surfaceContainerHigh: NexvoltColors.darkSurfaceElevated,
      surfaceContainerHighest: Color(0xFF223329),
      onSurfaceVariant: NexvoltColors.darkSecondaryText,
      outline: NexvoltColors.darkBorder,
      outlineVariant: Color(0x14FFFFFF),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: NexvoltColors.darkBackground,
      cardBg: NexvoltColors.darkSurface,
      borderColor: NexvoltColors.darkBorder,
      navBg: NexvoltColors.darkSurface,
      navInactive: NexvoltColors.darkMutedText,
      inputFill: NexvoltColors.darkSurface,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color cardBg,
    required Color borderColor,
    required Color navBg,
    required Color navInactive,
    required Color inputFill,
  }) {
    final textTheme = AppTextStyles.buildTextTheme(
      onSurface: scheme.onSurface,
      onSurfaceVariant: scheme.onSurfaceVariant,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: textTheme,
      dividerColor: borderColor,
      cardColor: cardBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: scheme.onSurface),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: borderColor),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: navBg,
        elevation: 0,
        indicatorColor: scheme.primary.withValues(alpha: 0.14),
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return IconThemeData(
            color: active ? scheme.primary : navInactive,
            size: 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? scheme.primary : navInactive,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          textStyle: textTheme.labelLarge,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md + 2,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: borderColor),
          textStyle: textTheme.labelLarge,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md + 2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: textTheme.labelLarge,
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: scheme.primary,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(
          color: scheme.error,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: borderColor),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBg,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        labelStyle: textTheme.labelMedium,
      ),
    );
  }
}
