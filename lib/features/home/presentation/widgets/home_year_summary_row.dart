import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

/// Year header: the 44px year with prev/next buttons, then
/// `{sign} · {N} stars lit · {N} days left`. The "Today" chip shows only
/// when [onJumpToTodayPressed] is set (a day other than today is selected).
class HomeYearSummaryRow extends StatelessWidget {
  const HomeYearSummaryRow({
    required this.viewedYear,
    required this.signName,
    required this.litCount,
    required this.daysLeft,
    required this.accentColor,
    required this.onPreviousYearPressed,
    required this.onNextYearPressed,
    required this.onJumpToTodayPressed,
    super.key,
  });

  final int viewedYear;

  /// Zodiac name of the habit's sign, or its title for a legacy symbol.
  final String signName;
  final int litCount;
  final int daysLeft;
  final Color accentColor;
  final VoidCallback? onPreviousYearPressed;
  final VoidCallback? onNextYearPressed;
  final VoidCallback? onJumpToTodayPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = textTheme.bodyMedium;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    key: const Key('home-viewed-year-label'),
                    '$viewedYear',
                    maxLines: 1,
                    style: textTheme.displayLarge,
                  ),
                ),
              ),
            ),
            if (onJumpToTodayPressed != null)
              AppFilterChip(
                key: const Key('home-jump-today-button'),
                label: 'home.reset_current_date'.tr(),
                selected: false,
                onTap: onJumpToTodayPressed!,
              ),
            _YearButton(
              buttonKey: const Key('home-previous-year-button'),
              icon: HugeIconsStrokeRounded.strokeRoundedArrowLeft01,
              semanticsLabel: 'home.previous_year_semantics'.tr(),
              onPressed: onPreviousYearPressed,
            ),
            const SizedBox(width: AppSpacing.xxs),
            _YearButton(
              buttonKey: const Key('home-next-year-button'),
              icon: HugeIconsStrokeRounded.strokeRoundedArrowRight01,
              semanticsLabel: 'home.next_year_semantics'.tr(),
              onPressed: onNextYearPressed,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.snug),
        Text.rich(
          key: const Key('home-year-subtitle'),
          TextSpan(
            style: subtitle,
            children: <TextSpan>[
              TextSpan(
                text: signName,
                style: subtitle?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(text: ' · ${'home.sign_and_lit'.plural(litCount)}'),
              TextSpan(
                text:
                    ' · $daysLeft ${'home.days_left_suffix'.plural(daysLeft)}',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 44px transparent circle; disabled glyphs use `textDisabled`.
class _YearButton extends StatelessWidget {
  const _YearButton({
    required this.buttonKey,
    required this.icon,
    required this.semanticsLabel,
    required this.onPressed,
  });

  final Key buttonKey;
  final List<List<dynamic>> icon;
  final String semanticsLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: buttonKey,
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: AppSize.iconButton,
            child: Center(
              child: AppIcon(
                icon: icon,
                size: 18,
                color: onPressed == null
                    ? AppColors.textDisabled
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
