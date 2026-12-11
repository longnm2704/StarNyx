import 'package:flutter/material.dart';

// Nocturne palette (docs/ISSUES.md STX-N001, docs/designs/source/*.dc.html).
abstract final class AppColors {
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  // Canvas and surface tiers.
  static const background = Color(0xFF070A17);
  static const surfaceSunken = Color(0xFF0B1022); // year-grid card
  static const surfaceLevel1 = Color(0xFF0E1326); // cards, inputs, icon buttons
  static const surfaceLevel2 = Color(0xFF151B33); // tiles inside cards
  static const surfaceActive = Color(0xFF121833); // active habit card
  static const navBar = Color(0xEB11162C); // rgba(17,22,44,0.92)

  // Tracks and day dots.
  static const track = Color(0xFF1C2342); // progress tracks, heatmap empty
  static const dotMissed = Color(0xFF2A3152);
  static const dotFuture = Color(0xFF1A2040);

  // Borders: rgba(180,190,255, 0.08 / 0.12 / 0.16).
  static const borderSubtle = Color(0x14B4BEFF);
  static const border = Color(0x1FB4BEFF);
  static const borderStrong = Color(0x29B4BEFF);

  // Text.
  static const textPrimary = Color(0xFFEEF0FA);
  static const textSecondary = Color(0xFFA3A9C6);
  static const textTertiary = Color(0xFF7D85AA);
  static const textDisabled = Color(0xFF4A5070);

  // Accent: starlight gold. Glows use [primary] as a blur shadow color.
  static const primary = Color(0xFFF4C46A);
  static const onPrimary = Color(0xFF1A1405);
  static const primarySoft = Color(0x24F4C46A); // primary @ 14 %

  static const lavender = Color(0xFFB49CFF);
  static const info = Color(0xFF6FD3E8); // ice: privacy card, storage bar
  static const destructive = Color(0xFFFF8FA3); // rose: delete text

  static const List<String> starnyxPresetColorHexes = <String>[
    '#F4C46A', // gold
    '#B49CFF', // lavender
    '#6FD3E8', // ice blue
    '#FF8FA3', // rose
  ];
}

/// Accent of the whole UI: the active habit's color, gold without one
/// (STX-F013). Brand surfaces (splash, zodiac wheel, notification icon) keep
/// [AppColors.primary].
extension AccentColors on BuildContext {
  Color get accent => Theme.of(this).colorScheme.primary;

  /// [accent] at 14 %, like [AppColors.primarySoft].
  Color get accentSoft => accent.withValues(alpha: 0.14);
}
