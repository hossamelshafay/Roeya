import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

class SplashBlueprintPainter extends CustomPainter {
  SplashBlueprintPainter(this.animation) : super(repaint: animation);
  final Animation<double> animation;

  Size? _cachedSize;
  late List<PathMetric> _gridMetrics;
  late double _gridLength;
  late List<List<PathMetric>> _shapeMetrics;

  @override
  void paint(Canvas canvas, Size size) {
    if (_cachedSize != size) _prepare(size);
    final progress = animation.value;
    if (progress <= .1) return;

    final grid = Paint()
      ..color = const Color(0x12D4B887)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final construction = Paint()
      ..color = const Color(0x38D4B887)
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    _drawMetrics(
      canvas,
      _gridMetrics,
      _gridLength,
      grid,
      splashInterval(progress, .1, .7, Curves.easeInOut),
    );
    const shapeIntervals = [(.1, .42), (.23, .54), (.35, .61), (.43, .7)];
    for (var index = 0; index < _shapeMetrics.length; index++) {
      final (begin, end) = shapeIntervals[index];
      final metrics = _shapeMetrics[index];
      final length = metrics.fold<double>(
        0,
        (total, metric) => total + metric.length,
      );
      _drawMetrics(
        canvas,
        metrics,
        length,
        construction,
        splashInterval(progress, begin, end, Curves.easeInOutCubic),
      );
    }
  }

  void _prepare(Size size) {
    _cachedSize = size;
    final grid = Path();
    for (double x = 0; x < size.width; x += 24) {
      grid
        ..moveTo(x, 0)
        ..lineTo(x, size.height);
    }
    for (double y = 0; y < size.height; y += 24) {
      grid
        ..moveTo(0, y)
        ..lineTo(size.width, y);
    }
    _gridMetrics = grid.computeMetrics().toList(growable: false);
    _gridLength = _gridMetrics.fold<double>(
      0,
      (total, metric) => total + metric.length,
    );

    final left = size.width * .10;
    final right = size.width * .90;
    final lintel = size.height * .24;
    final base = size.height * .80;
    final peak = size.height * .11;
    final leftRoof = Path()
      ..moveTo(left, size.height)
      ..lineTo(left, lintel)
      ..lineTo(size.width / 2, peak);
    final rightRoof = Path()
      ..moveTo(size.width / 2, peak)
      ..lineTo(right, lintel)
      ..lineTo(right, size.height);
    final horizontalLintel = Path()
      ..moveTo(0, lintel)
      ..lineTo(size.width, lintel);
    final horizontalBase = Path()
      ..moveTo(0, base)
      ..lineTo(size.width, base);
    _shapeMetrics = [leftRoof, rightRoof, horizontalLintel, horizontalBase]
        .map((path) => path.computeMetrics().toList(growable: false))
        .toList(growable: false);
  }

  static void _drawMetrics(
    Canvas canvas,
    List<PathMetric> metrics,
    double totalLength,
    Paint paint,
    double progress,
  ) {
    if (progress <= 0 || totalLength <= 0) return;
    var remaining = totalLength * progress.clamp(0.0, 1.0).toDouble();
    for (final metric in metrics) {
      if (remaining <= 0) break;
      final length = remaining.clamp(0.0, metric.length).toDouble();
      canvas.drawPath(metric.extractPath(0, length), paint);
      remaining -= length;
    }
  }

  @override
  bool shouldRepaint(covariant SplashBlueprintPainter oldDelegate) => false;
}

double splashInterval(double value, double begin, double end, Curve curve) =>
    CurveTween(curve: Interval(begin, end, curve: curve)).transform(value);
