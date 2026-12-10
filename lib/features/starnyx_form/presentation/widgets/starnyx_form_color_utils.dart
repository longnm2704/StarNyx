import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

Color starnyxColorFromHex(String hex) {
  final normalized = normalizeStarnyxHex(hex).replaceFirst('#', '');
  final value = int.tryParse('FF$normalized', radix: 16);
  return value == null ? AppColors.primary : Color(value);
}

String normalizeStarnyxHex(String value) {
  final normalized = value.trim().toUpperCase();
  if (normalized.startsWith('#') && normalized.length == 7) {
    return normalized;
  }

  if (normalized.length == 6) {
    return '#$normalized';
  }

  return starnyxHexFromColor(AppColors.primary);
}

String starnyxHexFromColor(Color color) {
  final rgb = color.toARGB32() & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// WCAG contrast ratio between two opaque colors.
double starnyxContrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

/// Label color for text on a habit-colored [fill]: `onPrimary` when it
/// reaches 4.5:1, otherwise whichever of `onPrimary` / `textPrimary` reads
/// better.
Color starnyxLabelColorOn(Color fill) {
  final dark = starnyxContrastRatio(AppColors.onPrimary, fill);
  if (dark >= 4.5) return AppColors.onPrimary;
  return starnyxContrastRatio(AppColors.textPrimary, fill) > dark
      ? AppColors.textPrimary
      : AppColors.onPrimary;
}
