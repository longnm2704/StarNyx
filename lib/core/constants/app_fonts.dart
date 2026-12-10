import 'package:flutter/painting.dart';

/// Font families bundled with the app (see `pubspec.yaml` `fonts:` section).
///
/// Nocturne uses two families:
/// - [headline] Space Grotesk — display, titles, metrics, button labels.
/// - [body] Inter — body copy, captions, overline section labels.
abstract final class AppFonts {
  static const headline = 'Space Grotesk';
  static const body = 'Inter';

  // Display sizes above the text theme's largest slots (`displayLarge` 44).
  static const onboardingTitleSize = 36.0;
  static const heroMetricSize = 40.0;
  static const heroTimeSize = 44.0;

  /// Enables tabular (monospaced) figures so numeric metrics align.
  static const tabularFigures = [FontFeature.tabularFigures()];
}
