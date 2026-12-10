import 'dart:ui';

import 'package:path_parsing/path_parsing.dart';

/// Builds a [Path] in the 24×24 Hugeicons box from stroke-rounded icon data
/// (`path`, `circle` and `ellipse` elements), so painters can draw hundreds
/// of glyphs without one SVG widget each.
///
/// Results are cached per icon list (the icon constants are canonical).
Path glyphPath(List<List<dynamic>> icon) => _cache[icon] ??= _build(icon);

final Map<List<List<dynamic>>, Path> _cache =
    Map<List<List<dynamic>>, Path>.identity();

Path _build(List<List<dynamic>> icon) {
  final path = Path();
  for (final element in icon) {
    final attrs = element[1] as Map<String, dynamic>;
    double n(String key) => double.parse(attrs[key] as String);
    switch (element[0]) {
      case 'path':
        writeSvgPathDataToPath(attrs['d'] as String?, _PathWriter(path));
      // A rotate transform on a circle does not change its outline.
      case 'circle':
        path.addOval(
          Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')),
        );
      case 'ellipse':
        path.addOval(
          Rect.fromCenter(
            center: Offset(n('cx'), n('cy')),
            width: n('rx') * 2,
            height: n('ry') * 2,
          ),
        );
    }
  }
  return path;
}

class _PathWriter extends PathProxy {
  _PathWriter(this.path);

  final Path path;

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}
