import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/glyph_path.dart';

import 'home_grid_utils.dart';

/// Year grid (STX-N008): 21 columns, one cell per day, no month labels.
///
/// Cells: lit = the sign glyph (10px) with a glow; today lit = 12px glyph
/// plus a ring; today not lit = 9px outline; missed = 4px dot; future and
/// before the start date = 3px dot. The selected day gets today's ring style.
///
/// Everything is painted by one [CustomPainter] from a cached glyph [Path];
/// each cell only keeps a transparent keyed tap target.
class HomeStarGrid extends StatefulWidget {
  const HomeStarGrid({
    required this.viewedYear,
    required this.selectedDate,
    required this.todayDate,
    required this.startDate,
    required this.completedDatesForViewedYear,
    required this.accentColor,
    required this.onDateSelected,
    this.completionSuccessAnimationToken,
    required this.symbolKey,
    super.key,
  });

  final int viewedYear;
  final DateTime selectedDate;
  final DateTime todayDate;
  final DateTime startDate;
  final List<DateTime> completedDatesForViewedYear;
  final Color accentColor;
  final ValueChanged<DateTime>? onDateSelected;
  final int? completionSuccessAnimationToken;

  /// Habit symbol key drawn in each lit cell (unknown keys fall back to star).
  final String symbolKey;

  static const double gap = 4;

  /// Taller than [gap] so the year fills the Home screen down to the CTA.
  static const double rowGap = 6;

  @override
  State<HomeStarGrid> createState() => _HomeStarGridState();
}

class _HomeStarGridState extends State<HomeStarGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lightUp = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );

  late _GridModel _model = _GridModel.from(widget);

  @override
  void didUpdateWidget(covariant HomeStarGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = _model;
    _model = _GridModel.from(widget);

    // Lighting up: haptic feedback, no celebration on un-lighting.
    if (widget.viewedYear == oldWidget.viewedYear &&
        _model.lit.difference(previous.lit).isNotEmpty) {
      HapticFeedback.lightImpact();
    }

    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final selected = _model.selectedIndex;
    if (!disableAnimations &&
        selected != null &&
        _model.lit.contains(selected) &&
        widget.completionSuccessAnimationToken != null &&
        widget.completionSuccessAnimationToken !=
            oldWidget.completionSuccessAnimationToken) {
      _lightUp.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _lightUp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = _model;
    final rows = (model.dayCount / homeGridColumnCount).ceil();

    return Semantics(
      container: true,
      label: 'home.grid_semantics'.tr(
        namedArgs: <String, String>{
          'lit': '${model.lit.length}',
          'days': '${model.dayCount}',
          'year': '${widget.viewedYear}',
        },
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final cell = math.max(
            6.0,
            (constraints.maxWidth -
                    (homeGridColumnCount - 1) * HomeStarGrid.gap) /
                homeGridColumnCount,
          );
          final height = rows * cell + (rows - 1) * HomeStarGrid.rowGap;

          return SizedBox(
            key: ValueKey<String>('home-star-grid-day-count-${model.dayCount}'),
            height: height,
            child: CustomPaint(
              key: const Key('home-star-grid-placeholder'),
              painter: _GridPainter(
                model: model,
                cell: cell,
                color: widget.accentColor,
                glyph: glyphPath(HabitSymbols.iconFor(widget.symbolKey)),
                lightUp: _lightUp,
              ),
              child: Stack(
                children: <Widget>[
                  for (var i = 0; i < model.dayCount; i++)
                    Positioned(
                      left:
                          (i % homeGridColumnCount) * (cell + HomeStarGrid.gap),
                      top:
                          (i ~/ homeGridColumnCount) *
                          (cell + HomeStarGrid.rowGap),
                      width: cell,
                      height: cell,
                      child: _CellTarget(
                        key: ValueKey<String>('home-star-cell-$i'),
                        index: i,
                        model: model,
                        onTap: widget.onDateSelected == null
                            ? null
                            : () => widget.onDateSelected!(
                                homeGridDateForIndex(widget.viewedYear, i),
                              ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Day states for one year, by day-of-year index.
class _GridModel {
  _GridModel({
    required this.dayCount,
    required this.states,
    required this.lit,
    required this.todayIndex,
    required this.selectedIndex,
  });

  factory _GridModel.from(HomeStarGrid grid) {
    DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    int? indexOf(DateTime d) => d.year == grid.viewedYear
        ? day(d).difference(DateTime.utc(grid.viewedYear)).inDays
        : null;

    final dayCount = homeGridDayCountForYear(grid.viewedYear);
    final today = day(grid.todayDate);
    final start = day(grid.startDate);
    final lit = <int>{
      for (final d in grid.completedDatesForViewedYear) ?indexOf(d),
    };
    final states = List<HomeGridStarDayState>.generate(dayCount, (i) {
      final date = homeGridDateForIndex(grid.viewedYear, i);
      if (date.isBefore(start)) return HomeGridStarDayState.beforeStart;
      if (date.isAfter(today)) return HomeGridStarDayState.future;
      return lit.contains(i)
          ? HomeGridStarDayState.completed
          : HomeGridStarDayState.missed;
    });
    return _GridModel(
      dayCount: dayCount,
      states: states,
      lit: <int>{
        for (var i = 0; i < dayCount; i++)
          if (states[i] == HomeGridStarDayState.completed) i,
      },
      todayIndex: indexOf(today),
      selectedIndex: indexOf(grid.selectedDate),
    );
  }

  final int dayCount;
  final List<HomeGridStarDayState> states;
  final Set<int> lit;
  final int? todayIndex;
  final int? selectedIndex;

  bool ringed(int i) => i == todayIndex || i == selectedIndex;
}

/// Transparent tap target; its keys expose the cell state to tests.
class _CellTarget extends StatelessWidget {
  const _CellTarget({
    required this.index,
    required this.model,
    required this.onTap,
    super.key,
  });

  final int index;
  final _GridModel model;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = model.states[index];
    Widget target = GestureDetector(
      key: switch (state) {
        HomeGridStarDayState.completed => Key(
          'home-completed-star-cell-$index',
        ),
        HomeGridStarDayState.beforeStart => Key(
          'home-before-start-star-cell-$index',
        ),
        HomeGridStarDayState.missed => Key('home-missed-star-cell-$index'),
        HomeGridStarDayState.future => Key('home-future-star-cell-$index'),
      },
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
    );
    if (index == model.todayIndex) {
      target = KeyedSubtree(
        key: Key('home-today-star-cell-$index'),
        child: target,
      );
    }
    if (index == model.selectedIndex) {
      target = KeyedSubtree(
        key: const Key('home-selected-star-cell'),
        child: target,
      );
    }
    return target;
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.model,
    required this.cell,
    required this.color,
    required this.glyph,
    required this.lightUp,
  }) : super(repaint: lightUp);

  final _GridModel model;
  final double cell;
  final Color color;
  final Path glyph;
  final Animation<double> lightUp;

  static const _glyphStroke = 2.6; // in the 24px glyph box
  static const _ringGap = 2.0;
  static const _ringWidth = 1.5;

  Offset _center(int i) => Offset(
    (i % homeGridColumnCount) * (cell + HomeStarGrid.gap) + cell / 2,
    (i ~/ homeGridColumnCount) * (cell + HomeStarGrid.rowGap) + cell / 2,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final missedDot = Paint()..color = AppColors.dotMissed;
    final futureDot = Paint()..color = AppColors.dotFuture;
    final ring = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringWidth;
    final animating = lightUp.isAnimating ? model.selectedIndex : null;
    final progress = Curves.easeOutCubic.transform(lightUp.value);

    // All lit glyphs go into two combined paths (10px and 12px), so the glow
    // and the stroke are two draw calls each, not one per day.
    final small = Path();
    final large = Path();
    for (var i = 0; i < model.dayCount; i++) {
      final c = _center(i);
      final state = model.states[i];
      if (state == HomeGridStarDayState.completed) {
        final big = model.ringed(i);
        var glyphSize = big ? 12.0 : 10.0;
        if (i == animating) glyphSize *= 0.6 + 0.4 * progress;
        final scale = glyphSize / 24;
        final m = Matrix4.identity()
          ..translateByDouble(c.dx - glyphSize / 2, c.dy - glyphSize / 2, 0, 1)
          ..scaleByDouble(scale, scale, 1, 1);
        (big ? large : small).addPath(glyph, Offset.zero, matrix4: m.storage);
        if (big) {
          canvas.drawCircle(c, 6 + _ringGap + _ringWidth / 2, ring);
        }
      } else if (model.ringed(i) && state != HomeGridStarDayState.future) {
        canvas.drawCircle(c, 4.5 - _ringWidth / 2, ring);
      } else if (state == HomeGridStarDayState.missed) {
        canvas.drawCircle(c, 2, missedDot);
      } else {
        canvas.drawCircle(c, 1.5, futureDot);
        if (i == model.selectedIndex) {
          canvas.drawCircle(c, 4.5 - _ringWidth / 2, ring);
        }
      }
    }

    if (animating != null) _paintBloom(canvas, _center(animating), progress);

    void stroke(Path path, double glyphSize, double glow) {
      if (path.getBounds().isEmpty) return;
      final width = _glyphStroke * glyphSize / 24;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow / 2),
      );
      canvas.drawPath(path, paint);
    }

    stroke(small, 10, 2.5);
    stroke(large, 12, 4);
  }

  /// Radial bloom and 7 particles behind a day that just lit up.
  void _paintBloom(Canvas canvas, Offset center, double progress) {
    final fade = 1 - Curves.easeIn.transform(lightUp.value);
    final extent = cell * 3;
    canvas.drawCircle(
      center,
      extent * (0.12 + progress * 0.5),
      Paint()..color = color.withValues(alpha: fade * 0.45),
    );
    for (var i = 0; i < 7; i++) {
      final angle = math.pi * 2 / 7 * i;
      final r = extent * (0.18 + progress * 0.42);
      canvas.drawCircle(
        center + Offset(math.cos(angle) * r, math.sin(angle) * r),
        extent * (0.03 + (1 - lightUp.value) * 0.02),
        Paint()..color = color.withValues(alpha: fade * 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.model != model ||
      old.cell != cell ||
      old.color != color ||
      old.glyph != glyph;
}
