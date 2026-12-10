import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

import 'app_icon.dart';
import 'app_loading_indicator.dart';

/// primary: accent fill + glow. outline: transparent, 1.5px accent border,
/// accent label (lit state). dashed: like outline with a dashed border
/// ("+ Thói quen mới"). ghost: `surfaceLevel1` + hairline. dark: canvas +
/// hairline (secondary actions on a card). destructive: rose fill.
enum AppPrimaryButtonVariant {
  primary,
  outline,
  dashed,
  ghost,
  dark,
  destructive,
}

// Nocturne CTA (STX-N003): 56px, radius 20, Space Grotesk 16/600 label,
// glyph icon slot, shadow `0 8 28 -8 accent` on the filled variant.
// [color] replaces the gold accent (habit-colored buttons). A null
// [onPressed] renders the disabled state; [isLoading] keeps the variant
// colors, swaps the [icon] for a spinner and ignores taps.
class AppPrimaryButton extends StatefulWidget {
  const AppPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = AppPrimaryButtonVariant.primary,
    this.height = AppSize.cta,
    this.icon,
    this.isLoading = false,
    this.color,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppPrimaryButtonVariant variant;
  final double height;
  final List<List<dynamic>>? icon;
  final bool isLoading;

  /// Accent for primary/outline/dashed; defaults to [AppColors.primary].
  final Color? color;

  /// Overrides the variant's label/icon color.
  final Color? foregroundColor;

  @override
  State<AppPrimaryButton> createState() => _AppPrimaryButtonState();
}

class _AppPrimaryButtonState extends State<AppPrimaryButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null || widget.isLoading;
  VoidCallback? get _onTap => widget.isLoading ? null : widget.onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = widget.color ?? AppColors.primary;
    final radius = BorderRadius.circular(AppRadius.group);

    final (
      Color fill,
      Color variantLabel,
      BoxBorder? border,
    ) = switch (widget.variant) {
      AppPrimaryButtonVariant.primary => (accent, AppColors.onPrimary, null),
      AppPrimaryButtonVariant.outline => (
        Colors.transparent,
        accent,
        Border.all(color: accent, width: 1.5),
      ),
      AppPrimaryButtonVariant.dashed => (Colors.transparent, accent, null),
      AppPrimaryButtonVariant.ghost => (
        AppColors.surfaceLevel1,
        AppColors.textPrimary,
        Border.all(color: AppColors.border),
      ),
      AppPrimaryButtonVariant.dark => (
        AppColors.background,
        AppColors.textPrimary,
        Border.all(color: AppColors.border),
      ),
      AppPrimaryButtonVariant.destructive => (
        AppColors.destructive,
        AppColors.background,
        null,
      ),
    };
    final filled = widget.variant == AppPrimaryButtonVariant.primary;
    final Color labelColor = !_enabled
        ? AppColors.textDisabled
        : widget.foregroundColor ?? variantLabel;

    Widget body = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: _onTap,
        // Min height so large text scales grow the button instead of
        // clipping the label.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: double.infinity,
            minHeight: widget.height,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xs,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (widget.isLoading)
                    AppLoadingIndicator.small(color: labelColor)
                  else if (widget.icon != null)
                    AppIcon(icon: widget.icon!, size: 20, color: labelColor),
                  if (widget.isLoading || widget.icon != null)
                    const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: labelColor),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (widget.variant == AppPrimaryButtonVariant.dashed) {
      body = CustomPaint(
        painter: _DashedBorderPainter(
          color: (_enabled ? accent : AppColors.textDisabled).withValues(
            alpha: 0.45,
          ),
          radius: AppRadius.group,
        ),
        child: body,
      );
    }

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = _onTap != null),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: AppDurations.press,
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _enabled || !filled ? fill : AppColors.track,
            borderRadius: radius,
            border: border,
            boxShadow: filled && _enabled
                ? <BoxShadow>[
                    BoxShadow(
                      color: accent,
                      offset: const Offset(0, 8),
                      blurRadius: 28,
                      spreadRadius: -8,
                    ),
                  ]
                : null,
          ),
          child: body,
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 1.5;
    const dash = 6.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
