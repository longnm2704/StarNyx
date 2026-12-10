import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

import 'app_icon.dart';

/// 44px `surfaceLevel1` circle with a 1px border holding a 20px glyph:
/// back, close, search, year prev/next. A null [onPressed] renders it
/// disabled with a `textDisabled` glyph.
class AppCircleIconButton extends StatelessWidget {
  const AppCircleIconButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    super.key,
    this.color = AppColors.textPrimary,
  });

  final List<List<dynamic>> icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: AppColors.surfaceLevel1,
          shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: AppSize.iconButton,
              child: Center(
                child: AppIcon(
                  icon: icon,
                  size: 20,
                  color: onPressed == null ? AppColors.textDisabled : color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
