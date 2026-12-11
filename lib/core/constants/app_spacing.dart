import 'package:flutter/widgets.dart';

/// The one spacing system (STX-F010). Screens and shared widgets use these
/// tokens instead of numeric literals.
///
/// | Token            | Value        | Use                                       |
/// |------------------|--------------|-------------------------------------------|
/// | `pageHorizontal` | 20           | Side padding on every screen, sheets too  |
/// | `pageTop`        | 12           | Below the safe area, above the header row |
/// | `headerToContent`| 16           | Header -> first block                     |
/// | `section`        | 24           | Gap between sections                      |
/// | `stack`          | 12           | Gap between cards in a list               |
/// | `tight`          | 8            | Gap between chips / tiles                 |
/// | `cardPadding`    | 16 all       | Standard cards and rows                   |
/// | `cardHeroPadding`| 18 all       | Hero cards (ring, grid, export/import)    |
/// | `cardRowPadding` | 14 v x 16 h  | List-row cards                            |
/// | `navInset`       | 16 / 24 bot  | Floating nav                              |
/// | `sheetPadding`   | 10 20 34     | Sheets                                    |
/// | `ctaBottom`      | 24 + SA      | Pinned CTA on non-tab pages               |
///
/// The odd scale steps (`micro` .. `airy`) are for gaps inside a component
/// (icon/label, badge padding); prefer the semantic tokens above for layout.
abstract final class AppSpacing {
  // Scale.
  static const micro = 2.0;
  static const xxs = 4.0;
  static const snug = 6.0;
  static const xs = 8.0;
  static const cozy = 10.0;
  static const sm = 12.0;
  static const comfy = 14.0;
  static const md = 16.0;
  static const roomy = 18.0;
  static const loose = 20.0;
  static const lg = 24.0;
  static const airy = 28.0;
  static const xl = 32.0;
  static const xxl = 48.0;

  // Layout contract.
  static const pageHorizontal = 20.0;
  static const pageTop = 12.0; // Top padding below the safe area.
  static const headerToContent = md;
  static const section = lg;
  static const stack = sm;
  static const tight = xs;
  static const ctaBottom = lg;

  static const cardPadding = EdgeInsets.all(md);
  static const cardHeroPadding = EdgeInsets.all(roomy);
  static const cardRowPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: comfy,
  );
  static const inputContentPadding = EdgeInsets.symmetric(
    horizontal: md,
    vertical: md,
  );

  static const navInset = EdgeInsets.fromLTRB(md, 0, md, lg);
  static const sheetPadding = EdgeInsets.fromLTRB(
    pageHorizontal,
    cozy,
    pageHorizontal,
    sheetBottom,
  );
  static const sheetBottom = 34.0;
}
