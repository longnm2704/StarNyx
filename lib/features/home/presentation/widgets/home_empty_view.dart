import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/widgets/core_widgets.dart';

import 'home_grid_utils.dart';

/// Home with no habits (STX-N026): brand header, the year with every star
/// still unlit, an empty year grid with a gold sparkle disc, and the CTA that
/// opens the create form.
class HomeEmptyView extends StatelessWidget {
  const HomeEmptyView({
    required this.year,
    required this.onCreatePressed,
    required this.onProfilePressed,
    super.key,
  });

  final int year;
  final FutureOr<void> Function()? onCreatePressed;
  final VoidCallback? onProfilePressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.pageHorizontal);
    final dayCount = homeGridDayCountForYear(year);

    return ColoredBox(
      color: AppColors.background,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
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
                        const AppIcon(
                          icon: HugeIconsStrokeRounded.strokeRoundedSparkles,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'app.title'.tr(),
                            style: textTheme.headlineMedium?.copyWith(
                              fontSize: 18,
                            ),
                          ),
                        ),
                        AppProfileButton(
                          onPressed: onProfilePressed,
                          inkKey: const Key('home-profile-button'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.airy),
                  Padding(
                    padding: side,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '$year',
                          key: const Key('home-viewed-year-label'),
                          style: textTheme.displayLarge,
                        ),
                        const SizedBox(height: AppSpacing.snug),
                        Text(
                          'home.empty_subtitle'.tr(
                            namedArgs: <String, String>{'days': '$dayCount'},
                          ),
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.headerToContent),
                  Padding(
                    padding: side,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSunken,
                        borderRadius: BorderRadius.circular(AppRadius.hero),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          _DotGrid(dayCount: dayCount),
                          const _SparkleDisc(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: side,
                    child: AppEmptyBlock(
                      title: 'home.empty_title'.tr(),
                      message: 'home.empty_message'.tr(),
                      actionLabel: 'home.empty_action'.tr(),
                      titleSize: 24,
                      ctaKey: const Key('home-empty-create'),
                      onActionPressed: () => onCreatePressed?.call(),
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

class _SparkleDisc extends StatelessWidget {
  const _SparkleDisc();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[
            AppColors.primary.withValues(alpha: 0.22),
            AppColors.primary.withValues(alpha: 0.04),
          ],
        ),
      ),
      child: const AppIcon(
        icon: HugeIconsStrokeRounded.strokeRoundedSparkles,
        size: 40,
        strokeWidth: 1.6,
        color: AppColors.primary,
      ),
    );
  }
}

/// 21-column grid of 3px dots, one per day of the year.
class _DotGrid extends StatelessWidget {
  const _DotGrid({required this.dayCount});

  final int dayCount;

  @override
  Widget build(BuildContext context) {
    const gap = 4.0;
    final rows = (dayCount / homeGridColumnCount).ceil();
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cell = math.max(
            6.0,
            (constraints.maxWidth - (homeGridColumnCount - 1) * gap) /
                homeGridColumnCount,
          );
          return CustomPaint(
            size: Size(constraints.maxWidth, rows * cell + (rows - 1) * gap),
            painter: _DotGridPainter(dayCount: dayCount, cell: cell, gap: gap),
          );
        },
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({
    required this.dayCount,
    required this.cell,
    required this.gap,
  });

  final int dayCount;
  final double cell;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1F2648);
    for (var i = 0; i < dayCount; i++) {
      final col = i % homeGridColumnCount;
      final row = i ~/ homeGridColumnCount;
      canvas.drawCircle(
        Offset(col * (cell + gap) + cell / 2, row * (cell + gap) + cell / 2),
        1.5,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DotGridPainter old) =>
      old.dayCount != dayCount || old.cell != cell;
}
