import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:starnyx/app/di/service_locator.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/date_utils.dart' as core_date_utils;
import 'package:starnyx/core/widgets/core_widgets.dart';
import 'package:starnyx/domain/entities/overview_stats.dart';
import 'package:starnyx/features/overview/presentation/bloc/overview_bloc.dart';
import 'package:starnyx/features/overview/presentation/bloc/overview_event.dart';
import 'package:starnyx/features/overview/presentation/bloc/overview_state.dart';
import 'package:starnyx/features/starnyx_form/presentation/pages/starnyx_form_page.dart';
import 'package:starnyx/features/starnyx_form/presentation/widgets/starnyx_form_color_utils.dart';

/// Full-screen Overview tab.
///
/// Hosts its own [OverviewBloc] so parent shells do not need to manage
/// per-tab lifecycle. Reloads automatically when the shell's create-sheet
/// completes (via [reloadToken]).
class OverviewPage extends StatefulWidget {
  const OverviewPage({this.bloc, this.reloadToken = 0, super.key});

  final OverviewBloc? bloc;
  final int reloadToken;

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  late final OverviewBloc _bloc;
  late final bool _ownsBloc;
  int _lastReloadToken = 0;

  @override
  void initState() {
    super.initState();
    _ownsBloc = widget.bloc == null;
    _bloc = widget.bloc ?? serviceLocator<OverviewBloc>();
    _lastReloadToken = widget.reloadToken;
    _bloc.add(const OverviewLoadRequested());
  }

  @override
  void didUpdateWidget(covariant OverviewPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != _lastReloadToken) {
      _lastReloadToken = widget.reloadToken;
      _bloc.add(const OverviewReloadRequested());
    }
  }

  @override
  void dispose() {
    if (_ownsBloc) {
      _bloc.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OverviewBloc>.value(
      value: _bloc,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(bottom: false, child: const _OverviewScreen()),
      ),
    );
  }
}

class _OverviewScreen extends StatelessWidget {
  const _OverviewScreen();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OverviewBloc, OverviewState>(
      listener: (BuildContext context, OverviewState state) {
        // Without stats the full error view already explains the failure.
        if (state.status == OverviewStatus.failure && state.stats != null) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text('overview.error_message'.tr())),
          );
        }
      },
      builder: (BuildContext context, OverviewState state) {
        if (state.status == OverviewStatus.initial ||
            (state.status == OverviewStatus.loading && state.stats == null)) {
          return const _OverviewSkeleton();
        }

        if (state.status == OverviewStatus.failure && state.stats == null) {
          return _OverviewErrorView(
            onRetry: () => context.read<OverviewBloc>().add(
              const OverviewReloadRequested(),
            ),
          );
        }

        if (state.stats == null || state.isEmpty) {
          return const _OverviewEmptyView();
        }

        // No profile button here; the floating nav has Settings.
        return _OverviewContent(state: state);
      },
    );
  }
}

/// "Tổng quan" 32/700 with the range segmented control on the right.
class _OverviewHeader extends StatelessWidget {
  const _OverviewHeader({this.range, this.onRangeChanged});

  final OverviewRange? range;
  final ValueChanged<OverviewRange>? onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final range = this.range;
    final onRangeChanged = this.onRangeChanged;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.pageTop,
        AppSpacing.pageHorizontal,
        0,
      ),
      // Wrap: the range control keeps its full labels and drops below the
      // title on narrow screens instead of truncating to "T...".
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppSpacing.sm,
        children: <Widget>[
          Text(
            'overview.title'.tr(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.displaySmall,
          ),
          if (range != null && onRangeChanged != null)
            AppSegmentedControl<OverviewRange>(
              key: const Key('overview-range'),
              segments: <OverviewRange, String>{
                OverviewRange.week: 'overview.range_week'.tr(),
                OverviewRange.month: 'overview.range_month'.tr(),
                OverviewRange.year: 'overview.range_year'.tr(),
              },
              selected: range,
              onChanged: onRangeChanged,
            ),
        ],
      ),
    );
  }
}

/// 112px completion ring plus lit days, longest streak and total stars.
class _RingCard extends StatelessWidget {
  const _RingCard({required this.stats});

  final OverviewStats stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    Widget metric(String value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(value, style: textTheme.titleLarge),
        Text(label, style: textTheme.labelMedium),
      ],
    );

    return Container(
      padding: AppSpacing.cardHeroPadding,
      decoration: BoxDecoration(
        color: AppColors.surfaceLevel1,
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Row(
        children: <Widget>[
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: stats.overallCompletionRate),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox.square(
              dimension: 112,
              child: CustomPaint(
                painter: _RingPainter(progress: value, color: context.accent),
                child: Center(
                  child: Text(
                    '${(value * 100).round()}%',
                    key: const Key('overview-ring-value'),
                    style: textTheme.headlineMedium,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.roomy),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'overview.completion_rate'.tr().toUpperCase(),
                  style: textTheme.labelSmall,
                ),
                const SizedBox(height: AppSpacing.micro),
                Text(
                  'overview.completion_sub'.plural(
                    stats.totalValidDays,
                    namedArgs: <String, String>{
                      'lit': '${stats.totalLitDays}',
                      'total': '${stats.totalValidDays}',
                    },
                  ),
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    metric(
                      '${stats.bestLongestStreak}',
                      'overview.metric_longest'.tr(),
                    ),
                    metric(
                      '${stats.totalLitDays}',
                      'overview.metric_stars'.tr(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = AppColors.track);
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress.clamp(0, 1),
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}

/// "Ma trận kỷ luật": the selected range as a 26-column heatmap, four levels
/// of gold and dimmed future days, with an "Ít ■■■■ Nhiều" legend.
class _HeatmapCard extends StatelessWidget {
  const _HeatmapCard({required this.stats, required this.year});

  final OverviewStats stats;
  final int year;

  static List<Color> _levelsFor(Color accent) => <Color>[
    AppColors.track,
    accent.withValues(alpha: 0.3),
    accent.withValues(alpha: 0.6),
    accent,
  ];

  @override
  Widget build(BuildContext context) {
    final levels = _levelsFor(context.accent);
    final start = stats.rangeStart;
    final end = stats.rangeEnd;
    if (start == null || end == null) return const SizedBox.shrink();

    final today = core_date_utils.DateUtils.nowDate();
    final days = <DateTime>[
      for (
        var day = start;
        !day.isAfter(end);
        day = core_date_utils.DateUtils.addDays(day, 1)
      )
        day,
    ];
    final maxLit = stats.dailyLitCounts.values.fold<int>(1, math.max);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceLevel1,
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Text(
                  'overview.discipline_matrix'.tr(),
                  style: textTheme.titleMedium,
                ),
              ),
              Text('$year', style: textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GridView.builder(
            key: const Key('overview-heatmap'),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 26,
              crossAxisSpacing: 3,
              mainAxisSpacing: 3,
            ),
            itemCount: days.length,
            itemBuilder: (context, index) {
              final day = days[index];
              final lit = stats.dailyLitCounts[day] ?? 0;
              final valid = stats.dailyValidCounts[day] ?? 0;
              final ratio = lit / maxLit;
              final level = lit == 0
                  ? 0
                  : ratio >= 0.75
                  ? 3
                  : ratio >= 0.4
                  ? 2
                  : 1;
              return Semantics(
                label: 'overview.heatmap_cell'.tr(
                  namedArgs: <String, String>{
                    'day': '${day.day}',
                    'month': '${day.month}',
                    'lit': '$lit',
                    'total': '$valid',
                  },
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: day.isAfter(today)
                        ? AppColors.surfaceActive
                        : levels[level],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.cozy),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              Text(
                'overview.legend_low'.tr(),
                style: textTheme.labelMedium?.copyWith(fontSize: 11),
              ),
              for (final color in levels) ...<Widget>[
                const SizedBox(width: AppSpacing.xxs),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xxs),
              Text(
                'overview.legend_high'.tr(),
                style: textTheme.labelMedium?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "THEO TỪNG THÓI QUEN": sign glyph, title, 8px bar and percentage.
class _PerHabitSection extends StatelessWidget {
  const _PerHabitSection({required this.habits});

  final List<OverviewHabitStats> habits;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'overview.per_habit'.tr().toUpperCase(),
          style: textTheme.labelSmall,
        ),
        for (final habit in habits) ...<Widget>[
          const SizedBox(height: AppSpacing.cozy),
          _PerHabitRow(habit: habit),
        ],
      ],
    );
  }
}

class _PerHabitRow extends StatelessWidget {
  const _PerHabitRow({required this.habit});

  final OverviewHabitStats habit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = starnyxColorFromHex(habit.color);
    final rate = habit.completionRateInRange.clamp(0.0, 1.0);

    return Semantics(
      label: '${habit.title}: ${(rate * 100).round()}%',
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          AppIcon(
            icon: HabitSymbols.iconFor(habit.icon),
            size: 16,
            color: accent,
            strokeWidth: 2.2,
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: 104,
            child: Text(
              habit.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: rate,
                minHeight: 8,
                backgroundColor: AppColors.track,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '${(rate * 100).round()}%',
              textAlign: TextAlign.right,
              style: textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewContent extends StatelessWidget {
  const _OverviewContent({required this.state});

  final OverviewState state;

  @override
  Widget build(BuildContext context) {
    final stats = state.stats!;
    final bloc = context.read<OverviewBloc>();
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.pageHorizontal);

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
      ),
      children: <Widget>[
        _OverviewHeader(
          range: state.range,
          onRangeChanged: (range) => bloc.add(OverviewRangeChanged(range)),
        ),
        const SizedBox(height: AppSpacing.headerToContent),
        Padding(
          padding: side,
          child: _RingCard(stats: stats),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: side,
          child: _HeatmapCard(stats: stats, year: state.year),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: side,
          child: _PerHabitSection(habits: stats.habits),
        ),
      ],
    );
  }
}

class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.xs,
        AppSpacing.pageHorizontal,
        MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
      ),
      children: <Widget>[
        const _SkeletonBlock(height: 48, width: 120),
        const SizedBox(height: AppSpacing.md),
        const _SkeletonBlock(height: 36, width: 200),
        const SizedBox(height: AppSpacing.lg),
        const _SkeletonBlock(height: 160, width: double.infinity),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: <Widget>[
            const Expanded(
              child: _SkeletonBlock(height: 100, width: double.infinity),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(
              child: _SkeletonBlock(height: 100, width: double.infinity),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const _SkeletonBlock(height: 180, width: double.infinity),
        const SizedBox(height: AppSpacing.lg),
        const _SkeletonBlock(height: 200, width: double.infinity),
      ],
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height, required this.width});

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.surfaceLevel2,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    );
  }
}

/// No habits (STX-N026): the real layout as a quiet "ghost" (empty ring, 7x26
/// empty matrix), then the explanation and a create CTA. Habits that exist but
/// are all unlit keep the normal Overview with zeros.
class _OverviewEmptyView extends StatelessWidget {
  const _OverviewEmptyView();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.pageHorizontal);

    Widget metric(String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '0',
          style: textTheme.titleLarge?.copyWith(color: AppColors.textTertiary),
        ),
        Text(label, style: textTheme.labelMedium),
      ],
    );

    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
      ),
      children: <Widget>[
        const _OverviewHeader(),
        const SizedBox(height: AppSpacing.headerToContent),
        Padding(
          padding: side,
          // ExcludeSemantics: the ghost is decoration, the text below explains.
          child: ExcludeSemantics(
            child: Container(
              padding: AppSpacing.cardHeroPadding,
              decoration: BoxDecoration(
                color: AppColors.surfaceLevel1,
                borderRadius: BorderRadius.circular(AppRadius.hero),
              ),
              child: Row(
                children: <Widget>[
                  SizedBox.square(
                    dimension: 112,
                    child: CustomPaint(
                      painter: const _GhostRingPainter(),
                      child: Center(
                        child: Text(
                          '0%',
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.roomy),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'overview.completion_rate'.tr().toUpperCase(),
                          style: textTheme.labelSmall,
                        ),
                        const SizedBox(height: AppSpacing.micro),
                        Text(
                          'overview.empty_ring_sub'.tr(),
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            metric('overview.metric_longest'.tr()),
                            metric('overview.metric_stars'.tr()),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: side,
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceLevel1,
                borderRadius: BorderRadius.circular(AppRadius.hero),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'overview.discipline_matrix'.tr(),
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Text(
                        '${DateTime.now().year}',
                        style: textTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 26,
                          crossAxisSpacing: 3,
                          mainAxisSpacing: 3,
                        ),
                    itemCount: 7 * 26,
                    itemBuilder: (_, _) => DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLevel2,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: side,
          child: AppEmptyBlock(
            title: 'overview.empty_title'.tr(),
            message: 'overview.empty_message'.tr(),
            actionLabel: 'overview.empty_action'.tr(),
            ctaKey: const Key('overview-empty-create'),
            onActionPressed: () async {
              if (!context.isTopRoute) return;
              final result = await StarnyxFormPage.open(context);
              if (result != null && result.hasChanges && context.mounted) {
                context.read<OverviewBloc>().add(
                  const OverviewReloadRequested(),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}

/// Empty track plus a dotted inner ring (dash 2 / gap 7).
class _GhostRingPainter extends CustomPainter {
  const _GhostRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final ring = Path()..addOval(Rect.fromCircle(center: center, radius: 48));
    canvas.drawPath(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..color = AppColors.track,
    );
    final dots = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.dotMissed;
    for (final metric in ring.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 2), dots);
      }
    }
  }

  @override
  bool shouldRepaint(_GhostRingPainter old) => false;
}

class _OverviewErrorView extends StatelessWidget {
  const _OverviewErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        AppSpacing.lg,
        AppSpacing.pageHorizontal,
        AppSpacing.xl,
      ),
      child: Column(
        children: <Widget>[
          AppErrorState(
            title: 'overview.error_title'.tr(),
            message: 'overview.error_message'.tr(),
            retryLabel: 'overview.retry'.tr(),
            onRetry: onRetry,
          ),
        ],
      ),
    );
  }
}
