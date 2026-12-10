import 'package:flutter/widgets.dart';
import 'package:starnyx/core/utils/glyph_path.dart';

/// A Hugeicons stroke glyph painted from its cached [glyphPath], with an
/// optional glow that follows the glyph shape (CSS `drop-shadow`). Use it for
/// the habit sign wherever the mockups give it a glow; plain icons stay
/// `AppIcon`.
class AppGlyph extends StatelessWidget {
  const AppGlyph({
    required this.icon,
    required this.color,
    required this.size,
    super.key,
    this.strokeWidth = 2,
    this.glow = 0,
    this.semanticsLabel,
  });

  final List<List<dynamic>> icon;
  final Color color;
  final double size;

  /// Stroke width in the 24px glyph box.
  final double strokeWidth;

  /// Glow blur radius in logical pixels; 0 draws no glow.
  final double glow;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final glyph = CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(
        path: glyphPath(icon),
        color: color,
        strokeWidth: strokeWidth,
        glow: glow,
      ),
    );
    return semanticsLabel == null
        ? glyph
        : Semantics(label: semanticsLabel, image: true, child: glyph);
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter({
    required this.path,
    required this.color,
    required this.strokeWidth,
    required this.glow,
  });

  final Path path;
  final Color color;
  final double strokeWidth;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 24;
    canvas.scale(scale);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (glow > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow / 2 / scale),
      );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.path != path ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.glow != glow;
}
