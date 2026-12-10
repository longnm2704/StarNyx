import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:starnyx/core/constants/core_constants.dart';
import 'package:starnyx/core/utils/glyph_path.dart';

/// The StarNyx zodiac wheel (onboarding welcome, splash, onboarding complete):
/// an outer ring, a dashed inner ring, a gold center disc with a 4-point
/// sparkle, and the 12 signs clockwise from Aries at 12 o'clock with one
/// [highlighted] in gold.
///
/// Drawn in a 300px box (STX-N016) and scaled to [size]. With [cycle] the
/// highlight steps through the signs every 2 s, unless reduced motion is on.
class ZodiacWheel extends StatefulWidget {
  const ZodiacWheel({
    super.key,
    this.size = 300,
    this.highlighted = 'pisces',
    this.cycle = false,
  });

  final double size;

  /// Sign key lit in gold (when not cycling, or before the first step).
  final String highlighted;
  final bool cycle;

  @override
  State<ZodiacWheel> createState() => _ZodiacWheelState();
}

class _ZodiacWheelState extends State<ZodiacWheel> {
  Timer? _timer;
  late int _index = math.max(
    0,
    HabitSymbols.zodiac.indexOf(widget.highlighted),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.cycle && !reduceMotion) {
      _timer = Timer.periodic(const Duration(seconds: 2), (_) {
        setState(() => _index = (_index + 1) % HabitSymbols.zodiac.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(widget.size),
      painter: _WheelPainter(highlight: _index),
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter({required this.highlight});

  final int highlight;

  static const _signColor = Color(0xFF5A6188);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.shortestSide / 300);
    const c = Offset(150, 150);
    final ring = Paint()
      ..color = AppColors.borderSubtle
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(c, 138, ring);
    // Dashed inner ring: dash 2, gap 6.
    const r = 86.0;
    final dashes = (2 * math.pi * r / 8).floor();
    for (var i = 0; i < dashes; i++) {
      final a = 2 * math.pi * i / dashes;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        a,
        2 / r,
        false,
        ring,
      );
    }
    canvas.drawCircle(
      c,
      46,
      Paint()..color = AppColors.primary.withValues(alpha: 0.10),
    );
    canvas.drawPath(_sparkle.shift(c), Paint()..color = AppColors.primary);

    for (final (i, key) in HabitSymbols.zodiac.indexed) {
      final a = (i * 30 - 90) * math.pi / 180;
      final origin = c + Offset(112 * math.cos(a) - 12, 112 * math.sin(a) - 12);
      final glyph = glyphPath(HabitSymbols.iconFor(key)).shift(origin);
      final lit = i == highlight;
      final stroke = Paint()
        ..color = lit ? AppColors.primary : _signColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (lit) {
        canvas.drawPath(
          glyph,
          Paint()
            ..color = AppColors.primary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      canvas.drawPath(glyph, stroke);
    }
  }

  /// 4-point sparkle, 35.2px tip to tip, centered on the origin.
  static final Path _sparkle = Path()
    ..moveTo(0, -17.6)
    ..relativeCubicTo(1.4, 11, 6.6, 16.2, 17.6, 17.6)
    ..relativeCubicTo(-11, 1.4, -16.2, 6.6, -17.6, 17.6)
    ..relativeCubicTo(-1.4, -11, -6.6, -16.2, -17.6, -17.6)
    ..relativeCubicTo(11, -1.4, 16.2, -6.6, 17.6, -17.6)
    ..close();

  @override
  bool shouldRepaint(_WheelPainter old) => old.highlight != highlight;
}
