import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/starnyx.dart';
import 'package:starnyx/features/onboarding/presentation/widgets/onboarding_widgets.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

/// Onboarding completion (`hoan_tat_onboarding`): recaps the habits that
/// STX-U022 just created. [onDone] lands on the Habits tab without lighting
/// anything — the first check-in stays the user's own tap.
///
/// The mockup's "1 / 365 days" progress row is dropped: nothing is lit yet,
/// so the number would be made up.
class OnboardingCompletePage extends StatelessWidget {
  const OnboardingCompletePage({
    required this.habits,
    required this.onDone,
    super.key,
  });

  final List<StarNyx> habits;

  /// Enters the app. Back / system back do the same: the habits are already
  /// saved, so there is nothing to undo here.
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onDone();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.contentMaxWidth,
              ),
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.xxs,
                        AppSpacing.pageHorizontal,
                        AppSpacing.sm,
                      ),
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xxs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLevel1,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: AppColors.borderSubtle,
                                  ),
                                ),
                                child: OnboardingDotLabel(
                                  child: Text(
                                    'onboarding.complete.overline'.tr(),
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Center(
                          child: ExcludeSemantics(
                            child: ZodiacWheel(
                              size: 200,
                              highlighted: habits.isEmpty
                                  ? 'pisces'
                                  : habits.first.icon,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text.rich(
                          TextSpan(
                            children: <InlineSpan>[
                              TextSpan(
                                text: 'onboarding.complete.title_lead'.tr(),
                              ),
                              TextSpan(
                                text: 'onboarding.complete.title_emphasis'.tr(),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: textTheme.displayMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'onboarding.complete.subtitle'.tr(),
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _CommitmentCard(habits: habits),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageHorizontal,
                      AppSpacing.sm,
                      AppSpacing.pageHorizontal,
                      AppSpacing.sm,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AppPrimaryButton(
                          key: const Key('onboarding-complete-done'),
                          label: 'onboarding.complete.cta'.tr(),
                          onPressed: onDone,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'onboarding.complete.footer'.tr(),
                          textAlign: TextAlign.center,
                          style: textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your habits": one 52px row per created habit with its glyph and the
/// reminder time.
class _CommitmentCard extends StatelessWidget {
  const _CommitmentCard({required this.habits});

  final List<StarNyx> habits;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'onboarding.complete.commitment'.tr(),
          style: textTheme.labelSmall,
        ),
        const SizedBox(height: AppSpacing.cozy),
        Material(
          color: AppColors.surfaceLevel1,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.group),
          ),
          child: Column(
            children: <Widget>[
              for (final (i, habit) in habits.indexed) ...<Widget>[
                if (i > 0)
                  const Divider(height: 1, color: AppColors.borderSubtle),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: <Widget>[
                        AppIcon(
                          icon: HabitSymbols.iconFor(habit.icon),
                          color: starnyxColorFromHex(habit.color),
                          size: 20,
                          strokeWidth: 2,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            habit.title,
                            style: textTheme.bodyLarge?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (habit.reminderTime case final time?)
                          Text(
                            time,
                            style: textTheme.bodyLarge?.copyWith(
                              fontFeatures: AppFonts.tabularFigures,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
