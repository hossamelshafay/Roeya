import '../../../../core/constants/interior_styles.dart';
export '../../../../core/constants/interior_styles.dart';

class StylePrediction {
  const StylePrediction({
    required this.style,
    required this.summary,
    required this.summaryAr,
    required this.alternatives,
    required this.uncertain,
    required this.isInterior,
  });
  final InteriorStyle? style;
  final String summary, summaryAr;
  final List<InteriorStyle> alternatives;
  final bool uncertain, isInterior;
}
