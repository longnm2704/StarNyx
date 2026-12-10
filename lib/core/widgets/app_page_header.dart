import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';

import 'app_circle_icon_button.dart';

/// Header for pushed pages (backup, about, journal detail/editor, habit
/// list). A 44px back circle on the left and [trailing] actions on the right.
///
/// Default: the 32px page title (and [subtitle]) sits below that row.
/// [centerTitle]: a 16/600 title centered in the row (editors, forms).
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    required this.title,
    required this.onBack,
    super.key,
    this.backKey,
    this.backTooltip,
    this.backIcon = HugeIconsStrokeRounded.strokeRoundedArrowLeft01,
    this.subtitle,
    this.trailing,
    this.centerTitle = false,
  });

  final String title;
  final VoidCallback onBack;
  final Key? backKey;
  final String? backTooltip;

  /// Glyph of the back circle; pass a cancel glyph for close (×).
  final List<List<dynamic>> backIcon;
  final String? subtitle;
  final Widget? trailing;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final back = AppCircleIconButton(
      key: backKey,
      icon: backIcon,
      tooltip:
          backTooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onBack,
    );
    final subtitleText = subtitle == null
        ? null
        : Text(
            subtitle!,
            textAlign: centerTitle ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.bodyMedium,
          );

    if (centerTitle) {
      return Row(
        children: <Widget>[
          back,
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                ?subtitleText,
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          // Mirrors the back circle so the title stays centered.
          trailing ?? const SizedBox(width: AppSize.iconButton),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            back,
            const Spacer(),
            if (trailing != null) Flexible(child: trailing!),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.displaySmall,
        ),
        if (subtitleText != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xxs),
          subtitleText,
        ],
      ],
    );
  }
}
