import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

/// Onboarding step 1/3: welcome with the zodiac wheel (STX-N016).
class OnboardingWelcomePage extends StatelessWidget {
  const OnboardingWelcomePage({
    required this.onStart,
    required this.onSkip,
    required this.onRestore,
    super.key,
  });

  final VoidCallback onStart;
  final VoidCallback onSkip;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // The wheel gives way first on short screens (200px at 568, 300px at
    // 844) so the copy is never clipped.
    final wheelSize = (MediaQuery.sizeOf(context).height * 0.355).clamp(
      200.0,
      300.0,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: <Widget>[
          const _LavenderGlow(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.contentMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.pageTop,
                        AppSpacing.pageHorizontal,
                        0,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'onboarding.welcome.step'.tr(),
                              style: textTheme.labelSmall,
                            ),
                          ),
                          TextButton(
                            key: const Key('onboarding-skip'),
                            onPressed: onSkip,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              textStyle: textTheme.bodyMedium,
                            ),
                            child: Text('onboarding.skip'.tr()),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pageHorizontal,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const SizedBox(height: AppSpacing.xs),
                            Center(
                              child: Semantics(
                                label: 'onboarding.welcome.wheel_semantics'
                                    .tr(),
                                image: true,
                                child: ZodiacWheel(
                                  size: wheelSize,
                                  cycle: true,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'onboarding.welcome.title'.tr(),
                              style: textTheme.displayMedium,
                            ),
                            const SizedBox(height: AppSpacing.comfy),
                            Text(
                              'onboarding.welcome.body'.tr(),
                              style: textTheme.bodyLarge,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: <Widget>[
                                for (final key in const <String>[
                                  'onboarding.welcome.chip_offline',
                                  'onboarding.welcome.chip_no_account',
                                ])
                                  _Chip(label: key.tr()),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageHorizontal,
                        AppSpacing.xs,
                        AppSpacing.pageHorizontal,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          AppPrimaryButton(
                            key: const Key('onboarding-start'),
                            label: 'onboarding.welcome.cta'.tr(),
                            onPressed: onStart,
                          ),
                          TextButton(
                            key: const Key('onboarding-restore'),
                            onPressed: onRestore,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              textStyle: textTheme.bodyMedium,
                            ),
                            child: Text('onboarding.welcome.restore'.tr()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 600×480 lavender @ 16 % ellipse, about 120px above the top.
class _LavenderGlow extends StatelessWidget {
  const _LavenderGlow();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: -120,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: Transform.scale(
            scaleX: 600 / 480,
            child: Container(
              width: 480,
              height: 480,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    AppColors.lavender.withValues(alpha: 0.16),
                    AppColors.lavender.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.snug,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceLevel1,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary),
      ),
    );
  }
}
