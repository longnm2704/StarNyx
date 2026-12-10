# StarNyx Brand Assets

This directory contains the master brand assets for StarNyx Nocturne redesign.

## Source Files

| File | Description |
|------|-------------|
| `starnyx_wheel.svg` | Master mark (1024×1024): zodiac wheel with gradient background |
| `starnyx_mark_mono.svg` | Simplified mark (1024×1024): ring + dot + sparkle, white on transparent (scaled 0.89 to fit 640px circle) |
| `icon_background.svg` | Adaptive icon background (1024×1024): gradient + 5 stars only, no wheel |
| `icon_foreground.svg` | Foreground for adaptive icon (wheel scaled to ≤640px circle, scale 0.745) |
| `splash_wheel.svg` | Native splash wheel (1040×1040 transparent, wheel at 4× of 260pt) |
| `splash_android12.svg` | Android 12+ splash wheel (1152×1152 transparent, wheel inside 768px circle, scale 0.805) |

## Exported PNGs (committed)

| File | Size | Use Case |
|------|------|----------|
| `icon_1024.png` | 1024×1024 | iOS App Store, Play Store |
| `icon_background_1024.png` | 1024×1024 | Android adaptive background (gradient + stars only) |
| `icon_foreground_1024.png` | 1024×1024 | Android adaptive foreground |
| `icon_monochrome_1024.png` | 1024×1024 | Android 13+ themed icon |
| `splash_wheel.png` | 1040×1040 | Native splash image (iOS + Android pre-12) |
| `splash_android12.png` | 1152×1152 | Android 12+ splash icon |

## Regeneration Commands

All PNGs are generated from SVGs using `rsvg-convert` (librsvg). Install with `brew install librsvg` on macOS.

```bash
# Master icon (opaque, gradient background + mark)
rsvg-convert -w 1024 -h 1024 starnyx_wheel.svg -o icon_1024.png

# Adaptive background (gradient + stars only, NO wheel)
rsvg-convert -w 1024 -h 1024 icon_background.svg -o icon_background_1024.png

# Adaptive foreground (wheel scaled to ≤640px safe zone, scale 0.745)
rsvg-convert -w 1024 -h 1024 icon_foreground.svg -o icon_foreground_1024.png

# Monochrome / themed icon (simplified mark, scaled 0.89 to fit 640px circle)
rsvg-convert -w 1024 -h 1024 starnyx_mark_mono.svg -o icon_monochrome_1024.png

# Native splash wheel (1040×1040 = 4× 260pt)
rsvg-convert -w 1040 -h 1040 splash_wheel.svg -o splash_wheel.png

# Android 12+ splash wheel (1152×1152, wheel inside 768px circle, scale 0.805)
rsvg-convert -w 1152 -h 1152 splash_android12.svg -o splash_android12.png

# Visual check previews
rsvg-convert -w 180 -h 180 starnyx_wheel.svg -o preview/icon_180.png
rsvg-convert -w 60 -h 60 starnyx_wheel.svg -o preview/icon_60.png
rsvg-convert -w 40 -h 40 starnyx_wheel.svg -o preview/icon_40.png
```

## Design Specifications

### The Mark (starnyx_wheel.svg)
- 1024×1024 box
- Background: radial gradient `#1D2350` (center, 40% from top) → `#070A17` with 5 faint stars `#EEF0FA` @ 55%
- Center: 4-point gold sparkle (`#F4C46A`, ≈276px tip-to-tip) on gold @ 10% disc r=140, soft gold radial glow r=200
- Dashed ring at r=232 (`#B4BEFF` @ 18%, dash 6/gap 18)
- Outer ring at r=420 (`#B4BEFF` @ 16%, 5px)
- 12 zodiac glyphs ≈96px each on r=330: Aries at 12 o'clock, clockwise; stroke `#7D85AA`; Pisces in gold `#F4C46A` with glow r=70
- Glyphs use Hugeicons `strokeRoundedZodiac*` paths (v4.4.0)

### Adaptive Icon Background (icon_background.svg)
- 1024×1024 box
- Background: radial gradient `#1D2350` (center, 40% from top) → `#070A17`
- 5 faint stars `#EEF0FA` @ 55% opacity
- NO wheel elements (rings, glyphs, sparkle)

### Simplified Mark (starnyx_mark_mono.svg)
- Ring r=330 (56px stroke)
- Dot r=64 at 12 o'clock
- 4-point sparkle
- White on transparent
- Scaled by 0.89 to fit inside 640px circle (α bbox ≤ 640px)

### Adaptive Icon Foreground (icon_foreground.svg)
- Wheel scaled to fit ≤640px circle (66/108 × 1024 ≈ 626px)
- Scale factor: 313/420 ≈ 0.745 (outer ring r=420 → r≈313)

### Splash Wheel (splash_wheel.svg)
- 1040×1040 transparent (4× of 260pt native splash size)
- Same wheel as mark, no background

### Android 12 Splash (splash_android12.svg)
- 1152×1152 transparent
- Wheel inside 768px circle (radius 384)
- Scale factor: 0.805 (outer ring r=420 * 1.125 * 0.805 ≈ 381px < 384)
- α bbox ≤ 768px

## Visual Check
Preview renders at 1024, 180, 60, and 40px are in `preview/`. Glyphs may read as texture at ≤60px (accepted); sparkle and rings must stay crisp.

## Dependencies
- Hugeicons 4.4.0 for zodiac glyph paths (`strokeRoundedZodiacAries` through `strokeRoundedZodiacPisces`)
- No `<filter>` elements; glows are radial gradients for consistent rendering across exporters