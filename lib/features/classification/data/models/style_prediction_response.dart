import '../../domain/entities/style_prediction.dart';

abstract final class StylePredictionResponse {
  static StylePrediction parse(Map<String, dynamic> data) {
    if (data['provider'] != 'gemini' ||
        !data.containsKey('style') ||
        data['is_uncertain'] is! bool ||
        data['is_interior'] is! bool ||
        data.containsKey('confidence') ||
        data.containsKey('top1_confidence')) {
      throw const FormatException('Invalid style analysis.');
    }
    final style = data['style'] == null
        ? null
        : InteriorStyle.parse(data['style']);
    final alternatives = data['alternatives'];
    if (alternatives is! List || alternatives.length > 3) {
      throw const FormatException('Invalid alternative styles.');
    }
    final parsed = alternatives
        .map(InteriorStyle.parse)
        .toList(growable: false);
    final uncertain = data['is_uncertain'] as bool;
    final isInterior = data['is_interior'] as bool;
    final status = style == null
        ? 'unsupported'
        : uncertain
        ? 'uncertain'
        : 'classified';
    if (data['status'] != status ||
        parsed.toSet().length != parsed.length ||
        parsed.contains(style) ||
        (!isInterior && style != null) ||
        (style == null && (!uncertain || parsed.isNotEmpty))) {
      throw const FormatException('Inconsistent style analysis.');
    }
    String text(String key) {
      final value = data[key];
      if (value is! String || value.trim().isEmpty || value.length > 1000) {
        throw const FormatException('Invalid analysis explanation.');
      }
      return value.trim();
    }

    return StylePrediction(
      style: style,
      summary: text('summary'),
      summaryAr: text('summary_ar'),
      alternatives: List.unmodifiable(parsed),
      uncertain: uncertain,
      isInterior: isInterior,
    );
  }
}
