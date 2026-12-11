import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';

/// 36px pill filter chip. Selected: `textPrimary` fill with canvas text;
/// unselected: transparent with a 1px `borderStrong`. Vertical padding keeps
/// the tap target at 44px.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        right: AppSpacing.xs,
        top: (AppSize.iconButton - AppSize.filterChip) / AppSpacing.micro,
        bottom: (AppSize.iconButton - AppSize.filterChip) / AppSpacing.micro,
      ),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.textPrimary : Colors.transparent,
          shape: StadiumBorder(
            side: selected
                ? BorderSide.none
                : const BorderSide(color: AppColors.borderStrong),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.filterChip),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xxs,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: selected
                          ? AppColors.background
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
