import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';

import 'app_primary_button.dart';
import 'app_icon.dart';

// Shared empty-state card for screens that have no content yet.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.title,
    required this.message,
    super.key,
    this.icon = HugeIconsStrokeRounded.strokeRoundedSparkles,
    this.actionLabel,
    this.onActionPressed,
  });

  final List<List<dynamic>> icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.surfaceLevel1,
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceLevel2,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Center(
              child: AppIcon(
                icon: icon,
                size: 28,
                color: AppColors.primary,
                semanticsLabel: title,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onActionPressed != null) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            AppPrimaryButton(label: actionLabel!, onPressed: onActionPressed!),
          ],
        ],
      ),
    );
  }
}

/// Title, body and a gold "+" CTA for the Nocturne empty views (STX-N026).
/// Centered text, a full-width CTA below; the caller supplies page padding.
class AppEmptyBlock extends StatelessWidget {
  const AppEmptyBlock({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onActionPressed,
    super.key,
    this.titleSize = 22,
    this.ctaKey,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onActionPressed;
  final double titleSize;
  final Key? ctaKey;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Column(
            children: <Widget>[
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(fontSize: titleSize),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.loose),
        AppPrimaryButton(
          key: ctaKey,
          label: actionLabel,
          icon: HugeIconsStrokeRounded.strokeRoundedAdd01,
          onPressed: onActionPressed,
        ),
      ],
    );
  }
}
