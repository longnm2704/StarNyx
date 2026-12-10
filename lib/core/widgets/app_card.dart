import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

/// `surfaceLevel1` surface, no border by default: the standard content card.
///
/// Clips its child, so InkWell rows inside get rounded ripples. Pass
/// `padding: null` when the children bring their own insets.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.padding = AppSpacing.cardPadding,
    this.radius = AppRadius.card,
    this.color = AppColors.surfaceLevel1,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color color;

  /// 1px border color; null draws no border.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!),
      ),
      child: padding == null ? child : Padding(padding: padding!, child: child),
    );
  }
}
