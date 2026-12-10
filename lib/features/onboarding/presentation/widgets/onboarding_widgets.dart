import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

// Pieces shared by the onboarding steps 2/3 and 3/3.

/// Back chevron, mono step label and "Skip".
class OnboardingHeader extends StatelessWidget {
  const OnboardingHeader({
    required this.step,
    required this.onBack,
    required this.onSkip,
    this.skipLabel,
    super.key,
  });

  /// Localized step label, e.g. "BƯỚC 2/3".
  final String step;

  /// Null while a step is busy (disables both actions).
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  /// Defaults to "Skip".
  final String? skipLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.pageTop,
        AppSpacing.pageHorizontal,
        0,
      ),
      child: Row(
        children: <Widget>[
          AppCircleIconButton(
            key: const Key('onboarding-back'),
            icon: HugeIconsStrokeRounded.strokeRoundedArrowLeft01,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              step,
              style: textTheme.labelSmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Flexible(
            child: TextButton(
              key: const Key('onboarding-skip'),
              onPressed: onSkip,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                textStyle: textTheme.bodyMedium,
              ),
              child: Text(
                skipLabel ?? 'onboarding.skip'.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gold status dot followed by a label.
class OnboardingDotLabel extends StatelessWidget {
  const OnboardingDotLabel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(child: child),
      ],
    );
  }
}

class OnboardingSymbolTile extends StatelessWidget {
  const OnboardingSymbolTile({
    required this.symbol,
    required this.color,
    super.key,
  });

  final String symbol;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      alignment: Alignment.center,
      child: AppIcon(
        icon: HabitSymbols.iconFor(symbol),
        color: color,
        size: 22,
        strokeWidth: 2,
      ),
    );
  }
}
