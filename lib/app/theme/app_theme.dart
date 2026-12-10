import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

// Central theme entrypoint for the StarNyx Obsidian Lumina visual baseline.
abstract final class AppTheme {
  /// Cupertino pickers (time, date, wheel): mono digits with tabular figures
  /// so values don't jitter while scrolling.
  static const CupertinoThemeData cupertino = CupertinoThemeData(
    brightness: Brightness.dark,
    primaryColor: AppColors.primary,
    textTheme: CupertinoTextThemeData(
      textStyle: TextStyle(
        fontFamily: AppFonts.body,
        color: AppColors.textPrimary,
        fontSize: 16,
      ),
      pickerTextStyle: TextStyle(
        fontFamily: AppFonts.headline,
        color: AppColors.textPrimary,
        fontSize: 21,
        fontWeight: FontWeight.w500,
        fontFeatures: AppFonts.tabularFigures,
      ),
      dateTimePickerTextStyle: TextStyle(
        fontFamily: AppFonts.headline,
        color: AppColors.textPrimary,
        fontSize: 21,
        fontWeight: FontWeight.w500,
        fontFeatures: AppFonts.tabularFigures,
      ),
    ),
  );

  static ThemeData dark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primary,
      onPrimaryContainer: AppColors.onPrimary,
      secondary: AppColors.lavender,
      onSecondary: AppColors.background,
      secondaryContainer: AppColors.lavender,
      onSecondaryContainer: AppColors.background,
      tertiary: AppColors.info,
      onTertiary: AppColors.background,
      tertiaryContainer: AppColors.info,
      onTertiaryContainer: AppColors.background,
      error: AppColors.destructive,
      onError: AppColors.background,
      errorContainer: AppColors.destructive,
      onErrorContainer: AppColors.background,
      surface: AppColors.surfaceLevel1,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.background,
      surfaceContainerLow: AppColors.surfaceLevel1,
      surfaceContainer: AppColors.surfaceLevel2,
      surfaceContainerHigh: AppColors.surfaceActive,
      surfaceContainerHighest: AppColors.track,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.border,
      outlineVariant: AppColors.borderSubtle,
      shadow: AppColors.black,
      scrim: AppColors.black,
      inverseSurface: AppColors.textPrimary,
      onInverseSurface: AppColors.background,
      inversePrimary: AppColors.primary,
    );

    const headline = AppFonts.headline;
    const body = AppFonts.body;

    // Nocturne type scale (STX-N002). Every slot the app reads must be listed
    // here: an unlisted slot falls back to Material's default (platform) font.
    const textTheme = TextTheme(
      // Display year ("2026" on Home).
      displayLarge: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 44,
        fontWeight: FontWeight.w700,
        height: 1.0,
        letterSpacing: -1.5,
        fontFeatures: AppFonts.tabularFigures,
      ),
      // Onboarding headline.
      displayMedium: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -1,
      ),
      // Page title (Tổng quan, Nhật ký, Cài đặt, Chòm sao của bạn).
      displaySmall: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.8,
      ),
      headlineLarge: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.56,
      ),
      // Ring value.
      headlineMedium: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.2,
        fontFeatures: AppFonts.tabularFigures,
      ),
      // Metric (stat cards).
      headlineSmall: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        height: 1.2,
        fontFeatures: AppFonts.tabularFigures,
      ),
      // Secondary metric (Overview ring card).
      titleLarge: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.25,
        fontFeatures: AppFonts.tabularFigures,
      ),
      // Card title.
      titleMedium: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      titleSmall: TextStyle(
        fontFamily: body,
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: TextStyle(
        fontFamily: body,
        color: AppColors.textSecondary,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      bodyMedium: TextStyle(
        fontFamily: body,
        color: AppColors.textSecondary,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      // Caption.
      bodySmall: TextStyle(
        fontFamily: body,
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      // Button label (Material buttons read labelLarge).
      labelLarge: TextStyle(
        fontFamily: headline,
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      // Small.
      labelMedium: TextStyle(
        fontFamily: body,
        color: AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.35,
        fontFeatures: AppFonts.tabularFigures,
      ),
      // Section label (overline); callers uppercase the text.
      labelSmall: TextStyle(
        fontFamily: body,
        color: AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: 0.6,
        fontFeatures: AppFonts.tabularFigures,
      ),
    );

    const buttonLabel = TextStyle(
      fontFamily: headline,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    const pill = StadiumBorder();
    const hairline = BorderSide(color: AppColors.borderSubtle);
    final sheetShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.sheet),
      side: hairline,
    );

    return ThemeData(
      useMaterial3: true,
      cupertinoOverrideTheme: cupertino,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      shadowColor: AppColors.black,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: headline,
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceLevel1,
        margin: EdgeInsets.zero,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderSubtle,
        space: 1,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          disabledForegroundColor: AppColors.textTertiary,
          textStyle: buttonLabel,
          shape: pill,
          minimumSize: const Size(AppSize.iconButton, AppSize.iconButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.track,
          disabledForegroundColor: AppColors.textTertiary,
          textStyle: buttonLabel.copyWith(fontWeight: FontWeight.w700),
          shape: pill,
          minimumSize: const Size(AppSize.iconButton, AppSize.iconButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surfaceLevel1,
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textTertiary,
          textStyle: buttonLabel,
          shape: pill,
          side: hairline,
          minimumSize: const Size(AppSize.iconButton, AppSize.iconButton),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceLevel1,
        surfaceTintColor: Colors.transparent,
        barrierColor: AppColors.black.withValues(alpha: 0.78),
        shape: sheetShape,
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceLevel1,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: hairline,
        ),
        textStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
        labelTextStyle: WidgetStatePropertyAll<TextStyle?>(
          textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceLevel2,
        selectedColor: AppColors.track,
        disabledColor: AppColors.surfaceLevel1,
        side: hairline,
        shape: pill,
        showCheckmark: false,
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: 6,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onPrimary
              : AppColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.track,
        ),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.track,
        circularTrackColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.surfaceLevel1,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.fromBorderSide(hairline),
        ),
        textStyle: textTheme.labelMedium?.copyWith(
          color: AppColors.textPrimary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceLevel1,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      // Fields that keep the theme border are single-line (search, tags,
      // passphrases), so they are pills like the rest of the controls.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLevel2,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textTertiary,
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.destructive),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 14,
        ),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          borderSide: hairline,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          borderSide: hairline,
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          borderSide: BorderSide(color: AppColors.borderStrong, width: 1.4),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          borderSide: BorderSide(color: AppColors.destructive),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
          borderSide: BorderSide(color: AppColors.destructive, width: 1.4),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceLevel1,
        modalBackgroundColor: AppColors.surfaceLevel1,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.borderStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
          side: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceLevel1,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.track,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: body,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.6,
            color: selected ? AppColors.textPrimary : AppColors.textTertiary,
            fontFeatures: AppFonts.tabularFigures,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.primary : AppColors.textTertiary,
            size: 22,
          );
        }),
      ),
    );
  }
}
