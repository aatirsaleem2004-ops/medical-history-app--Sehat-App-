import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// Centralized Material 3 theme for the Clinical Blue + White design system.
///
/// Every screen and widget should consume these tokens instead of
/// hardcoding colors, radii, or spacing.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.softBlue,
    onPrimaryContainer: AppColors.deepBlue,
    secondary: AppColors.deepBlue,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.veryLightBlue,
    onSecondaryContainer: AppColors.deepBlue,
    tertiary: AppColors.blood,
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.bloodSoft,
    onTertiaryContainer: AppColors.blood,
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorBg,
    onErrorContainer: AppColors.error,
    surface: AppColors.background,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.card,
    surfaceContainerHigh: AppColors.veryLightBlue,
    surfaceContainer: AppColors.softBlue,
    surfaceContainerLow: AppColors.card,
    surfaceContainerLowest: AppColors.card,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );

  const radiusCard = 24.0;
  const radiusControl = 16.0;

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: AppText.family,
    textTheme: const TextTheme(
      displayLarge: AppText.headlineXl,
      headlineLarge: AppText.headlineLg,
      headlineMedium: AppText.titleLg,
      headlineSmall: AppText.titleMd,
      titleLarge: AppText.titleSm,
      bodyLarge: AppText.bodyLg,
      bodyMedium: AppText.bodyMd,
      bodySmall: AppText.bodySm,
      labelLarge: AppText.labelLg,
      labelMedium: AppText.labelMd,
      labelSmall: AppText.labelSm,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
  );

  return base.copyWith(
    // ---- App bars ----
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.card,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.titleSm,
    ),

    // ---- Cards ----
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusCard),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      shadowColor: AppColors.textPrimary.withValues(alpha: 0.05),
    ),

    // ---- Buttons ----
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.softBlue,
        disabledForegroundColor: AppColors.textSecondary,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        textStyle: AppText.labelLg.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
        ),
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.deepBlue,
        textStyle: AppText.labelLg.copyWith(color: AppColors.deepBlue),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.deepBlue,
        minimumSize: const Size(0, 48),
        side: const BorderSide(color: AppColors.primary, width: 1.5),
        textStyle: AppText.labelLg.copyWith(color: AppColors.deepBlue),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusControl),
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.deepBlue,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: StadiumBorder(),
    ),

    // ---- Inputs ----
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      floatingLabelStyle:
          AppText.labelMd.copyWith(color: AppColors.deepBlue),
      labelStyle: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
      hintStyle: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
      errorStyle: AppText.bodySm.copyWith(color: AppColors.error),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: const BorderSide(color: AppColors.border, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: const BorderSide(color: AppColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusControl),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    ),

    // ---- Selection controls ----
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(Colors.white),
      side: const BorderSide(color: AppColors.border, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    radioTheme: const RadioThemeData(
      fillColor: WidgetStatePropertyAll(AppColors.primary),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.primary
            : AppColors.border,
      ),
    ),

    // ---- Chips ----
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.softBlue,
      selectedColor: AppColors.primary,
      labelStyle: AppText.labelMd,
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),

    // ---- Dialogs & sheets ----
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusCard),
      ),
      titleTextStyle: AppText.titleMd,
      contentTextStyle: AppText.bodyMd,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      showDragHandle: true,
    ),

    // ---- Feedback ----
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: AppText.bodyMd.copyWith(color: Colors.white),
      actionTextColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.softBlue,
      circularTrackColor: AppColors.softBlue,
    ),

    // ---- Navigation ----
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.softBlue,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => AppText.labelSm.copyWith(
          color: s.contains(WidgetState.selected)
              ? AppColors.deepBlue
              : AppColors.textSecondary,
          fontSize: 10,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? AppColors.deepBlue
              : AppColors.textSecondary,
        ),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AppColors.card,
      selectedIconTheme: IconThemeData(color: AppColors.deepBlue, size: 24),
      unselectedIconTheme:
          IconThemeData(color: AppColors.textSecondary, size: 24),
      selectedLabelTextStyle: AppText.labelMd,
      unselectedLabelTextStyle: AppText.labelMd,
      indicatorColor: AppColors.softBlue,
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.deepBlue,
      unselectedLabelColor: AppColors.textSecondary,
      indicatorColor: AppColors.primary,
      labelStyle: AppText.labelLg,
      unselectedLabelStyle: AppText.labelLg,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.deepBlue,
      textColor: AppColors.textPrimary,
    ),
  );
}
