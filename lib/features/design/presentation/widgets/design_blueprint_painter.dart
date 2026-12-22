import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class DesignBlueprintPainter extends CustomPainter {
  DesignBlueprintPainter(this.animation, this.colors, {required this.animated})
    : super(repaint: animation) {
    _paths = _blueprintPaths();
    _metrics = [for (final path in _paths) path.computeMetrics().toList()];
  }

  final Animation<double> animation;
  final StudioColors colors;
  final bool animated;
  late final List<Path> _paths;
  late final List<List<PathMetric>> _metrics;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(StudioColors.night, BlendMode.src);
    canvas.save();
    canvas.scale(size.width, size.height);

    final grid = Paint()
      ..color = StudioColors.champagne.withValues(alpha: .12)
      ..strokeWidth = .0015;
    for (double x = .08; x < 1; x += .08) {
      canvas.drawLine(Offset(x, 0), Offset(x, 1), grid);
    }
    for (double y = .08; y < 1; y += .08) {
      canvas.drawLine(Offset(0, y), Offset(1, y), grid);
    }

    for (final path in _paths) {
      canvas.drawPath(
        path,
        Paint()
          ..color = StudioColors.champagne.withValues(alpha: .27)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .004,
      );
    }

    final progress = _motionProgress(animated ? animation.value : .58);
    for (var index = 0; index < _metrics.length; index++) {
      final localProgress = ((progress - index * .12) / .48)
          .clamp(0.0, 1.0)
          .toDouble();
      if (localProgress == 0) continue;
      final metrics = _metrics[index];
      final total = metrics.fold<double>(
        0,
        (length, metric) => length + metric.length,
      );
      var remaining = total * localProgress;
      final path = Path();
      for (final metric in metrics) {
        if (remaining <= 0) break;
        final length = remaining.clamp(0.0, metric.length).toDouble();
        path.addPath(metric.extractPath(0, length), Offset.zero);
        remaining -= length;
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = StudioColors.champagne.withValues(alpha: .78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .006
          ..strokeCap = StrokeCap.round,
      );
    }

    final scanX = .08 + .84 * animation.value;
    canvas.drawLine(
      Offset(scanX, .04),
      Offset(scanX, .96),
      Paint()
        ..color = colors.blue.withValues(alpha: .72)
        ..strokeWidth = .003,
    );
    canvas.restore();
  }

  double _motionProgress(double progress) =>
      (progress / .72).clamp(0.0, 1.0).toDouble();

  static List<Path> _blueprintPaths() => [
    Path()
      ..moveTo(.12, .88)
      ..lineTo(.12, .28)
      ..lineTo(.5, .1)
      ..lineTo(.88, .28)
      ..lineTo(.88, .88)
      ..close(),
    Path()
      ..moveTo(.12, .37)
      ..lineTo(.88, .37)
      ..moveTo(.5, .1)
      ..lineTo(.5, .88)
      ..moveTo(.12, .88)
      ..lineTo(.88, .88),
    Path()
      ..moveTo(.22, .45)
      ..lineTo(.42, .45)
      ..lineTo(.42, .6)
      ..lineTo(.22, .6)
      ..close()
      ..moveTo(.58, .45)
      ..lineTo(.78, .45)
      ..lineTo(.78, .6)
      ..lineTo(.58, .6)
      ..close(),
    Path()
      ..moveTo(.2, .7)
      ..lineTo(.43, .7)
      ..lineTo(.43, .81)
      ..lineTo(.2, .81)
      ..close()
      ..moveTo(.22, .72)
      ..lineTo(.41, .72)
      ..moveTo(.22, .77)
      ..lineTo(.41, .77),
    Path()
      ..moveTo(.58, .68)
      ..lineTo(.78, .68)
      ..lineTo(.78, .81)
      ..lineTo(.58, .81)
      ..close()
      ..moveTo(.63, .68)
      ..lineTo(.63, .81)
      ..moveTo(.73, .68)
      ..lineTo(.73, .81),
  ];

  @override
  bool shouldRepaint(covariant DesignBlueprintPainter oldDelegate) =>
      colors != oldDelegate.colors || animated != oldDelegate.animated;
}
